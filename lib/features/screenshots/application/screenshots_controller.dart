import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/screenshots/data/photo_manager_gallery_repository.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';
import 'package:snapseek/features/screenshots/domain/screenshot_album_finder.dart';

/// Provides the platform gallery repository (overridden in tests).
final galleryRepositoryProvider = Provider<GalleryRepository>((ref) {
  return PhotoManagerGalleryRepository();
});

/// Loads and caches thumbnail bytes for a single asset while it is visible.
final screenshotThumbnailProvider =
    FutureProvider.autoDispose.family<Uint8List?, String>((ref, assetId) {
      final repository = ref.watch(galleryRepositoryProvider);
      return repository.loadThumbnail(assetId);
    });

@immutable
class ScreenshotsState {
  const ScreenshotsState({
    required this.accessStatus,
    this.albums = const [],
    this.selectedAlbum,
    this.assets = const [],
    this.hasMore = false,
    this.isLoadingMore = false,
    this.needsManualAlbumSelection = false,
    this.nextPage = 0,
    this.refreshToken = 0,
  });

  final GalleryAccessStatus accessStatus;
  final List<ScreenshotAlbum> albums;
  final ScreenshotAlbum? selectedAlbum;
  final List<GalleryAsset> assets;
  final bool hasMore;
  final bool isLoadingMore;
  final bool needsManualAlbumSelection;
  final int nextPage;
  final int refreshToken;

  ScreenshotsState copyWith({
    GalleryAccessStatus? accessStatus,
    List<ScreenshotAlbum>? albums,
    ScreenshotAlbum? selectedAlbum,
    bool clearSelectedAlbum = false,
    List<GalleryAsset>? assets,
    bool? hasMore,
    bool? isLoadingMore,
    bool? needsManualAlbumSelection,
    int? nextPage,
    int? refreshToken,
  }) {
    return ScreenshotsState(
      accessStatus: accessStatus ?? this.accessStatus,
      albums: albums ?? this.albums,
      selectedAlbum: clearSelectedAlbum
          ? null
          : (selectedAlbum ?? this.selectedAlbum),
      assets: assets ?? this.assets,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      needsManualAlbumSelection:
          needsManualAlbumSelection ?? this.needsManualAlbumSelection,
      nextPage: nextPage ?? this.nextPage,
      refreshToken: refreshToken ?? this.refreshToken,
    );
  }
}

final screenshotsControllerProvider =
    AsyncNotifierProvider<ScreenshotsController, ScreenshotsState>(
      ScreenshotsController.new,
    );

class ScreenshotsController extends AsyncNotifier<ScreenshotsState> {
  static const int pageSize = 60;

  String? _userSelectedAlbumId;
  int _refreshToken = 0;

  GalleryRepository get _repository => ref.read(galleryRepositoryProvider);
  AppDatabase get _database => ref.read(appDatabaseProvider);

  @override
  Future<ScreenshotsState> build() async {
    _userSelectedAlbumId = await _database.getSetting(
      AppSettingKeys.selectedAlbumId,
    );
    final accessStatus = await _repository.requestAccess();
    return _loadForAccessStatus(accessStatus);
  }

  /// Explicitly requests gallery access (e.g. from the denied screen button).
  Future<void> requestAccess() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final accessStatus = await _repository.requestAccess();
      return _loadForAccessStatus(accessStatus);
    });
  }

  /// Opens OS app settings so the user can change gallery permissions.
  Future<void> openAppSettings() {
    return _repository.openAppSettings();
  }

  /// Opens the platform limited-photo picker and reloads visible screenshots.
  Future<void> managePartialAccess() async {
    await _repository.presentLimitedPicker();
    if (!ref.mounted) {
      return;
    }
    await refresh();
  }

  /// Re-checks permission after returning from OS settings and reloads if needed.
  Future<void> syncPermissionOnResume() async {
    final current = state.value;
    if (current == null) {
      return;
    }

    final latestStatus = await _repository.getAccessStatus();
    if (!ref.mounted) {
      return;
    }

    if (latestStatus != current.accessStatus) {
      state = const AsyncLoading();
      state = await AsyncValue.guard(() => _loadForAccessStatus(latestStatus));
    }
  }

  /// Reloads albums and first page of assets for the current permission state.
  Future<void> refresh() async {
    final accessStatus = await _repository.getAccessStatus();
    if (!ref.mounted) {
      return;
    }

    final updated = await AsyncValue.guard(
      () => _loadForAccessStatus(accessStatus),
    );
    if (!ref.mounted) {
      return;
    }
    _refreshToken++;
    state = updated.whenData((s) => s.copyWith(refreshToken: _refreshToken));
  }

  /// Switches to a user-chosen album from the folder picker.
  Future<void> selectAlbum(ScreenshotAlbum album) async {
    final current = state.value;
    if (current == null) {
      return;
    }

    _userSelectedAlbumId = album.id;
    await _database.setSetting(AppSettingKeys.selectedAlbumId, album.id);
    if (!ref.mounted) {
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final firstPage = await _repository.getAssetsPage(
        albumId: album.id,
        page: 0,
        pageSize: pageSize,
      );
      return current.copyWith(
        selectedAlbum: album,
        assets: firstPage,
        hasMore: firstPage.length < album.assetCount &&
            firstPage.length == pageSize,
        isLoadingMore: false,
        needsManualAlbumSelection: false,
        nextPage: 1,
      );
    });
  }

  /// Loads the next page of screenshot thumbnails for infinite scrolling.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        current.isLoadingMore ||
        !current.hasMore ||
        current.selectedAlbum == null) {
      return;
    }

    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final album = current.selectedAlbum!;
      final nextItems = await _repository.getAssetsPage(
        albumId: album.id,
        page: current.nextPage,
        pageSize: pageSize,
      );

      if (!ref.mounted) {
        return;
      }

      final combined = [...current.assets, ...nextItems];
      final hasMore = nextItems.length == pageSize &&
          combined.length < album.assetCount;

      state = AsyncData(
        current.copyWith(
          assets: combined,
          hasMore: hasMore,
          isLoadingMore: false,
          nextPage: current.nextPage + 1,
        ),
      );
    } catch (_) {
      if (!ref.mounted) {
        return;
      }
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }

  Future<ScreenshotsState> _loadForAccessStatus(
    GalleryAccessStatus accessStatus,
  ) async {
    if (!accessStatus.hasAccess) {
      return ScreenshotsState(accessStatus: accessStatus);
    }

    final albums = await _repository.getImageAlbums();
    final selected = _resolveAlbum(albums, accessStatus);

    if (selected == null) {
      return ScreenshotsState(
        accessStatus: accessStatus,
        albums: albums,
        needsManualAlbumSelection: true,
      );
    }

    final firstPage = await _repository.getAssetsPage(
      albumId: selected.id,
      page: 0,
      pageSize: pageSize,
    );

    return ScreenshotsState(
      accessStatus: accessStatus,
      albums: albums,
      selectedAlbum: selected,
      assets: firstPage,
      hasMore: firstPage.length < selected.assetCount &&
          firstPage.length == pageSize,
      needsManualAlbumSelection: false,
      nextPage: 1,
    );
  }

  ScreenshotAlbum? _resolveAlbum(
    List<ScreenshotAlbum> albums,
    GalleryAccessStatus accessStatus,
  ) {
    if (_userSelectedAlbumId != null) {
      for (final album in albums) {
        if (album.id == _userSelectedAlbumId) {
          return album;
        }
      }
    }

    final detected = ScreenshotAlbumFinder.findBestMatch(albums);
    if (detected != null) {
      return detected;
    }

    // With partial access, fall back to the virtual "all selected photos"
    // album so the user immediately sees the screenshots they selected.
    if (accessStatus.isPartial) {
      for (final album in albums) {
        if (album.isAll) {
          return album;
        }
      }
      if (albums.isNotEmpty) {
        return albums.first;
      }
    }

    return null;
  }
}
