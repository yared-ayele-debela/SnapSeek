import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/core/theme/theme_mode_controller.dart';
import 'package:snapseek/features/indexing/application/indexing_controller.dart';
import 'package:snapseek/features/indexing/data/workmanager_background_scheduler.dart';
import 'package:snapseek/features/indexing/domain/image_labeling_engine.dart';
import 'package:snapseek/features/indexing/domain/ocr_engine.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';
import 'package:snapseek/features/settings/presentation/settings_screen.dart';

final Uint8List _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _FakeSettingsGalleryRepository implements GalleryRepository {
  _FakeSettingsGalleryRepository(this.sampleFile);

  final File sampleFile;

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
  Future<List<ScreenshotAlbum>> getImageAlbums() async => const [
    ScreenshotAlbum(id: 'ss', name: 'Screenshots', assetCount: 1),
  ];

  @override
  Future<List<GalleryAsset>> getAssetsPage({
    required String albumId,
    required int page,
    required int pageSize,
  }) async {
    if (page > 0) {
      return const [];
    }
    return [
      GalleryAsset(
        id: 'shot_1',
        takenAt: DateTime.utc(2026, 12, 22, 12, 0),
        width: 1080,
        height: 2400,
      ),
    ];
  }

  @override
  Future<Uint8List?> loadThumbnail(String assetId, {int size = 300}) async =>
      _tinyPng;

  @override
  Future<File?> resolveImageFile(String assetId) async => sampleFile;

  @override
  Future<bool> deleteAsset(String assetId) async => true;

  @override
  Future<Set<String>> deleteAssets(Iterable<String> assetIds) async =>
      assetIds.toSet();

  @override
  Future<bool> assetExists(String assetId) async => true;
}

class _FakeOcrEngine implements OcrEngine {
  int calls = 0;

  @override
  Future<String> extractText(String imagePath) async {
    calls++;
    return 'TOTALE EUR 19.99 Scontrino';
  }

  @override
  Future<void> close() async {}
}

class _FakeLabelingEngine implements ImageLabelingEngine {
  @override
  Future<List<String>> extractLabels(String imagePath) async => const [];

  @override
  Future<void> close() async {}
}

class _FakeScheduler implements BackgroundIndexingScheduler {
  int cancelAllCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> schedulePeriodicIndexing() async {}

  @override
  Future<void> scheduleCatchUpIndexing() async {}

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
  }
}

void main() {
  late AppDatabase db;
  late Directory tempDir;
  late File sampleFile;
  late _FakeOcrEngine ocrEngine;
  late _FakeScheduler scheduler;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('snapseek_settings_test_');
    sampleFile = await File('${tempDir.path}/s.png').writeAsBytes(_tinyPng);
    db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    ocrEngine = _FakeOcrEngine();
    scheduler = _FakeScheduler();

    final now = DateTime.utc(2026, 12, 22, 12, 0);
    await db.insertPendingScreenshot(id: 'shot_1', takenAt: now);
    await db.saveIndexedContent(
      id: 'shot_1',
      ocrText: 'Old OCR text',
      labels: '',
      autoCategory: 'other',
      indexedAt: now,
    );
    await db.setManualCategory('shot_1', 'recipes');
    await db.updateUserNote('shot_1', 'Keep this note');
    await db.setPinned('shot_1', isPinned: true);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('re-indexes while preserving manual category/note/pin and clears index cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        galleryRepositoryProvider.overrideWithValue(
          _FakeSettingsGalleryRepository(sampleFile),
        ),
        ocrEngineProvider.overrideWithValue(ocrEngine),
        imageLabelingEngineProvider.overrideWithValue(_FakeLabelingEngine()),
        backgroundIndexingSchedulerProvider.overrideWithValue(scheduler),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Theme mode switches and persists to app_settings.
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(await db.getSetting(AppSettingKeys.themeMode), 'dark');

    // Re-index all screenshots -> re-runs OCR but preserves manual category,
    // note, and pin!
    await tester.tap(find.text('Re-index all screenshots'));
    await tester.pumpAndSettle();
    expect(find.text('Re-index all screenshots?'), findsOneWidget);
    await tester.tap(find.text('Re-index'));
    await tester.pumpAndSettle();

    expect(ocrEngine.calls, greaterThanOrEqualTo(1));
    final reindexed = await db.getScreenshotById('shot_1');
    expect(reindexed!.ocrText, 'TOTALE EUR 19.99 Scontrino');
    expect(reindexed.category, 'recipes');
    expect(reindexed.isCategoryManual, isTrue);
    expect(reindexed.userNote, 'Keep this note');
    expect(reindexed.isPinned, isTrue);

    // Clear local index -> wipes DB rows and FTS5, cancels WorkManager, never
    // touches sampleFile on disk!
    await tester.tap(find.text('Clear local index'));
    await tester.pumpAndSettle();
    expect(find.text('Clear local index?'), findsOneWidget);
    await tester.tap(find.text('Clear index'));
    await tester.pumpAndSettle();

    expect(await db.getQueueCounts(), QueueCounts.empty);
    expect(await db.search('TOTALE'), isEmpty);
    expect(scheduler.cancelAllCalls, 1);
    expect(sampleFile.existsSync(), isTrue);
  });
}
