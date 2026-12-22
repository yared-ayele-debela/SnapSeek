import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/domain/indexing_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

/// Removes database rows for screenshots that were deleted from the device.
///
/// Safety guarantees:
/// - **Full access only:** Immediately skips cleanup when permission is
///   `partial` or `denied`, because a hidden photo under partial access is NOT
///   a deleted photo.
/// - **Complete scan only:** Skips cleanup if discovery was cancelled mid-scan.
/// - **Per-asset existence verification:** For any stored ID not seen in the
///   active album, verifies with [GalleryRepository.assetExists] before
///   deleting, so switching folders never wipes rows from another album.
class DeletedScreenshotsCleanupService {
  DeletedScreenshotsCleanupService({
    required AppDatabase database,
    required GalleryRepository galleryRepository,
  }) : _database = database,
       _galleryRepository = galleryRepository;

  final AppDatabase _database;
  final GalleryRepository _galleryRepository;

  Future<CleanupResult> cleanupDeletedScreenshots({
    required GalleryAccessStatus accessStatus,
    required Set<String> activeAlbumAssetIds,
    required bool discoveryCompleted,
    bool Function()? isCancelled,
  }) async {
    if (accessStatus != GalleryAccessStatus.granted || !discoveryCompleted) {
      return const CleanupResult(removedCount: 0, skipped: true);
    }

    final storedIds = await _database.getAllScreenshotIds();
    final missingFromActiveAlbum = storedIds.difference(activeAlbumAssetIds);
    if (missingFromActiveAlbum.isEmpty) {
      return const CleanupResult(removedCount: 0);
    }

    final confirmedDeletedIds = <String>[];
    for (final id in missingFromActiveAlbum) {
      if (isCancelled?.call() ?? false) {
        break;
      }
      final exists = await _galleryRepository.assetExists(id);
      if (!exists) {
        confirmedDeletedIds.add(id);
      }
    }

    if (confirmedDeletedIds.isEmpty) {
      return const CleanupResult(removedCount: 0);
    }

    final removed = await _database.deleteScreenshotsByIds(confirmedDeletedIds);
    return CleanupResult(removedCount: removed);
  }
}
