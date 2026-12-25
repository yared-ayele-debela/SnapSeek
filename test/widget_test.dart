import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/app/app.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/application/indexing_controller.dart';
import 'package:snapseek/features/indexing/data/workmanager_background_scheduler.dart';
import 'package:snapseek/features/indexing/domain/image_labeling_engine.dart';
import 'package:snapseek/features/indexing/domain/ocr_engine.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';
import 'package:snapseek/features/screenshots/presentation/widgets/screenshot_thumbnail_tile.dart';

/// Valid 1x1 transparent PNG so Image.memory decodes cleanly in widget tests.
final Uint8List _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _FakeGalleryRepository implements GalleryRepository {
  _FakeGalleryRepository({
    required this.status,
    required this.sampleFile,
    this.albums = const [],
    this.assetsByAlbum = const {},
    this.missingAssetIds = const {},
  });

  GalleryAccessStatus status;
  final File sampleFile;
  List<ScreenshotAlbum> albums;
  Map<String, List<GalleryAsset>> assetsByAlbum;
  Set<String> missingAssetIds;
  int openSettingsCalls = 0;
  int presentLimitedCalls = 0;

  @override
  Future<GalleryAccessStatus> requestAccess() async => status;

  @override
  Future<GalleryAccessStatus> getAccessStatus() async => status;

  @override
  Future<void> presentLimitedPicker() async {
    presentLimitedCalls++;
  }

  @override
  Future<void> openAppSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<List<ScreenshotAlbum>> getImageAlbums() async => albums;

  @override
  Future<List<GalleryAsset>> getAssetsPage({
    required String albumId,
    required int page,
    required int pageSize,
  }) async {
    final all = assetsByAlbum[albumId] ?? const [];
    final start = page * pageSize;
    if (start >= all.length) {
      return const [];
    }
    final end = (start + pageSize).clamp(0, all.length);
    return all.sublist(start, end);
  }

  @override
  Future<Uint8List?> loadThumbnail(String assetId, {int size = 300}) async {
    return _tinyPng;
  }

  @override
  Future<File?> resolveImageFile(String assetId) async {
    if (missingAssetIds.contains(assetId)) {
      return null;
    }
    return sampleFile;
  }

  @override
  Future<bool> deleteAsset(String assetId) async => true;

  @override
  Future<Set<String>> deleteAssets(Iterable<String> assetIds) async =>
      assetIds.toSet();

  @override
  Future<bool> assetExists(String assetId) async =>
      !missingAssetIds.contains(assetId);
}

class _FakeOcrEngine implements OcrEngine {
  @override
  Future<String> extractText(String imagePath) async => 'Sample OCR text';

  @override
  Future<void> close() async {}
}

class _FakeImageLabelingEngine implements ImageLabelingEngine {
  @override
  Future<List<String>> extractLabels(String imagePath) async => const [
    'Screenshot',
    'Food',
  ];

  @override
  Future<void> close() async {}
}

class _FakeBackgroundScheduler implements BackgroundIndexingScheduler {
  int periodicCalls = 0;
  int catchUpCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> schedulePeriodicIndexing() async {
    periodicCalls++;
  }

  @override
  Future<void> scheduleCatchUpIndexing() async {
    catchUpCalls++;
  }

  @override
  Future<void> cancelAll() async {}
}

List<GalleryAsset> _makeAssets(int count) {
  return List.generate(
    count,
    (i) => GalleryAsset(
      id: 'asset_$i',
      takenAt: DateTime(2026, 12, 22, 10, i),
      width: 1080,
      height: 2400,
    ),
  );
}

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late File sampleFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('snapseek_widget_test_');
    sampleFile = await File('${tempDir.path}/sample.png').writeAsBytes(_tinyPng);
    db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('SnapSeekApp configures Material 3 light and dark themes', (
    tester,
  ) async {
    final fakeRepo = _FakeGalleryRepository(
      status: GalleryAccessStatus.denied,
      sampleFile: sampleFile,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(fakeRepo),
          appDatabaseProvider.overrideWithValue(db),
          ocrEngineProvider.overrideWithValue(_FakeOcrEngine()),
          imageLabelingEngineProvider.overrideWithValue(
            _FakeImageLabelingEngine(),
          ),
        ],
        child: const SnapSeekApp(),
      ),
    );
    await tester.pumpAndSettle();

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(materialApp.themeMode, ThemeMode.system);
    expect(materialApp.theme?.useMaterial3, isTrue);
    expect(materialApp.theme?.brightness, Brightness.light);
    expect(materialApp.darkTheme?.useMaterial3, isTrue);
    expect(materialApp.darkTheme?.brightness, Brightness.dark);
  });

  testWidgets('discovers and runs foreground OCR over queued screenshots', (
    tester,
  ) async {
    final fakeRepo = _FakeGalleryRepository(
      status: GalleryAccessStatus.granted,
      sampleFile: sampleFile,
      albums: const [
        ScreenshotAlbum(id: 'all', name: 'Recent', assetCount: 10, isAll: true),
        ScreenshotAlbum(id: 'ss', name: 'Screenshots', assetCount: 4),
      ],
      assetsByAlbum: {
        'ss': _makeAssets(4),
      },
    );

    final scheduler = _FakeBackgroundScheduler();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(fakeRepo),
          appDatabaseProvider.overrideWithValue(db),
          ocrEngineProvider.overrideWithValue(_FakeOcrEngine()),
          imageLabelingEngineProvider.overrideWithValue(
            _FakeImageLabelingEngine(),
          ),
          backgroundIndexingSchedulerProvider.overrideWithValue(scheduler),
        ],
        child: const SnapSeekApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SnapSeek'), findsOneWidget);
    expect(find.text('Screenshots · 4'), findsOneWidget);
    expect(find.byType(ScreenshotThumbnailTile), findsNWidgets(4));
    expect(find.text('All 4 screenshots indexed'), findsOneWidget);
    expect(scheduler.periodicCalls, 1);

    final counts = await db.getQueueCounts();
    expect(counts, const QueueCounts(pending: 0, done: 4, failed: 0));
    expect((await db.search('Sample')).length, 4);
  });

  testWidgets('shows failure summary and Retry action when one image is unreadable', (
    tester,
  ) async {
    final fakeRepo = _FakeGalleryRepository(
      status: GalleryAccessStatus.granted,
      sampleFile: sampleFile,
      albums: const [
        ScreenshotAlbum(id: 'ss', name: 'Screenshots', assetCount: 3),
      ],
      assetsByAlbum: {
        'ss': _makeAssets(3),
      },
      missingAssetIds: {'asset_1'},
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(fakeRepo),
          appDatabaseProvider.overrideWithValue(db),
          ocrEngineProvider.overrideWithValue(_FakeOcrEngine()),
          imageLabelingEngineProvider.overrideWithValue(
            _FakeImageLabelingEngine(),
          ),
        ],
        child: const SnapSeekApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 indexed · 1 failed'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('shows permission screen when denied and recovers on grant', (
    tester,
  ) async {
    final fakeRepo = _FakeGalleryRepository(
      status: GalleryAccessStatus.denied,
      sampleFile: sampleFile,
      albums: const [
        ScreenshotAlbum(id: 'ss', name: 'Screenshots', assetCount: 2),
      ],
      assetsByAlbum: {
        'ss': _makeAssets(2),
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(fakeRepo),
          appDatabaseProvider.overrideWithValue(db),
          ocrEngineProvider.overrideWithValue(_FakeOcrEngine()),
          imageLabelingEngineProvider.overrideWithValue(
            _FakeImageLabelingEngine(),
          ),
        ],
        child: const SnapSeekApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gallery access needed'), findsOneWidget);

    await tester.tap(find.text('Open Settings'));
    await tester.pump();
    expect(fakeRepo.openSettingsCalls, 1);

    fakeRepo.status = GalleryAccessStatus.granted;
    await tester.tap(find.text('Grant Access'));
    await tester.pumpAndSettle();

    expect(find.byType(ScreenshotThumbnailTile), findsNWidgets(2));
  });

  testWidgets('shows partial access banner and never deletes hidden indexed rows', (
    tester,
  ) async {
    // Seed an already-indexed screenshot that is NOT part of the partial
    // selection (hidden, NOT deleted!).
    final earlier = DateTime.utc(2026, 12, 1, 9, 0);
    await db.insertPendingScreenshot(id: 'hidden_shot', takenAt: earlier);
    await db.saveIndexedContent(
      id: 'hidden_shot',
      ocrText: 'Hidden screenshot secret note',
      labels: '',
      autoCategory: 'notes',
      indexedAt: earlier,
    );

    final fakeRepo = _FakeGalleryRepository(
      status: GalleryAccessStatus.partial,
      sampleFile: sampleFile,
      albums: const [
        ScreenshotAlbum(id: 'all', name: 'Recent', assetCount: 3, isAll: true),
      ],
      assetsByAlbum: {
        'all': _makeAssets(3),
      },
      missingAssetIds: {'hidden_shot'},
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(fakeRepo),
          appDatabaseProvider.overrideWithValue(db),
          ocrEngineProvider.overrideWithValue(_FakeOcrEngine()),
          imageLabelingEngineProvider.overrideWithValue(
            _FakeImageLabelingEngine(),
          ),
          backgroundIndexingSchedulerProvider.overrideWithValue(
            _FakeBackgroundScheduler(),
          ),
        ],
        child: const SnapSeekApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Showing selected photos only'), findsOneWidget);
    expect(find.byType(ScreenshotThumbnailTile), findsNWidgets(3));

    // Hidden photo MUST remain in Drift under partial access!
    final preserved = await db.getScreenshotById('hidden_shot');
    expect(preserved?.ocrText, 'Hidden screenshot secret note');

    await tester.tap(find.text('Manage'));
    await tester.pumpAndSettle();
    expect(fakeRepo.presentLimitedCalls, 1);
  });

  testWidgets('persists manually chosen folder when no screenshots album is detected', (
    tester,
  ) async {
    final fakeRepo = _FakeGalleryRepository(
      status: GalleryAccessStatus.granted,
      sampleFile: sampleFile,
      albums: const [
        ScreenshotAlbum(id: 'cam', name: 'Camera', assetCount: 10),
        ScreenshotAlbum(id: 'custom', name: 'Saved Captures', assetCount: 3),
      ],
      assetsByAlbum: {
        'custom': _makeAssets(3),
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(fakeRepo),
          appDatabaseProvider.overrideWithValue(db),
          ocrEngineProvider.overrideWithValue(_FakeOcrEngine()),
          imageLabelingEngineProvider.overrideWithValue(
            _FakeImageLabelingEngine(),
          ),
        ],
        child: const SnapSeekApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Screenshots folder not found'), findsOneWidget);

    await tester.tap(find.text('Choose Folder'));
    await tester.pumpAndSettle();

    expect(find.text('Choose screenshot folder'), findsOneWidget);
    await tester.tap(find.text('Saved Captures'));
    await tester.pumpAndSettle();

    expect(find.text('Saved Captures · 3'), findsOneWidget);
    expect(find.byType(ScreenshotThumbnailTile), findsNWidgets(3));
    expect(
      await db.getSetting(AppSettingKeys.selectedAlbumId),
      'custom',
    );
  });

  testWidgets('displays category badges and filters Home grid by category chip', (
    tester,
  ) async {
    final now = DateTime.utc(2026, 12, 22, 12, 0);
    await db.insertPendingScreenshotsBatch([
      (id: 'asset_0', takenAt: now),
      (id: 'asset_1', takenAt: now.subtract(const Duration(minutes: 1))),
    ]);
    await db.saveIndexedContent(
      id: 'asset_0',
      ocrText: 'TOTALE EUR 14.50 Scontrino',
      labels: '',
      autoCategory: 'receipts',
      indexedAt: now,
    );
    await db.saveIndexedContent(
      id: 'asset_1',
      ocrText: 'Your verification code is 492817',
      labels: '',
      autoCategory: 'codes_and_passwords',
      indexedAt: now,
    );

    final fakeRepo = _FakeGalleryRepository(
      status: GalleryAccessStatus.granted,
      sampleFile: sampleFile,
      albums: const [
        ScreenshotAlbum(id: 'ss', name: 'Screenshots', assetCount: 2),
      ],
      assetsByAlbum: {
        'ss': _makeAssets(2),
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(fakeRepo),
          appDatabaseProvider.overrideWithValue(db),
          ocrEngineProvider.overrideWithValue(_FakeOcrEngine()),
          imageLabelingEngineProvider.overrideWithValue(
            _FakeImageLabelingEngine(),
          ),
          backgroundIndexingSchedulerProvider.overrideWithValue(
            _FakeBackgroundScheduler(),
          ),
        ],
        child: const SnapSeekApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Both thumbnails are shown with their category badges & chip counts.
    expect(find.byType(ScreenshotThumbnailTile), findsNWidgets(2));
    expect(find.text('Receipts (1)'), findsOneWidget);
    expect(find.text('Codes & Passwords (1)'), findsOneWidget);

    // Tap Receipts chip -> filters Home grid to only the 1 receipt screenshot.
    await tester.tap(find.text('Receipts (1)'));
    await tester.pumpAndSettle();
    expect(find.byType(ScreenshotThumbnailTile), findsOneWidget);

    // Tap All chip -> shows all screenshots again.
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.byType(ScreenshotThumbnailTile), findsNWidgets(2));
  });
}
