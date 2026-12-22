import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('AppDatabase schema & CRUD', () {
    test('inserts pending screenshot with expected defaults and ignores duplicates', () async {
      final takenAt = DateTime.utc(2026, 12, 22, 10, 30);
      await db.insertPendingScreenshot(id: 'img_1', takenAt: takenAt);

      final row = await db.getScreenshotById('img_1');
      expect(row, isNotNull);
      expect(row!.id, 'img_1');
      expect(row.takenAt.toUtc(), takenAt);
      expect(row.ocrText, '');
      expect(row.labels, '');
      expect(row.category, 'other');
      expect(row.isCategoryManual, isFalse);
      expect(row.userNote, '');
      expect(row.isPinned, isFalse);
      expect(row.isArchived, isFalse);
      expect(row.status, ScreenshotStatus.pending);
      expect(row.retryCount, 0);
      expect(row.indexedAt, isNull);

      // Enrich the row, then re-insert as pending -> must NOT overwrite.
      await db.saveIndexedContent(
        id: 'img_1',
        ocrText: 'TOTALE EUR 12.50',
        labels: 'receipt paper',
        autoCategory: 'receipts',
        indexedAt: DateTime.utc(2026, 12, 22, 10, 31),
      );
      await db.insertPendingScreenshot(
        id: 'img_1',
        takenAt: DateTime.utc(2026, 12, 22, 11, 0),
      );

      final preserved = await db.getScreenshotById('img_1');
      expect(preserved!.ocrText, 'TOTALE EUR 12.50');
      expect(preserved.status, ScreenshotStatus.done);
    });

    test('manual category override is never overwritten by re-indexing', () async {
      await db.insertPendingScreenshot(
        id: 'img_2',
        takenAt: DateTime.utc(2026, 12, 22, 12, 0),
      );
      await db.setManualCategory('img_2', 'recipes');

      await db.saveIndexedContent(
        id: 'img_2',
        ocrText: 'TOTALE IVA 22%',
        labels: 'receipt',
        autoCategory: 'receipts',
        indexedAt: DateTime.utc(2026, 12, 22, 12, 5),
      );

      final row = await db.getScreenshotById('img_2');
      expect(row!.category, 'recipes');
      expect(row.isCategoryManual, isTrue);
      expect(row.ocrText, 'TOTALE IVA 22%');
    });

    test('persists and updates app_settings values', () async {
      expect(await db.getSetting('selected_album_id'), isNull);

      await db.setSetting('selected_album_id', 'bucket_123');
      expect(await db.getSetting('selected_album_id'), 'bucket_123');

      await db.setSetting('selected_album_id', 'bucket_456');
      expect(await db.getSetting('selected_album_id'), 'bucket_456');
    });
  });

  group('FTS5 triggers, tokenizer, ranking, and escaping', () {
    test('keeps screenshots_fts in sync on insert, update, and delete', () async {
      await db.insertPendingScreenshot(
        id: 's1',
        takenAt: DateTime.utc(2026, 12, 22, 9, 0),
      );
      await db.saveIndexedContent(
        id: 's1',
        ocrText: 'Booking confirmation Milan',
        labels: 'ticket barcode',
        autoCategory: 'notes',
        indexedAt: DateTime.utc(2026, 12, 22, 9, 1),
      );
      await db.updateUserNote('s1', 'train to Florence');

      // Matches across ocr_text, labels, category, and user_note.
      expect((await db.search('Milan')).map((r) => r.s.id), ['s1']);
      expect((await db.search('barcode')).map((r) => r.s.id), ['s1']);
      expect((await db.search('notes')).map((r) => r.s.id), ['s1']);
      expect((await db.search('Florence')).map((r) => r.s.id), ['s1']);

      // Update user_note -> old term removed, new term indexed.
      await db.updateUserNote('s1', 'hotel in Rome');
      expect(await db.search('Florence'), isEmpty);
      expect((await db.search('Rome')).map((r) => r.s.id), ['s1']);

      // Update non-FTS columns -> FTS remains valid and intact.
      await db.setPinned('s1', isPinned: true);
      await db.customStatement(
        "INSERT INTO screenshots_fts(screenshots_fts) VALUES('integrity-check');",
      );

      // Delete row -> removed from FTS5 index.
      await db.deleteScreenshotById('s1');
      expect(await db.search('Milan'), isEmpty);
      expect(await db.search('Rome'), isEmpty);
      await db.customStatement(
        "INSERT INTO screenshots_fts(screenshots_fts) VALUES('integrity-check');",
      );
    });

    test('supports unicode61 remove_diacritics 2, prefix matching, and no porter stemmer', () async {
      await db.insertPendingScreenshot(
        id: 'it_1',
        takenAt: DateTime.utc(2026, 12, 22, 10, 0),
      );
      await db.saveIndexedContent(
        id: 'it_1',
        ocrText: 'Caffè espresso, ingredienti freschi, perché no, run fast',
        labels: 'coffee beverage',
        autoCategory: 'recipes',
        indexedAt: DateTime.utc(2026, 12, 22, 10, 1),
      );

      // Diacritics removed in both directions.
      expect((await db.search('caffe')).map((r) => r.s.id), ['it_1']);
      expect((await db.search('perche')).map((r) => r.s.id), ['it_1']);
      expect((await db.search('caffè')).map((r) => r.s.id), ['it_1']);

      // Prefix matching works.
      expect((await db.search('ingred')).map((r) => r.s.id), ['it_1']);
      expect((await db.search('espr')).map((r) => r.s.id), ['it_1']);

      // Porter stemmer is NOT enabled: "running" does not match "run".
      expect(await db.search('running'), isEmpty);
    });

    test('ranks pinned items first, then bm25 relevance, with highlighted snippets', () async {
      final now = DateTime.utc(2026, 12, 22, 14, 0);
      for (final id in ['weak', 'strong', 'pinned_weak']) {
        await db.insertPendingScreenshot(id: id, takenAt: now);
      }

      await db.saveIndexedContent(
        id: 'weak',
        ocrText: 'Random long note mentioning pasta once at the end of a paragraph',
        labels: '',
        autoCategory: 'notes',
        indexedAt: now,
      );
      await db.saveIndexedContent(
        id: 'strong',
        ocrText: 'Pasta recipe: fresh pasta sauce for pasta lovers',
        labels: 'pasta',
        autoCategory: 'recipes',
        indexedAt: now,
      );
      await db.saveIndexedContent(
        id: 'pinned_weak',
        ocrText: 'Shopping list with pasta and several unrelated items for later',
        labels: '',
        autoCategory: 'notes',
        indexedAt: now,
      );
      await db.setPinned('pinned_weak', isPinned: true);

      final results = await db.search(
        'pasta',
        highlightStart: '[[',
        highlightEnd: ']]',
      );

      expect(results.map((r) => r.s.id).toList(), [
        'pinned_weak',
        'strong',
        'weak',
      ]);
      expect(results[1].matchSnippet, contains('[['));
      expect(results[1].matchSnippet, contains(']]'));
      // Stronger bm25 match has a more negative score than the weaker match.
      expect(results[1].rank, lessThan(results[2].rank));
    });

    test('filters by category and excludes archived items by default', () async {
      final now = DateTime.utc(2026, 12, 22, 15, 0);
      await db.insertPendingScreenshot(id: 'r1', takenAt: now);
      await db.insertPendingScreenshot(id: 'r2', takenAt: now);

      await db.saveIndexedContent(
        id: 'r1',
        ocrText: 'Espresso receipt total 3.00',
        labels: '',
        autoCategory: 'receipts',
        indexedAt: now,
      );
      await db.saveIndexedContent(
        id: 'r2',
        ocrText: 'Espresso recipe with oat milk',
        labels: '',
        autoCategory: 'recipes',
        indexedAt: now,
      );
      await db.setArchived('r1', isArchived: true);

      // Archived excluded by default.
      expect((await db.search('espresso')).map((r) => r.s.id), ['r2']);
      // Included when requested.
      expect(
        (await db.search('espresso', includeArchived: true)).length,
        2,
      );
      // Category filter works.
      expect(
        (await db.search(
          'espresso',
          category: 'receipts',
          includeArchived: true,
        )).map((r) => r.s.id),
        ['r1'],
      );
    });

    test('safely handles quotes, symbols, and FTS5 operators without throwing', () async {
      await db.insertPendingScreenshot(
        id: 'q1',
        takenAt: DateTime.utc(2026, 12, 22, 16, 0),
      );
      await db.saveIndexedContent(
        id: 'q1',
        ocrText: 'Code: NOT-4242 "verified"',
        labels: '',
        autoCategory: 'codes_and_passwords',
        indexedAt: DateTime.utc(2026, 12, 22, 16, 1),
      );

      expect(await db.search('""" --- *** ::: () ^'), isEmpty);
      expect(await db.search('"unclosed quote'), isEmpty);
      expect(
        (await db.search('NOT (4242) "verif')).map((r) => r.s.id),
        ['q1'],
      );
    });
  });
}
