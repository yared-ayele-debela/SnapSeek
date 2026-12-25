import 'dart:io';
import 'dart:typed_data';

import 'package:snapseek/features/screenshots/domain/gallery_models.dart';

/// Abstraction over platform gallery access (`photo_manager` in production,
/// fake implementation in tests).
abstract class GalleryRepository {
  /// Requests gallery read access (prompts the user if needed).
  Future<GalleryAccessStatus> requestAccess();

  /// Reads the current gallery permission status without showing a prompt.
  Future<GalleryAccessStatus> getAccessStatus();

  /// Opens the platform limited-photos picker (Android 14+ / iOS 14+).
  Future<void> presentLimitedPicker();

  /// Opens the OS app settings screen so the user can grant access manually.
  Future<void> openAppSettings();

  /// Lists all image albums visible to the app.
  Future<List<ScreenshotAlbum>> getImageAlbums();

  /// Loads a page of image assets from [albumId], ordered newest first.
  Future<List<GalleryAsset>> getAssetsPage({
    required String albumId,
    required int page,
    required int pageSize,
  });

  /// Loads compressed thumbnail bytes for [assetId].
  Future<Uint8List?> loadThumbnail(
    String assetId, {
    int size = 300,
  });

  /// Resolves a readable local image [File] for [assetId] (used for on-device
  /// OCR and image labeling). Returns `null` if the asset no longer exists or
  /// cannot be accessed.
  Future<File?> resolveImageFile(String assetId);

  /// Permanently deletes the screenshot asset from device storage.
  /// Returns `true` if the OS confirmed deletion, or `false` if canceled/failed.
  Future<bool> deleteAsset(String assetId);

  /// Permanently deletes multiple assets, returning only OS-confirmed IDs.
  Future<Set<String>> deleteAssets(Iterable<String> assetIds) async {
    final deletedIds = <String>{};
    for (final id in assetIds) {
      if (await deleteAsset(id)) {
        deletedIds.add(id);
      }
    }
    return deletedIds;
  }

  /// Returns `true` if [assetId] still exists in the device photo library.
  /// Should only be relied on for deleted-file cleanup under full access.
  Future<bool> assetExists(String assetId);
}
