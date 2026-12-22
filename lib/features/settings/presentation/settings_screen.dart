import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/core/theme/theme_mode_controller.dart';
import 'package:snapseek/features/indexing/application/indexing_controller.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/presentation/widgets/album_picker_sheet.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _actionInProgress = false;

  Future<void> _confirmReindex() async {
    if (_actionInProgress) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Re-index all screenshots?'),
        content: const Text(
          'SnapSeek will re-run OCR, image labeling, and auto-categories on all screenshots. Your personal notes, pins, archived items, and manual categories will be kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Re-index'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _actionInProgress = true);
    try {
      await ref.read(indexingControllerProvider.notifier).reindexAll();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Re-indexing finished')),
        );
    } finally {
      if (mounted) {
        setState(() => _actionInProgress = false);
      }
    }
  }

  Future<void> _retryFailed() async {
    if (_actionInProgress) {
      return;
    }

    setState(() => _actionInProgress = true);
    try {
      await ref.read(indexingControllerProvider.notifier).retryAllFailed();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Retried failed screenshots')),
        );
    } finally {
      if (mounted) {
        setState(() => _actionInProgress = false);
      }
    }
  }

  Future<void> _confirmClearIndex() async {
    if (_actionInProgress) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear local index?'),
        content: const Text(
          'This removes SnapSeek\'s extracted text, labels, notes, pins, and categories from this app. Your actual screenshot files on your phone will NOT be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear index'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _actionInProgress = true);
    try {
      await ref.read(indexingControllerProvider.notifier).clearIndex();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Local index cleared')),
        );
    } finally {
      if (mounted) {
        setState(() => _actionInProgress = false);
      }
    }
  }

  Future<void> _openFolderPicker(ScreenshotsState screenshotsState) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => AlbumPickerSheet(
        albums: screenshotsState.albums,
        selectedAlbumId: screenshotsState.selectedAlbum?.id,
        onSelected: (album) {
          ref.read(screenshotsControllerProvider.notifier).selectAlbum(album);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final counts = ref.watch(queueCountsProvider).value ?? QueueCounts.empty;
    final indexingState = ref.watch(indexingControllerProvider);
    final screenshotsState = ref.watch(screenshotsControllerProvider).value;
    final themeMode = ref.watch(themeModeProvider);

    final accessLabel = switch (screenshotsState?.accessStatus) {
      GalleryAccessStatus.granted => 'Full access',
      GalleryAccessStatus.partial => 'Limited (selected photos only)',
      GalleryAccessStatus.denied || null => 'Not granted',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _IndexSummaryCard(
              counts: counts,
              isBusy: indexingState.isBusy || _actionInProgress,
              accessLabel: accessLabel,
            ),
            const SizedBox(height: 16),
            Text(
              'Gallery & Appearance',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.folder_outlined),
                    title: const Text('Screenshot folder'),
                    subtitle: Text(
                      screenshotsState?.selectedAlbum != null
                          ? '${screenshotsState!.selectedAlbum!.name} (${screenshotsState.selectedAlbum!.assetCount} photos)'
                          : 'Not selected',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    enabled:
                        screenshotsState != null &&
                        screenshotsState.albums.isNotEmpty,
                    onTap: screenshotsState == null
                        ? null
                        : () => _openFolderPicker(screenshotsState),
                  ),
                  const Divider(height: 1),
                  if (screenshotsState?.accessStatus ==
                      GalleryAccessStatus.partial) ...[
                    ListTile(
                      leading: const Icon(Icons.photo_library_outlined),
                      title: const Text('Manage selected photos'),
                      subtitle: const Text(
                        'Share more screenshots with SnapSeek',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => ref
                          .read(screenshotsControllerProvider.notifier)
                          .managePartialAccess(),
                    ),
                    const Divider(height: 1),
                  ],
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Theme', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text('System'),
                                icon: Icon(Icons.brightness_auto_outlined),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text('Light'),
                                icon: Icon(Icons.light_mode_outlined),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text('Dark'),
                                icon: Icon(Icons.dark_mode_outlined),
                              ),
                            ],
                            selected: {themeMode},
                            onSelectionChanged: (selection) {
                              ref
                                  .read(themeModeProvider.notifier)
                                  .setThemeMode(selection.first);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Index Management',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.refresh),
                    title: const Text('Re-index all screenshots'),
                    subtitle: const Text(
                      'Re-runs OCR & auto-categories; keeps notes, pins, and manual categories',
                    ),
                    enabled: !_actionInProgress &&
                        screenshotsState?.selectedAlbum != null,
                    onTap: _confirmReindex,
                  ),
                  if (counts.failed > 0) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.replay,
                        color: colorScheme.error,
                      ),
                      title: Text('Retry failed (${counts.failed})'),
                      subtitle: const Text(
                        'Resets retry count and processes failed screenshots again',
                      ),
                      enabled: !_actionInProgress,
                      onTap: _retryFailed,
                    ),
                  ],
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.delete_sweep_outlined,
                      color: colorScheme.error,
                    ),
                    title: Text(
                      'Clear local index',
                      style: TextStyle(color: colorScheme.error),
                    ),
                    subtitle: const Text(
                      'Deletes SnapSeek search data only (keeps gallery photos)',
                    ),
                    enabled: !_actionInProgress && counts.total > 0,
                    onTap: _confirmClearIndex,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Card(
              margin: EdgeInsets.zero,
              color: colorScheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Private & 100% on-device',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'OCR, image labeling, and full-text search run locally on your phone. No accounts, no cloud AI, no analytics, and Android backup is disabled.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IndexSummaryCard extends StatelessWidget {
  const _IndexSummaryCard({
    required this.counts,
    required this.isBusy,
    required this.accessLabel,
  });

  final QueueCounts counts;
  final bool isBusy;
  final String accessLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Index status', style: theme.textTheme.titleMedium),
                const Spacer(),
                if (isBusy)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Gallery access: $accessLabel',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _StatColumn(label: 'Indexed', value: counts.done),
                _StatColumn(label: 'Queued', value: counts.pending),
                _StatColumn(
                  label: 'Failed',
                  value: counts.failed,
                  highlightError: counts.failed > 0,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.label,
    required this.value,
    this.highlightError = false,
  });

  final String label;
  final int value;
  final bool highlightError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: highlightError ? colorScheme.error : colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
