import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/application/screenshot_discovery_service.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

class _FakeDiscoveryGalleryRepository implements GalleryRepository {
  _FakeDiscoveryGalleryRepository(this.assets);

  List<GalleryAsset> assets;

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
  Future<List<ScreenshotAlbum>> getImageAlbums() async => const [];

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

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('ScreenshotDiscoveryService', () {
    test('discovers all pages and inserts unknown screenshots as pending', () async {
      final assets = List.generate(
        5,
        (i) => GalleryAsset(
          id: 'ss_$i',
          takenAt: DateTime.utc(2026, 12, 22, 10, 5 - i),
          width: 1080,
          height: 2400,
        ),
      );

      final repo = _FakeDiscoveryGalleryRepository(assets);
      final service = ScreenshotDiscoveryService(
        galleryRepository: repo,
        database: db,
        pageSize: 2, // Forces 3 pages: 2 + 2 + 1
      );

      final result = await service.discoverAlbum('screenshots');

      expect(result.scannedCount, 5);
      expect(result.newlyQueuedCount, 5);

      final counts = await db.getQueueCounts();
      expect(counts, const QueueCounts(pending: 5, done: 0, failed: 0));
    });

    test('discovers older screenshots added later and never overwrites done rows', () async {
      final initialAssets = [
        GalleryAsset(
          id: 'newer',
          takenAt: DateTime.utc(2026, 12, 22, 18, 0),
          width: 1080,
          height: 2400,
        ),
      ];
      final repo = _FakeDiscoveryGalleryRepository(initialAssets);
      final service = ScreenshotDiscoveryService(
        galleryRepository: repo,
        database: db,
        pageSize: 2,
      );

      await service.discoverAlbum('screenshots');
      await db.saveIndexedContent(
        id: 'newer',
        ocrText: 'Already indexed text',
        labels: 'document',
        autoCategory: 'notes',
        indexedAt: DateTime.utc(2026, 12, 22, 18, 1),
      );

      // Now an older screenshot becomes visible (e.g. synced or granted under
      // partial access) alongside a brand-new screenshot.
      repo.assets = [
        GalleryAsset(
          id: 'brand_new',
          takenAt: DateTime.utc(2026, 12, 22, 19, 0),
          width: 1080,
          height: 2400,
        ),
        GalleryAsset(
          id: 'newer',
          takenAt: DateTime.utc(2026, 12, 22, 18, 0),
          width: 1080,
          height: 2400,
        ),
        GalleryAsset(
          id: 'older_hidden',
          takenAt: DateTime.utc(2025, 1, 10, 9, 0),
          width: 1080,
          height: 2400,
        ),
      ];

      final secondRun = await service.discoverAlbum('screenshots');
      expect(secondRun.scannedCount, 3);
      expect(secondRun.newlyQueuedCount, 2);

      // Existing indexed screenshot was NOT reset to pending.
      final preserved = await db.getScreenshotById('newer');
      expect(preserved!.status, ScreenshotStatus.done);
      expect(preserved.ocrText, 'Already indexed text');

      // Both the brand-new and the older screenshot are now pending.
      final older = await db.getScreenshotById('older_hidden');
      expect(older!.status, ScreenshotStatus.pending);
      expect(
        await db.getQueueCounts(),
        const QueueCounts(pending: 2, done: 1, failed: 0),
      );
    });
  });
}
