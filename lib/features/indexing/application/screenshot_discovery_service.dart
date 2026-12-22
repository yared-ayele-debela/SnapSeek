import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/domain/indexing_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

/// Walks every page of the chosen screenshot album and inserts every unknown
/// asset ID into Drift as `pending`.
///
/// Intentionally does NOT stop at the newest indexed timestamp so older
/// screenshots (or newly revealed screenshots under partial access) are never
/// skipped.
class ScreenshotDiscoveryService {
  ScreenshotDiscoveryService({
    required GalleryRepository galleryRepository,
    required AppDatabase database,
    this.pageSize = 100,
  }) : _galleryRepository = galleryRepository,
       _database = database;

  final GalleryRepository _galleryRepository;
  final AppDatabase _database;
  final int pageSize;

  Future<DiscoveryResult> discoverAlbum(
    String albumId, {
    bool Function()? isCancelled,
  }) async {
    var page = 0;
    var scannedCount = 0;
    var newlyQueuedCount = 0;
    var wasCancelled = false;
    final discoveredIds = <String>{};

    while (true) {
      if (isCancelled?.call() ?? false) {
        wasCancelled = true;
        break;
      }

      final assets = await _galleryRepository.getAssetsPage(
        albumId: albumId,
        page: page,
        pageSize: pageSize,
      );

      if (assets.isEmpty) {
        break;
      }

      scannedCount += assets.length;
      for (final asset in assets) {
        discoveredIds.add(asset.id);
      }

      newlyQueuedCount += await _database.insertPendingScreenshotsBatch([
        for (final asset in assets) (id: asset.id, takenAt: asset.takenAt),
      ]);

      if (assets.length < pageSize) {
        break;
      }

      page++;
    }

    return DiscoveryResult(
      scannedCount: scannedCount,
      newlyQueuedCount: newlyQueuedCount,
      discoveredAssetIds: discoveredIds,
      completed: !wasCancelled,
    );
  }
}
