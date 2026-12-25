import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/application/deleted_screenshots_cleanup_service.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

class _CleanupGalleryRepository implements GalleryRepository {
  _CleanupGalleryRepository({required this.existingIds});

  final Set<String> existingIds;
  final List<String> checkedIds = [];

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
  }) async => const [];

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
  Future<bool> assetExists(String assetId) async {
    checkedIds.add(assetId);
    return existingIds.contains(assetId);
  }
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());

    final now = DateTime.utc(2026, 12, 22, 12, 0);
    await db.insertPendingScreenshotsBatch([
      (id: 'alive_in_album', takenAt: now),
      (id: 'alive_other_album', takenAt: now),
      (id: 'deleted_1', takenAt: now),
      (id: 'deleted_2', takenAt: now),
    ]);
    await db.saveIndexedContent(
      id: 'deleted_1',
      ocrText: 'Deleted receipt text',
      labels: '',
      autoCategory: 'receipts',
      indexedAt: now,
    );
    await db.saveIndexedContent(
      id: 'alive_other_album',
      ocrText: 'Moved to another folder',
      labels: '',
      autoCategory: 'notes',
      indexedAt: now,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('DeletedScreenshotsCleanupService', () {
    test('removes truly deleted rows and cleans FTS5 when access is granted', () async {
      final repo = _CleanupGalleryRepository(
        existingIds: {'alive_in_album', 'alive_other_album'},
      );
      final service = DeletedScreenshotsCleanupService(
        database: db,
        galleryRepository: repo,
      );

      final result = await service.cleanupDeletedScreenshots(
        accessStatus: GalleryAccessStatus.granted,
        activeAlbumAssetIds: {'alive_in_album'},
        discoveryCompleted: true,
      );

      expect(result.skipped, isFalse);
      expect(result.removedCount, 2);

      // Fast path: IDs already seen in active album are never queried.
      expect(repo.checkedIds, isNot(contains('alive_in_album')));

      // Truly deleted rows removed from both screenshots and screenshots_fts.
      expect(await db.getScreenshotById('deleted_1'), isNull);
      expect(await db.getScreenshotById('deleted_2'), isNull);
      expect(await db.search('Deleted'), isEmpty);
      await db.customStatement(
        "INSERT INTO screenshots_fts(screenshots_fts) VALUES('integrity-check');",
      );

      // Existing rows (including in another album) are preserved.
      expect(await db.getScreenshotById('alive_in_album'), isNotNull);
      expect(await db.getScreenshotById('alive_other_album'), isNotNull);
    });

    test('NEVER deletes rows when access is partial (hidden != deleted)', () async {
      final repo = _CleanupGalleryRepository(existingIds: {'alive_in_album'});
      final service = DeletedScreenshotsCleanupService(
        database: db,
        galleryRepository: repo,
      );

      final result = await service.cleanupDeletedScreenshots(
        accessStatus: GalleryAccessStatus.partial,
        activeAlbumAssetIds: {'alive_in_album'},
        discoveryCompleted: true,
      );

      expect(result.skipped, isTrue);
      expect(result.removedCount, 0);
      expect(repo.checkedIds, isEmpty);
      expect((await db.getAllScreenshotIds()).length, 4);
    });

    test('skips cleanup when access is denied or discovery was incomplete', () async {
      final repo = _CleanupGalleryRepository(existingIds: const {});
      final service = DeletedScreenshotsCleanupService(
        database: db,
        galleryRepository: repo,
      );

      final deniedResult = await service.cleanupDeletedScreenshots(
        accessStatus: GalleryAccessStatus.denied,
        activeAlbumAssetIds: const {},
        discoveryCompleted: true,
      );
      expect(deniedResult.skipped, isTrue);
      expect(deniedResult.removedCount, 0);

      final incompleteResult = await service.cleanupDeletedScreenshots(
        accessStatus: GalleryAccessStatus.granted,
        activeAlbumAssetIds: {'alive_in_album'},
        discoveryCompleted: false,
      );
      expect(incompleteResult.skipped, isTrue);
      expect(incompleteResult.removedCount, 0);
      expect((await db.getAllScreenshotIds()).length, 4);
    });
  });
}
