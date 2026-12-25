import 'dart:io';
import 'dart:typed_data';

import 'package:photo_manager/photo_manager.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

/// Production [GalleryRepository] backed by `photo_manager`.
class PhotoManagerGalleryRepository implements GalleryRepository {
  static const PermissionRequestOption _permissionOption =
      PermissionRequestOption(
        iosAccessLevel: IosAccessLevel.readWrite,
        androidPermission: AndroidPermission(
          type: RequestType.image,
          mediaLocation: false,
        ),
      );

  static final FilterOptionGroup _newestFirstFilter = FilterOptionGroup(
    orders: [
      const OrderOption(
        type: OrderOptionType.createDate,
        asc: false,
      ),
    ],
  );

  static const int _maxCachedAssets = 500;

  final Map<String, AssetPathEntity> _pathCache = {};
  final Map<String, AssetEntity> _assetCache = {};

  void _cacheAsset(AssetEntity entity) {
    _assetCache.remove(entity.id);
    _assetCache[entity.id] = entity;
    if (_assetCache.length > _maxCachedAssets) {
      _assetCache.remove(_assetCache.keys.first);
    }
  }

  @override
  Future<GalleryAccessStatus> requestAccess() async {
    final state = await PhotoManager.requestPermissionExtend(
      requestOption: _permissionOption,
    );
    return _mapPermissionState(state);
  }

  @override
  Future<GalleryAccessStatus> getAccessStatus() async {
    final state = await PhotoManager.getPermissionState(
      requestOption: _permissionOption,
    );
    return _mapPermissionState(state);
  }

  @override
  Future<void> presentLimitedPicker() {
    return PhotoManager.presentLimited(type: RequestType.image);
  }

  @override
  Future<void> openAppSettings() {
    return PhotoManager.openSetting();
  }

  @override
  Future<List<ScreenshotAlbum>> getImageAlbums() async {
    final paths = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      hasAll: true,
      filterOption: _newestFirstFilter,
    );

    _pathCache.clear();
    final albums = <ScreenshotAlbum>[];

    for (final path in paths) {
      _pathCache[path.id] = path;
      final count = await path.assetCountAsync;
      String? relativePath;
      try {
        relativePath = await path.relativePathAsync;
      } catch (_) {
        // Not available on all platforms or virtual albums.
        relativePath = null;
      }

      final isSystemScreenshots =
          path.albumTypeEx?.darwin?.subtype ==
          PMDarwinAssetCollectionSubtype.smartAlbumScreenshots;

      albums.add(
        ScreenshotAlbum(
          id: path.id,
          name: path.name,
          assetCount: count,
          isAll: path.isAll,
          isSystemScreenshotsAlbum: isSystemScreenshots,
          relativePath: relativePath,
        ),
      );
    }

    return albums;
  }

  @override
  Future<List<GalleryAsset>> getAssetsPage({
    required String albumId,
    required int page,
    required int pageSize,
  }) async {
    var path = _pathCache[albumId];
    if (path == null) {
      await getImageAlbums();
      path = _pathCache[albumId];
    }
    if (path == null) {
      return const [];
    }

    final entities = await path.getAssetListPaged(
      page: page,
      size: pageSize,
    );

    return entities.map((entity) {
      _cacheAsset(entity);
      return GalleryAsset(
        id: entity.id,
        takenAt: entity.createDateTime,
        width: entity.width,
        height: entity.height,
      );
    }).toList();
  }

  @override
  Future<Uint8List?> loadThumbnail(
    String assetId, {
    int size = 300,
  }) async {
    final entity = _assetCache[assetId] ?? await AssetEntity.fromId(assetId);
    if (entity == null) {
      return null;
    }
    _cacheAsset(entity);

    return entity.thumbnailDataWithSize(
      ThumbnailSize.square(size),
      quality: 80,
    );
  }

  @override
  Future<File?> resolveImageFile(String assetId) async {
    final entity = _assetCache[assetId] ?? await AssetEntity.fromId(assetId);
    if (entity == null) {
      return null;
    }
    _cacheAsset(entity);
    return entity.file;
  }

  @override
  Future<bool> deleteAsset(String assetId) async {
    final deletedIds = await deleteAssets([assetId]);
    return deletedIds.contains(assetId);
  }

  @override
  Future<Set<String>> deleteAssets(Iterable<String> assetIds) async {
    final ids = assetIds.toList();
    if (ids.isEmpty) {
      return const {};
    }

    final deletedIds = await PhotoManager.editor.deleteWithIds(ids);
    for (final id in deletedIds) {
      _assetCache.remove(id);
    }
    return deletedIds.toSet();
  }

  @override
  Future<bool> assetExists(String assetId) async {
    final entity = await AssetEntity.fromId(assetId);
    if (entity == null) {
      _assetCache.remove(assetId);
      return false;
    }
    final exists = await entity.exists;
    if (!exists) {
      _assetCache.remove(assetId);
    }
    return exists;
  }

  GalleryAccessStatus _mapPermissionState(PermissionState state) {
    if (state.isAuth) {
      return GalleryAccessStatus.granted;
    }
    if (state.isLimited) {
      return GalleryAccessStatus.partial;
    }
    return GalleryAccessStatus.denied;
  }
}
