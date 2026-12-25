import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/core/widgets/app_state_view.dart';
import 'package:snapseek/features/categories/domain/screenshot_category.dart';
import 'package:snapseek/features/categories/presentation/category_ui.dart';
import 'package:snapseek/features/duplicates/presentation/duplicate_finder_screen.dart';
import 'package:snapseek/features/indexing/application/indexing_controller.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/presentation/screenshot_detail_screen.dart';
import 'package:snapseek/features/screenshots/presentation/widgets/album_picker_sheet.dart';
import 'package:snapseek/features/screenshots/presentation/widgets/permission_request_view.dart';
import 'package:snapseek/features/screenshots/presentation/widgets/screenshot_thumbnail_tile.dart';
import 'package:snapseek/features/search/presentation/search_screen.dart';
import 'package:snapseek/features/settings/presentation/settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

final _categoryCountsProvider = StreamProvider<Map<String, int>>((ref) {
  return ref.watch(appDatabaseProvider).watchCategoryCounts();
});

final _screenshotBadgesProvider =
    StreamProvider<
      Map<String, ({String category, bool isPinned, bool isArchived})>
    >((ref) {
      return ref.watch(appDatabaseProvider).watchScreenshotBadges();
    });

final _categoryScreenshotsProvider = StreamProvider.autoDispose
    .family<List<Screenshot>, String>((ref, categoryDbValue) {
      return ref
          .watch(appDatabaseProvider)
          .watchScreenshotsByCategory(categoryDbValue);
    });

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  ScreenshotCategory? _selectedCategory;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref
          .read(screenshotsControllerProvider.notifier)
          .syncPermissionOnResume();
    } else if (state == AppLifecycleState.paused) {
      ref
          .read(indexingControllerProvider.notifier)
          .scheduleBackgroundCatchUpIfPending();
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      ref.read(screenshotsControllerProvider.notifier).loadMore();
    }
  }

  Future<void> _showAlbumPicker(ScreenshotsState data) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => AlbumPickerSheet(
        albums: data.albums,
        selectedAlbumId: data.selectedAlbum?.id,
        onSelected: (album) {
          ref.read(screenshotsControllerProvider.notifier).selectAlbum(album);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(screenshotsControllerProvider);
    final indexingState = ref.watch(indexingControllerProvider);
    final queueCounts = ref.watch(queueCountsProvider).value;
    final currentData = asyncState.value;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('SnapSeek'),
            if (currentData?.selectedAlbum != null)
              Text(
                '${currentData!.selectedAlbum!.name} · ${currentData.selectedAlbum!.assetCount}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          if (currentData != null && currentData.accessStatus.hasAccess)
            IconButton(
              icon: const Icon(Icons.search),
              tooltip: 'Search screenshots',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SearchScreen(),
                  ),
                );
              },
            ),
          if (currentData?.selectedAlbum != null &&
              currentData!.accessStatus.hasAccess)
            IconButton(
              icon: const Icon(Icons.content_copy_outlined),
              tooltip: 'Find duplicate screenshots',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DuplicateFinderScreen(
                      album: currentData.selectedAlbum!,
                    ),
                  ),
                );
              },
            ),
          if (currentData != null &&
              currentData.accessStatus.hasAccess &&
              currentData.albums.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.folder_outlined),
              tooltip: 'Choose folder',
              onPressed: () => _showAlbumPicker(currentData),
            ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: asyncState.when(
          loading: () => const _LoadingGalleryView(),
          error: (error, _) => _ErrorStateView(
            onRetry: () =>
                ref.read(screenshotsControllerProvider.notifier).refresh(),
          ),
          data: (data) => _buildContent(
            context,
            data,
            indexingState: indexingState,
            queueCounts: queueCounts,
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ScreenshotsState data, {
    required IndexingUiState indexingState,
    required QueueCounts? queueCounts,
  }) {
    final notifier = ref.read(screenshotsControllerProvider.notifier);
    final indexingNotifier = ref.read(indexingControllerProvider.notifier);

    if (!data.accessStatus.hasAccess) {
      return PermissionRequestView(
        onRequestAccess: notifier.requestAccess,
        onOpenSettings: notifier.openAppSettings,
      );
    }

    final showIndexingBar =
        indexingState.isBusy ||
        indexingState.isPaused ||
        indexingState.errorMessage != null ||
        (queueCounts != null && queueCounts.total > 0);
    final categoryCounts =
        ref.watch(_categoryCountsProvider).value ?? const <String, int>{};
    final badges =
        ref.watch(_screenshotBadgesProvider).value ??
        const <String, ({String category, bool isPinned, bool isArchived})>{};
    final showCategoryBar =
        !data.needsManualAlbumSelection &&
        (data.assets.isNotEmpty || categoryCounts.isNotEmpty);

    return Column(
      children: [
        if (data.accessStatus.isPartial)
          _PartialAccessBanner(
            onManage: notifier.managePartialAccess,
          ),
        if (showIndexingBar)
          _IndexingStatusBar(
            indexingState: indexingState,
            counts: queueCounts ?? QueueCounts.empty,
            onPause: indexingNotifier.pause,
            onResumeOrRetry: indexingNotifier.resumeOrRetry,
          ),
        if (showCategoryBar)
          _HomeCategoryBar(
            selectedCategory: _selectedCategory,
            categoryCounts: categoryCounts,
            onSelectCategory: (category) {
              setState(() => _selectedCategory = category);
            },
          ),
        Expanded(
          child: _buildGalleryBody(context, data, notifier, badges),
        ),
      ],
    );
  }

  Widget _buildGalleryBody(
    BuildContext context,
    ScreenshotsState data,
    ScreenshotsController notifier,
    Map<String, ({String category, bool isPinned, bool isArchived})> badges,
  ) {
    if (data.needsManualAlbumSelection) {
      return _AlbumNotFoundView(
        hasAnyAlbums: data.albums.isNotEmpty,
        onChooseFolder: () => _showAlbumPicker(data),
        onRefresh: notifier.refresh,
      );
    }

    final selectedCategory = _selectedCategory;
    if (selectedCategory != null) {
      final filteredAsync = ref.watch(
        _categoryScreenshotsProvider(selectedCategory.dbValue),
      );
      return filteredAsync.when(
        loading: () => const _LoadingGalleryView(),
        error: (_, _) => _ErrorStateView(
          onRetry: () => ref.invalidate(
            _categoryScreenshotsProvider(selectedCategory.dbValue),
          ),
        ),
        data: (rows) {
          if (rows.isEmpty) {
            return AppStateView(
              icon: selectedCategory.icon,
              title: 'No ${selectedCategory.displayName.toLowerCase()} yet',
              message:
                  'Screenshots classified as ${selectedCategory.displayName} will appear here automatically.',
              primaryAction: OutlinedButton(
                onPressed: () => setState(() => _selectedCategory = null),
                child: const Text('Show all screenshots'),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await notifier.refresh();
              final albumId = ref
                  .read(screenshotsControllerProvider)
                  .value
                  ?.selectedAlbum
                  ?.id;
              if (albumId != null) {
                await ref
                    .read(indexingControllerProvider.notifier)
                    .runForAlbum(albumId);
              }
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(8),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final row = rows[index];
                        final asset = GalleryAsset(
                          id: row.id,
                          takenAt: row.takenAt,
                          width: 0,
                          height: 0,
                        );
                        return GestureDetector(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ScreenshotDetailScreen(assetId: row.id),
                              ),
                            );
                          },
                          child: ScreenshotThumbnailTile(
                            asset: asset,
                            category: ScreenshotCategory.fromDbValue(
                              row.category,
                            ),
                            isPinned: row.isPinned,
                          ),
                        );
                      },
                      childCount: rows.length,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 4,
                          mainAxisSpacing: 4,
                        ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    if (data.assets.isEmpty) {
      return _EmptyScreenshotsView(
        isPartialAccess: data.accessStatus.isPartial,
        onManagePartial: notifier.managePartialAccess,
        onChooseFolder: data.albums.length > 1
            ? () => _showAlbumPicker(data)
            : null,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await notifier.refresh();
        final albumId =
            ref.read(screenshotsControllerProvider).value?.selectedAlbum?.id;
        if (albumId != null) {
          await ref
              .read(indexingControllerProvider.notifier)
              .runForAlbum(albumId);
        }
      },
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(8),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final asset = data.assets[index];
                  final badge = badges[asset.id];
                  return GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ScreenshotDetailScreen(assetId: asset.id),
                        ),
                      );
                    },
                    child: ScreenshotThumbnailTile(
                      asset: asset,
                      category: badge != null
                          ? ScreenshotCategory.fromDbValue(badge.category)
                          : null,
                      isPinned: badge?.isPinned ?? false,
                    ),
                  );
                },
                childCount: data.assets.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
              ),
            ),
          ),
          if (data.isLoadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _IndexingStatusBar extends StatelessWidget {
  const _IndexingStatusBar({
    required this.indexingState,
    required this.counts,
    required this.onPause,
    required this.onResumeOrRetry,
  });

  final IndexingUiState indexingState;
  final QueueCounts counts;
  final VoidCallback onPause;
  final VoidCallback onResumeOrRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final double? progressValue;
    if (indexingState.phase == IndexingPhase.discovering) {
      progressValue = null;
    } else if (indexingState.phase == IndexingPhase.indexing &&
        counts.total > 0) {
      progressValue = (counts.done + counts.failed) / counts.total;
    } else {
      progressValue = null;
    }

    final String statusText;
    final IconData icon;
    if (indexingState.errorMessage != null) {
      statusText = indexingState.errorMessage!;
      icon = Icons.warning_amber_rounded;
    } else if (indexingState.phase == IndexingPhase.discovering) {
      statusText = 'Scanning screenshots...';
      icon = Icons.sync;
    } else if (indexingState.phase == IndexingPhase.indexing) {
      statusText =
          'Indexing screenshots (${counts.done}/${counts.total})...';
      icon = Icons.document_scanner_outlined;
    } else if (indexingState.isPaused) {
      statusText =
          'Indexing paused · ${counts.pending} left · ${counts.done} indexed';
      icon = Icons.pause_circle_outline;
    } else if (counts.failed > 0) {
      statusText = '${counts.done} indexed · ${counts.failed} failed';
      icon = Icons.warning_amber_rounded;
    } else if (counts.pending > 0) {
      statusText = '${counts.pending} queued · ${counts.done} indexed';
      icon = Icons.schedule;
    } else {
      statusText = 'All ${counts.done} screenshots indexed';
      icon = Icons.check_circle_outline;
    }

    final showPause = indexingState.phase == IndexingPhase.indexing;
    final showResumeOrRetry =
        !indexingState.isBusy &&
        (indexingState.isPaused ||
            indexingState.errorMessage != null ||
            counts.pending > 0 ||
            counts.failed > 0);
    final actionLabel = indexingState.isPaused || counts.pending > 0
        ? 'Resume'
        : 'Retry';

    return Material(
      color: colorScheme.surfaceContainerLow,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: counts.failed > 0 && !indexingState.isBusy
                      ? colorScheme.error
                      : colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusText,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (showPause)
                  TextButton(
                    onPressed: onPause,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Pause'),
                  )
                else if (showResumeOrRetry)
                  TextButton(
                    onPressed: onResumeOrRetry,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(actionLabel),
                  ),
              ],
            ),
          ),
          if (indexingState.isBusy)
            LinearProgressIndicator(
              value: progressValue,
              minHeight: 2,
            ),
        ],
      ),
    );
  }
}

class _HomeCategoryBar extends StatelessWidget {
  const _HomeCategoryBar({
    required this.selectedCategory,
    required this.categoryCounts,
    required this.onSelectCategory,
  });

  final ScreenshotCategory? selectedCategory;
  final Map<String, int> categoryCounts;
  final ValueChanged<ScreenshotCategory?> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: const Text('All'),
              selected: selectedCategory == null,
              onSelected: (_) => onSelectCategory(null),
            ),
          ),
          for (final category in ScreenshotCategory.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                avatar: Icon(category.icon, size: 16),
                label: Text(
                  (categoryCounts[category.dbValue] ?? 0) > 0
                      ? '${category.displayName} (${categoryCounts[category.dbValue]})'
                      : category.displayName,
                ),
                selected: selectedCategory == category,
                onSelected: (selected) {
                  onSelectCategory(selected ? category : null);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _PartialAccessBanner extends StatelessWidget {
  const _PartialAccessBanner({required this.onManage});

  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(
              Icons.info_outline,
              size: 18,
              color: colorScheme.onSecondaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Showing selected photos only',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
            ),
            TextButton(
              onPressed: onManage,
              child: const Text('Manage'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingGalleryView extends StatelessWidget {
  const _LoadingGalleryView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Loading screenshots...',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AlbumNotFoundView extends StatelessWidget {
  const _AlbumNotFoundView({
    required this.hasAnyAlbums,
    required this.onChooseFolder,
    required this.onRefresh,
  });

  final bool hasAnyAlbums;
  final VoidCallback onChooseFolder;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return AppStateView(
      icon: Icons.folder_off_outlined,
      title: 'Screenshots folder not found',
      message: hasAnyAlbums
          ? 'Phone makers name screenshot folders differently. Pick the folder where your screenshots are saved.'
          : 'No photo folders were found on this device yet.',
      primaryAction: hasAnyAlbums
          ? FilledButton.icon(
              onPressed: onChooseFolder,
              icon: const Icon(Icons.folder_open_outlined),
              label: const Text('Choose Folder'),
            )
          : FilledButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
    );
  }
}

class _EmptyScreenshotsView extends StatelessWidget {
  const _EmptyScreenshotsView({
    required this.isPartialAccess,
    required this.onManagePartial,
    required this.onChooseFolder,
  });

  final bool isPartialAccess;
  final VoidCallback onManagePartial;
  final VoidCallback? onChooseFolder;

  @override
  Widget build(BuildContext context) {
    return AppStateView(
      icon: Icons.photo_library_outlined,
      title: 'No screenshots yet',
      message: isPartialAccess
          ? 'None of your selected items are images. Tap below to select screenshots to share with SnapSeek.'
          : 'Take a screenshot or choose a different folder to see your screenshots here.',
      primaryAction: isPartialAccess
          ? FilledButton.icon(
              onPressed: onManagePartial,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Select Screenshots'),
            )
          : onChooseFolder != null
          ? OutlinedButton.icon(
              onPressed: onChooseFolder,
              icon: const Icon(Icons.folder_open_outlined),
              label: const Text('Choose Folder'),
            )
          : null,
    );
  }
}

class _ErrorStateView extends StatelessWidget {
  const _ErrorStateView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppStateView(
      icon: Icons.error_outline,
      title: 'Could not load screenshots',
      message: 'Something went wrong while reading your photo library.',
      isError: true,
      primaryAction: FilledButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Try Again'),
      ),
    );
  }
}
