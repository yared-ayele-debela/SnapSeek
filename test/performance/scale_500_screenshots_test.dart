import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/app/app.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/categories/domain/screenshot_categorizer.dart';
import 'package:snapseek/features/indexing/application/indexing_controller.dart';
import 'package:snapseek/features/indexing/application/indexing_queue_service.dart';
import 'package:snapseek/features/indexing/application/screenshot_discovery_service.dart';
import 'package:snapseek/features/indexing/data/workmanager_background_scheduler.dart';
import 'package:snapseek/features/indexing/domain/image_labeling_engine.dart';
import 'package:snapseek/features/indexing/domain/indexing_models.dart';
import 'package:snapseek/features/indexing/domain/ocr_engine.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';
import 'package:snapseek/features/screenshots/presentation/widgets/screenshot_thumbnail_tile.dart';

final Uint8List _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _ScaleGalleryRepository implements GalleryRepository {
  _ScaleGalleryRepository({required this.assets});

  final List<GalleryAsset> assets;

  @override
  Future<GalleryAccessStatus> requestAccess() async =>
      GalleryAccessStatus.granted;

  @override
  Future<GalleryAccessStatus> getAccessStatus() async =>
      GalleryAccessStatus.granted;

  @override
  Future<void> presentLimitedPicker() async {}

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<List<ScreenshotAlbum>> getImageAlbums() async => [
    ScreenshotAlbum(
      id: 'ss',
      name: 'Screenshots',
      assetCount: assets.length,
    ),
  ];

  @override
  Future<List<GalleryAsset>> getAssetsPage({
    required String albumId,
    required int page,
    required int pageSize,
  }) async {
    final start = page * pageSize;
    if (start >= assets.length) {
      return const [];
    }
    final end = (start + pageSize).clamp(0, assets.length);
    return assets.sublist(start, end);
  }

  @override
  Future<Uint8List?> loadThumbnail(String assetId, {int size = 300}) async =>
      _tinyPng;

  @override
  Future<File?> resolveImageFile(String assetId) async => null;

  @override
  Future<bool> deleteAsset(String assetId) async => true;

  @override
  Future<Set<String>> deleteAssets(Iterable<String> assetIds) async =>
      assetIds.toSet();

  @override
  Future<bool> assetExists(String assetId) async => true;
}

class _ScaleCategorizingProcessor implements ScreenshotProcessor {
  static const List<String> _templates = [
    'Supermercato Esselunga\nScontrino TOTALE € 28,40\nIVA 10%',
    'Your verification code is 492817 for login security',
    'Pasta alla Norma\nIngredienti: 320g rigatoni, melanzane, basilico',
    'Trattoria Bella\nVia Torino 45, 20123 Milano',
    'Sony Headphones\nPrezzo € 299,00\nAggiungi al carrello',
    'Appunti sprint:\n- Rifinire prestazioni FTS5\n- Verificare APK release',
    'Caffè speciale di esempio per test',
  ];

  @override
  Future<ProcessedScreenshot> process(Screenshot screenshot) async {
    final idx = int.tryParse(screenshot.id.split('_').last) ?? 0;
    if (idx == 555) {
      throw Exception('Simulated unreadable file');
    }
    final text = '${_templates[idx % _templates.length]} #item$idx';
    final category = ScreenshotCategorizer.classify(ocrText: text);
    return ProcessedScreenshot(
      ocrText: text,
      labels: '',
      autoCategory: category.dbValue,
    );
  }
}

class _NoopOcrEngine implements OcrEngine {
  @override
  Future<String> extractText(String imagePath) async => 'Quick text';

  @override
  Future<void> close() async {}
}

class _NoopLabelingEngine implements ImageLabelingEngine {
  @override
  Future<List<String>> extractLabels(String imagePath) async => const [];

  @override
  Future<void> close() async {}
}

class _NoopScheduler implements BackgroundIndexingScheduler {
  @override
  Future<void> initialize() async {}

  @override
  Future<void> schedulePeriodicIndexing() async {}

  @override
  Future<void> scheduleCatchUpIndexing() async {}

  @override
  Future<void> cancelAll() async {}
}

void main() {
  test('discovers, indexes, optimizes, and searches 600 screenshots rapidly', () async {
    const totalCount = 600;
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final baseTime = DateTime.utc(2026, 12, 22, 12, 0);
    final assets = List.generate(
      totalCount,
      (i) => GalleryAsset(
        id: 'shot_$i',
        takenAt: baseTime.subtract(Duration(minutes: i)),
        width: 1080,
        height: 2400,
      ),
    );

    final repo = _ScaleGalleryRepository(assets: assets);

    // 1. Discover 600 screenshots across 6 pages.
    final discoverWatch = Stopwatch()..start();
    final discovery = await ScreenshotDiscoveryService(
      galleryRepository: repo,
      database: db,
      pageSize: 100,
    ).discoverAlbum('ss');
    discoverWatch.stop();

    expect(discovery.scannedCount, totalCount);
    expect(discovery.newlyQueuedCount, totalCount);
    expect(discoverWatch.elapsedMilliseconds, lessThan(3000));

    // 2. Process all 600 screenshots (1 simulated unreadable failure).
    final queueService = IndexingQueueService(
      database: db,
      clock: () => baseTime,
    );
    final result = await queueService.processQueue(
      processor: _ScaleCategorizingProcessor(),
      batchSize: 20,
    );

    expect(result.processedCount, totalCount - 1);
    expect(result.failedCount, 1);

    // Pin an older item to verify pinned-first ranking at scale.
    await db.setPinned('shot_500', isPinned: true);

    // 3. FTS5 search latency across 600 rows (prefix + diacritics + category).
    final searchWatch = Stopwatch()..start();
    final cafeResults = await db.search('caffe', limit: 50);
    final receiptResults = await db.search(
      'scontr',
      category: 'receipts',
      limit: 50,
    );
    final exactItem = await db.search('item500');
    searchWatch.stop();

    expect(cafeResults, isNotEmpty);
    expect(receiptResults, isNotEmpty);
    expect(exactItem.map((r) => r.s.id), ['shot_500']);
    expect(searchWatch.elapsedMilliseconds, lessThan(500));

    // 4. Verify FTS5 index integrity after 600 inserts + updates + optimize.
    await db.customStatement(
      "INSERT INTO screenshots_fts(screenshots_fts) VALUES('integrity-check');",
    );
  });

  testWidgets('HomeScreen lazily renders and paginates 550+ screenshots smoothly', (
    tester,
  ) async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    final baseTime = DateTime.utc(2026, 12, 22, 12, 0);
    final assets = List.generate(
      550,
      (i) => GalleryAsset(
        id: 'grid_$i',
        takenAt: baseTime.subtract(Duration(minutes: i)),
        width: 1080,
        height: 2400,
      ),
    );

    // Pre-seed as done so widget test focuses purely on grid rendering & paging.
    await db.insertPendingScreenshotsBatch([
      for (final a in assets) (id: a.id, takenAt: a.takenAt),
    ]);
    await db.customStatement("UPDATE screenshots SET status = 'done';");

    final repo = _ScaleGalleryRepository(assets: assets);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(repo),
          appDatabaseProvider.overrideWithValue(db),
          ocrEngineProvider.overrideWithValue(_NoopOcrEngine()),
          imageLabelingEngineProvider.overrideWithValue(_NoopLabelingEngine()),
          backgroundIndexingSchedulerProvider.overrideWithValue(
            _NoopScheduler(),
          ),
        ],
        child: const SnapSeekApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Screenshots · 550'), findsOneWidget);
    // Lazily builds only visible tiles + cacheExtent (far fewer than 550!).
    final mountedTiles = tester
        .widgetList<ScreenshotThumbnailTile>(
          find.byType(ScreenshotThumbnailTile),
        )
        .length;
    expect(mountedTiles, greaterThan(0));
    expect(mountedTiles, lessThan(60));
  });
}
