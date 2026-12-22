import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/database/fts_query_builder.dart';

part 'app_database.g.dart';

/// Processing status values stored in `screenshots.status`.
abstract final class ScreenshotStatus {
  static const String pending = 'pending';
  static const String done = 'done';
  static const String failed = 'failed';
}

/// Persisted setting keys stored in `app_settings`.
abstract final class AppSettingKeys {
  static const String selectedAlbumId = 'selected_album_id';
  static const String themeMode = 'theme_mode';
}

/// Snapshot of queue progress counts from the `screenshots` table.
class QueueCounts {
  const QueueCounts({
    required this.pending,
    required this.done,
    required this.failed,
  });

  static const QueueCounts empty = QueueCounts(pending: 0, done: 0, failed: 0);

  final int pending;
  final int done;
  final int failed;

  int get total => pending + done + failed;

  @override
  bool operator ==(Object other) {
    return other is QueueCounts &&
        other.pending == pending &&
        other.done == done &&
        other.failed == failed;
  }

  @override
  int get hashCode => Object.hash(pending, done, failed);
}

/// Provides the shared Drift database instance (overridden in tests).
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.defaults();
  ref.onDispose(db.close);
  return db;
});

@DriftDatabase(include: {'schema.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  factory AppDatabase.defaults() {
    return AppDatabase(
      driftDatabase(
        name: 'snapseek_db',
        native: DriftNativeOptions(
          shareAcrossIsolates: true,
          setup: (rawDb) {
            rawDb.execute('PRAGMA journal_mode = WAL;');
            rawDb.execute('PRAGMA busy_timeout = 5000;');
            rawDb.execute('PRAGMA recursive_triggers = ON;');
          },
        ),
      ),
    );
  }

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    beforeOpen: (details) async {
      // Also apply pragmas here so in-memory test databases behave identically.
      await customStatement('PRAGMA busy_timeout = 5000;');
      await customStatement('PRAGMA recursive_triggers = ON;');
    },
  );

  /// Inserts an undiscovered screenshot as `pending` without overwriting
  /// existing rows (preserves OCR text, notes, pins, and manual categories).
  Future<void> insertPendingScreenshot({
    required String id,
    required DateTime takenAt,
  }) async {
    await into(screenshots).insert(
      ScreenshotsCompanion.insert(
        id: id,
        takenAt: takenAt,
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  /// Inserts a batch of discovered screenshots as `pending`, ignoring any IDs
  /// that already exist in the database. Returns how many new rows were added.
  Future<int> insertPendingScreenshotsBatch(
    List<({String id, DateTime takenAt})> items,
  ) async {
    if (items.isEmpty) {
      return 0;
    }

    return transaction(() async {
      final before = await _countAllScreenshots();
      await batch((b) {
        b.insertAll(
          screenshots,
          [
            for (final item in items)
              ScreenshotsCompanion.insert(
                id: item.id,
                takenAt: item.takenAt,
              ),
          ],
          mode: InsertMode.insertOrIgnore,
        );
      });
      final after = await _countAllScreenshots();
      return after - before;
    });
  }

  /// Fetches the next batch of `pending` screenshots, newest first.
  Future<List<Screenshot>> fetchPendingBatch({
    int limit = 10,
    Set<String> excludeIds = const {},
  }) {
    final query = select(screenshots)
      ..where((t) {
        final isPending = t.status.equals(ScreenshotStatus.pending);
        if (excludeIds.isEmpty) {
          return isPending;
        }
        return isPending & t.id.isNotIn(excludeIds);
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.takenAt),
        (t) => OrderingTerm.asc(t.id),
      ])
      ..limit(limit);
    return query.get();
  }

  /// Fetches failed screenshots that still have retries remaining, newest first.
  Future<List<Screenshot>> fetchRetryableFailedBatch({
    int maxRetries = 3,
    int limit = 10,
    Set<String> excludeIds = const {},
  }) {
    final query = select(screenshots)
      ..where((t) {
        final retryable = t.status.equals(ScreenshotStatus.failed) &
            t.retryCount.isSmallerThanValue(maxRetries);
        if (excludeIds.isEmpty) {
          return retryable;
        }
        return retryable & t.id.isNotIn(excludeIds);
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.takenAt),
        (t) => OrderingTerm.asc(t.id),
      ])
      ..limit(limit);
    return query.get();
  }

  /// Marks an unreadable/failed screenshot as `failed` and increments `retry_count`.
  Future<void> recordIndexingFailure(String id) async {
    await transaction(() async {
      final existing = await getScreenshotById(id);
      if (existing == null) {
        return;
      }
      await (update(screenshots)..where((t) => t.id.equals(id))).write(
        ScreenshotsCompanion(
          status: const Value(ScreenshotStatus.failed),
          retryCount: Value(existing.retryCount + 1),
        ),
      );
    });
  }

  /// Reads current counts of `pending`, `done`, and `failed` screenshots.
  Future<QueueCounts> getQueueCounts() async {
    final rows = await customSelect(
      'SELECT status, COUNT(*) AS cnt FROM screenshots GROUP BY status',
      readsFrom: {screenshots},
    ).get();
    return _mapQueueCounts(rows);
  }

  /// Watches live counts of `pending`, `done`, and `failed` screenshots.
  Stream<QueueCounts> watchQueueCounts() {
    return customSelect(
      'SELECT status, COUNT(*) AS cnt FROM screenshots GROUP BY status',
      readsFrom: {screenshots},
    ).watch().map(_mapQueueCounts);
  }

  /// Watches live counts of indexed, non-archived screenshots per category.
  Stream<Map<String, int>> watchCategoryCounts() {
    return customSelect(
      "SELECT category, COUNT(*) AS cnt FROM screenshots "
      "WHERE status = 'done' AND is_archived = 0 GROUP BY category",
      readsFrom: {screenshots},
    ).watch().map((rows) {
      return {
        for (final row in rows)
          row.read<String>('category'): row.read<int>('cnt'),
      };
    });
  }

  /// Watches lightweight category & pin metadata by asset ID (excludes OCR
  /// text to keep memory usage low on large galleries).
  Stream<Map<String, ({String category, bool isPinned, bool isArchived})>>
  watchScreenshotBadges() {
    return customSelect(
      "SELECT id, category, is_pinned, is_archived FROM screenshots "
      "WHERE status = 'done'",
      readsFrom: {screenshots},
    ).watch().map((rows) {
      return {
        for (final row in rows)
          row.read<String>('id'): (
            category: row.read<String>('category'),
            isPinned: row.read<bool>('is_pinned'),
            isArchived: row.read<bool>('is_archived'),
          ),
      };
    });
  }

  /// Watches indexed, non-archived screenshots for a specific [category],
  /// ordered pinned first, then newest first.
  Stream<List<Screenshot>> watchScreenshotsByCategory(String category) {
    final query = select(screenshots)
      ..where(
        (t) =>
            t.status.equals(ScreenshotStatus.done) &
            t.isArchived.equals(false) &
            t.category.equals(category),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.isPinned),
        (t) => OrderingTerm.desc(t.takenAt),
      ]);
    return query.watch();
  }

  Future<int> _countAllScreenshots() async {
    final row = await customSelect(
      'SELECT COUNT(*) AS cnt FROM screenshots',
      readsFrom: {screenshots},
    ).getSingle();
    return row.read<int>('cnt');
  }

  QueueCounts _mapQueueCounts(List<QueryRow> rows) {
    var pending = 0;
    var done = 0;
    var failed = 0;
    for (final row in rows) {
      final status = row.read<String>('status');
      final count = row.read<int>('cnt');
      switch (status) {
        case ScreenshotStatus.pending:
          pending = count;
        case ScreenshotStatus.done:
          done = count;
        case ScreenshotStatus.failed:
          failed = count;
      }
    }
    return QueueCounts(pending: pending, done: done, failed: failed);
  }

  /// Fetches a single screenshot row by its gallery asset [id].
  Future<Screenshot?> getScreenshotById(String id) {
    return (select(screenshots)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  /// Watches a single screenshot row reactively by its gallery asset [id].
  Stream<Screenshot?> watchScreenshotById(String id) {
    return (select(screenshots)..where((t) => t.id.equals(id)))
        .watchSingleOrNull();
  }

  /// Updates extracted content after OCR / labeling while respecting any
  /// manual category override set by the user.
  Future<void> saveIndexedContent({
    required String id,
    required String ocrText,
    required String labels,
    required String autoCategory,
    required DateTime indexedAt,
  }) async {
    await transaction(() async {
      final existing = await getScreenshotById(id);
      if (existing == null) {
        return;
      }

      await (update(screenshots)..where((t) => t.id.equals(id))).write(
        ScreenshotsCompanion(
          ocrText: Value(ocrText),
          labels: Value(labels),
          category: existing.isCategoryManual
              ? const Value.absent()
              : Value(autoCategory),
          status: const Value(ScreenshotStatus.done),
          indexedAt: Value(indexedAt),
        ),
      );
    });
  }

  /// Applies a user-chosen category that future re-indexing will not overwrite.
  Future<void> setManualCategory(String id, String category) async {
    await (update(screenshots)..where((t) => t.id.equals(id))).write(
      ScreenshotsCompanion(
        category: Value(category),
        isCategoryManual: const Value(true),
      ),
    );
  }

  /// Updates the user's personal note on a screenshot.
  Future<void> updateUserNote(String id, String note) async {
    await (update(screenshots)..where((t) => t.id.equals(id))).write(
      ScreenshotsCompanion(userNote: Value(note)),
    );
  }

  /// Pins or unpins a screenshot.
  Future<void> setPinned(String id, {required bool isPinned}) async {
    await (update(screenshots)..where((t) => t.id.equals(id))).write(
      ScreenshotsCompanion(isPinned: Value(isPinned)),
    );
  }

  /// Archives or unarchives a screenshot.
  Future<void> setArchived(String id, {required bool isArchived}) async {
    await (update(screenshots)..where((t) => t.id.equals(id))).write(
      ScreenshotsCompanion(isArchived: Value(isArchived)),
    );
  }

  /// Removes a screenshot row (the `screenshots_ad` trigger also removes it
  /// from `screenshots_fts`).
  Future<int> deleteScreenshotById(String id) {
    return (delete(screenshots)..where((t) => t.id.equals(id))).go();
  }

  /// Returns all screenshot asset IDs currently stored in the database.
  Future<Set<String>> getAllScreenshotIds() async {
    final rows = await customSelect(
      'SELECT id FROM screenshots',
      readsFrom: {screenshots},
    ).get();
    return {for (final row in rows) row.read<String>('id')};
  }

  /// Batch-deletes screenshot rows by ID (FTS5 trigger cleans up each entry).
  Future<int> deleteScreenshotsByIds(Iterable<String> ids) async {
    final idList = ids.toList();
    if (idList.isEmpty) {
      return 0;
    }

    return transaction(() async {
      var deleted = 0;
      // Chunk IN (...) clauses to stay well below SQLite's parameter limit.
      const chunkSize = 200;
      for (var i = 0; i < idList.length; i += chunkSize) {
        final end = (i + chunkSize).clamp(0, idList.length);
        final chunk = idList.sublist(i, end);
        deleted += await (delete(screenshots)
              ..where((t) => t.id.isIn(chunk)))
            .go();
      }
      return deleted;
    });
  }

  /// Marks every stored screenshot as `pending` with `retry_count = 0` so it
  /// will be re-indexed, while preserving notes, pins, archive flags, and
  /// manual category overrides.
  Future<int> resetAllForReindex() {
    return update(screenshots).write(
      const ScreenshotsCompanion(
        status: Value(ScreenshotStatus.pending),
        retryCount: Value(0),
        indexedAt: Value(null),
      ),
    );
  }

  /// Resets all `failed` screenshots back to `pending` with `retry_count = 0`
  /// so the user can manually retry even items that hit the 3-retry cap.
  Future<int> resetFailedForRetry() {
    return (update(screenshots)
          ..where((t) => t.status.equals(ScreenshotStatus.failed)))
        .write(
          const ScreenshotsCompanion(
            status: Value(ScreenshotStatus.pending),
            retryCount: Value(0),
          ),
        );
  }

  /// Clears all rows from `screenshots` (and `screenshots_fts` via triggers)
  /// without touching any actual screenshot files on the device.
  Future<int> clearScreenshotIndex() {
    return delete(screenshots).go();
  }

  /// Merges FTS5 b-tree segments so prefix and `bm25` searches stay fast across
  /// hundreds or thousands of indexed screenshots.
  Future<void> optimizeFtsIndex() {
    return customStatement(
      "INSERT INTO screenshots_fts(screenshots_fts) VALUES('optimize');",
    );
  }

  /// Fetches indexed screenshots (optionally filtered by [category]), ordered
  /// pinned first, then newest first.
  Future<List<Screenshot>> listIndexedScreenshots({
    String? category,
    bool includeArchived = false,
    int limit = 100,
    int offset = 0,
  }) {
    final query = select(screenshots)
      ..where((t) {
        Expression<bool> expr = t.status.equals(ScreenshotStatus.done);
        if (!includeArchived) {
          expr = expr & t.isArchived.equals(false);
        }
        if (category != null && category.isNotEmpty) {
          expr = expr & t.category.equals(category);
        }
        return expr;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.isPinned),
        (t) => OrderingTerm.desc(t.takenAt),
      ])
      ..limit(limit, offset: offset);
    return query.get();
  }

  /// Runs a safe FTS5 search over OCR text, labels, category, and user notes.
  ///
  /// Returns an empty list if [rawQuery] contains no searchable tokens.
  Future<List<SearchScreenshotsResult>> search(
    String rawQuery, {
    String? category,
    bool includeArchived = false,
    int limit = 50,
    int offset = 0,
    String highlightStart = FtsQueryBuilder.defaultHighlightStart,
    String highlightEnd = FtsQueryBuilder.defaultHighlightEnd,
  }) async {
    final ftsQuery = FtsQueryBuilder.build(rawQuery);
    if (ftsQuery == null) {
      return const [];
    }

    return searchScreenshots(
      highlightStart,
      highlightEnd,
      ftsQuery,
      includeArchived ? 1 : 0,
      category ?? '',
      limit,
      offset,
    ).get();
  }

  /// Reads a persisted app setting value by [key].
  Future<String?> getSetting(String key) async {
    final row =
        await (select(appSettings)..where((t) => t.settingKey.equals(key)))
            .getSingleOrNull();
    return row?.settingValue;
  }

  /// Stores or updates a persisted app setting value using `ON CONFLICT DO UPDATE`.
  Future<void> setSetting(String key, String value) async {
    await into(appSettings).insert(
      AppSettingsCompanion.insert(settingKey: key, settingValue: value),
      onConflict: DoUpdate(
        (_) => AppSettingsCompanion(settingValue: Value(value)),
      ),
    );
  }
}
