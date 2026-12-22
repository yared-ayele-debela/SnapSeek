import 'package:flutter/foundation.dart';

/// Gallery permission state mapped cleanly from platform permissions.
enum GalleryAccessStatus {
  /// Full access to the photo library (`PermissionState.authorized`).
  granted,

  /// Partial access to user-selected photos only (`PermissionState.limited`).
  partial,

  /// Access denied, restricted, or not granted.
  denied,
}

extension GalleryAccessStatusExt on GalleryAccessStatus {
  bool get hasAccess =>
      this == GalleryAccessStatus.granted ||
      this == GalleryAccessStatus.partial;

  bool get isPartial => this == GalleryAccessStatus.partial;
}

/// Represents a device photo album / folder.
@immutable
class ScreenshotAlbum {
  const ScreenshotAlbum({
    required this.id,
    required this.name,
    required this.assetCount,
    this.isAll = false,
    this.isSystemScreenshotsAlbum = false,
    this.relativePath,
  });

  final String id;
  final String name;
  final int assetCount;
  final bool isAll;
  final bool isSystemScreenshotsAlbum;
  final String? relativePath;

  @override
  bool operator ==(Object other) {
    return other is ScreenshotAlbum &&
        other.id == id &&
        other.name == name &&
        other.assetCount == assetCount &&
        other.isAll == isAll &&
        other.isSystemScreenshotsAlbum == isSystemScreenshotsAlbum &&
        other.relativePath == relativePath;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    assetCount,
    isAll,
    isSystemScreenshotsAlbum,
    relativePath,
  );
}

/// Lightweight metadata for a screenshot asset in the device gallery.
@immutable
class GalleryAsset {
  const GalleryAsset({
    required this.id,
    required this.takenAt,
    required this.width,
    required this.height,
  });

  final String id;
  final DateTime takenAt;
  final int width;
  final int height;

  @override
  bool operator ==(Object other) {
    return other is GalleryAsset &&
        other.id == id &&
        other.takenAt == takenAt &&
        other.width == width &&
        other.height == height;
  }

  @override
  int get hashCode => Object.hash(id, takenAt, width, height);
}
