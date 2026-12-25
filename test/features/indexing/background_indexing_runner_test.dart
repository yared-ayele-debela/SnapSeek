import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/application/background_indexing_runner.dart';
import 'package:snapseek/features/indexing/domain/indexing_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

class _FakeBgGalleryRepository implements GalleryRepository {
  _FakeBgGalleryRepository({
    required this.albums,
    required this.assetsByAlbum,
  });

  final List<ScreenshotAlbum> albums;
  final Map<String, List<GalleryAsset>> assetsByAlbum;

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
  Future<Uint8List?> loadThumbnail(String assetId, {int size = 300}) async =>
      null;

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

class _FakeProcessor implements ScreenshotProcessor {
  final List<String> processedIds = [];

  @override
  Future<ProcessedScreenshot> process(Screenshot screenshot) async {
    processedIds.add(screenshot.id);
    return ProcessedScreenshot(
      ocrText: 'Background OCR ${screenshot.id}',
      labels: '',
      autoCategory: 'notes',
    );
  }
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('BackgroundIndexingRunner', () {
    test('discovers and processes bounded maxItemsPerRun using persisted album', () async {
      await db.setSetting(AppSettingKeys.selectedAlbumId, 'custom_album');

      final gallery = _FakeBgGalleryRepository(
        albums: const [
          ScreenshotAlbum(id: 'cam', name: 'Camera', assetCount: 10),
          ScreenshotAlbum(id: 'custom_album', name: 'Captures', assetCount: 4),
        ],
        assetsByAlbum: {
          'custom_album': List.generate(
            4,
            (i) => GalleryAsset(
              id: 'cap_$i',
              takenAt: DateTime.utc(2026, 12, 22, 10, i),
              width: 1080,
              height: 2400,
            ),
          ),
        },
      );
      final processor = _FakeProcessor();

      final runner = BackgroundIndexingRunner(
        database: db,
        galleryRepository: gallery,
        processor: processor,
        maxItemsPerRun: 2,
        clock: () => DateTime.utc(2026, 12, 22, 15, 0),
      );

      final run1 = await runner.run();
      expect(run1.ran, isTrue);
      expect(run1.newlyQueuedCount, 4);
      expect(run1.processedCount, 2);
      expect(processor.processedIds, ['cap_3', 'cap_2']);
      expect(
        await db.getQueueCounts(),
        const QueueCounts(pending: 2, done: 2, failed: 0),
      );

      // Second wake-up drains the remaining 2 items cleanly.
      final run2 = await runner.run();
      expect(run2.ran, isTrue);
      expect(run2.newlyQueuedCount, 0);
      expect(run2.processedCount, 2);
      expect(processor.processedIds, ['cap_3', 'cap_2', 'cap_1', 'cap_0']);
      expect(
        await db.getQueueCounts(),
        const QueueCounts(pending: 0, done: 4, failed: 0),
      );
    });

    test('falls back to auto-detected Screenshots album when none is persisted', () async {
      final gallery = _FakeBgGalleryRepository(
        albums: const [
          ScreenshotAlbum(id: 'ss', name: 'Screenshots', assetCount: 2),
        ],
        assetsByAlbum: {
          'ss': [
            GalleryAsset(
              id: 's1',
              takenAt: DateTime.utc(2026, 12, 22, 12, 0),
              width: 1080,
              height: 2400,
            ),
            GalleryAsset(
              id: 's2',
              takenAt: DateTime.utc(2026, 12, 22, 12, 5),
              width: 1080,
              height: 2400,
            ),
          ],
        },
      );
      final processor = _FakeProcessor();

      final runner = BackgroundIndexingRunner(
        database: db,
        galleryRepository: gallery,
        processor: processor,
      );

      final result = await runner.run();
      expect(result.ran, isTrue);
      expect(result.processedCount, 2);
      expect(processor.processedIds, ['s2', 's1']);
    });

    test('returns ran=false safely when no screenshot album can be resolved', () async {
      final gallery = _FakeBgGalleryRepository(
        albums: const [
          ScreenshotAlbum(id: 'cam', name: 'Camera', assetCount: 5),
        ],
        assetsByAlbum: const {},
      );
      final processor = _FakeProcessor();

      final runner = BackgroundIndexingRunner(
        database: db,
        galleryRepository: gallery,
        processor: processor,
      );

      final result = await runner.run();
      expect(result.ran, isFalse);
      expect(processor.processedIds, isEmpty);
    });
  });
}
