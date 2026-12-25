import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/duplicates/application/duplicate_scan_service.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/presentation/screenshot_detail_screen.dart';

class DuplicateFinderScreen extends ConsumerStatefulWidget {
  const DuplicateFinderScreen({required this.album, super.key});

  final ScreenshotAlbum album;

  @override
  ConsumerState<DuplicateFinderScreen> createState() =>
      _DuplicateFinderScreenState();
}

class _DuplicateFinderScreenState extends ConsumerState<DuplicateFinderScreen> {
  DuplicateScanProgress? _progress;
  DuplicateScanResult? _result;
  Object? _scanError;
  final Set<String> _selectedIds = {};
  bool _isScanning = false;
  bool _isDeleting = false;

  Future<void> _scan() async {
    setState(() {
      _isScanning = true;
      _progress = null;
      _result = null;
      _scanError = null;
      _selectedIds.clear();
    });

    try {
      final result = await ref
          .read(duplicateScanServiceProvider)
          .scanAlbum(
            albumId: widget.album.id,
            expectedCount: widget.album.assetCount,
            onProgress: (progress) {
              if (mounted) {
                setState(() => _progress = progress);
              }
            },
          );
      if (mounted) {
        setState(() {
          _result = result;
          _isScanning = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _scanError = error;
          _isScanning = false;
        });
      }
    }
  }

  void _toggleSelection(String assetId) {
    setState(() {
      if (!_selectedIds.add(assetId)) {
        _selectedIds.remove(assetId);
      }
    });
  }

  Future<void> _deleteSelected() async {
    if (_selectedIds.isEmpty || _isDeleting) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete selected screenshots?'),
        content: Text(
          'Permanently delete ${_selectedIds.length} selected '
          'screenshot${_selectedIds.length == 1 ? '' : 's'} from your device?',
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _isDeleting = true);
    try {
      final selectedIds = Set<String>.of(_selectedIds);
      final confirmedIds = await ref
          .read(galleryRepositoryProvider)
          .deleteAssets(selectedIds);
      final deletedIds = confirmedIds.intersection(selectedIds);
      if (deletedIds.isNotEmpty) {
        await ref.read(appDatabaseProvider).deleteScreenshotsByIds(deletedIds);
      }
      if (!mounted) {
        return;
      }

      setState(() {
        _selectedIds.removeAll(deletedIds);
        _result = _removeDeletedFromResult(_result, deletedIds);
        _isDeleting = false;
      });

      final remainingCount = selectedIds.length - deletedIds.length;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              deletedIds.isEmpty
                  ? 'No screenshots were deleted'
                  : 'Deleted ${deletedIds.length} screenshot'
                        '${deletedIds.length == 1 ? '' : 's'}'
                        '${remainingCount > 0 ? '; $remainingCount remain' : ''}',
            ),
          ),
        );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not delete selected screenshots'),
          ),
        );
    }
  }

  DuplicateScanResult? _removeDeletedFromResult(
    DuplicateScanResult? result,
    Set<String> deletedIds,
  ) {
    if (result == null || deletedIds.isEmpty) {
      return result;
    }

    final groups = <DuplicateGroup>[];
    for (final group in result.groups) {
      final remaining = group.screenshots
          .where((match) => !deletedIds.contains(match.asset.id))
          .toList();
      if (remaining.length > 1) {
        groups.add(DuplicateGroup(List.unmodifiable(remaining)));
      }
    }
    return DuplicateScanResult(
      groups: groups,
      scannedCount: result.scannedCount,
      skippedCount: result.skippedCount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Duplicate finder'),
            Text(
              widget.album.name,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: _isScanning
            ? _buildProgressView()
            : _scanError != null
            ? _buildErrorView()
            : result == null
            ? _buildStartView()
            : result.groups.isEmpty
            ? _buildNoDuplicatesView(result)
            : _buildGroupsView(result),
      ),
      bottomNavigationBar: _selectedIds.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _isDeleting ? null : _deleteSelected,
                icon: _isDeleting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline),
                label: Text(
                  _isDeleting
                      ? 'Deleting…'
                      : 'Delete selected (${_selectedIds.length})',
                ),
              ),
            ),
    );
  }

  Widget _buildStartView() {
    return _MessageView(
      icon: Icons.content_copy_outlined,
      title: 'Find similar screenshots',
      message:
          'SnapSeek compares small image previews on this device. '
          'Nothing is uploaded, and nothing is deleted without your confirmation.',
      action: FilledButton.icon(
        onPressed: _scan,
        icon: const Icon(Icons.find_in_page_outlined),
        label: const Text('Scan album'),
      ),
    );
  }

  Widget _buildProgressView() {
    final progress = _progress;
    final count = progress?.scannedCount ?? 0;
    final total = progress?.expectedCount ?? widget.album.assetCount;
    final fraction = total > 0 ? (count / total).clamp(0.0, 1.0) : null;
    return _MessageView(
      icon: Icons.manage_search,
      title: 'Scanning screenshots',
      message:
          '$count of $total checked'
          '${(progress?.skippedCount ?? 0) > 0 ? ' · ${progress!.skippedCount} unreadable' : ''}',
      content: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 16),
        child: LinearProgressIndicator(value: fraction),
      ),
    );
  }

  Widget _buildErrorView() {
    return _MessageView(
      icon: Icons.error_outline,
      title: 'Could not scan this album',
      message: 'Check photo access and try again.',
      action: FilledButton(onPressed: _scan, child: const Text('Try again')),
    );
  }

  Widget _buildNoDuplicatesView(DuplicateScanResult result) {
    return _MessageView(
      icon: Icons.check_circle_outline,
      title: 'No similar screenshots found',
      message:
          'Checked ${result.scannedCount} screenshot'
          '${result.scannedCount == 1 ? '' : 's'}'
          '${result.skippedCount > 0 ? ' · ${result.skippedCount} could not be read' : ''}.',
      action: OutlinedButton.icon(
        onPressed: _scan,
        icon: const Icon(Icons.refresh),
        label: const Text('Scan again'),
      ),
    );
  }

  Widget _buildGroupsView(DuplicateScanResult result) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          '${result.groups.length} possible duplicate '
          '${result.groups.length == 1 ? 'group' : 'groups'}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          'Select screenshots to remove. Similarity is only a suggestion; '
          'review each image before deleting.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (result.skippedCount > 0) ...[
          const SizedBox(height: 4),
          Text(
            '${result.skippedCount} screenshot'
            '${result.skippedCount == 1 ? '' : 's'} could not be checked.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 12),
        for (var index = 0; index < result.groups.length; index++)
          _DuplicateGroupCard(
            group: result.groups[index],
            groupNumber: index + 1,
            selectedIds: _selectedIds,
            onToggleSelection: _toggleSelection,
          ),
        Align(
          alignment: Alignment.center,
          child: TextButton.icon(
            onPressed: _scan,
            icon: const Icon(Icons.refresh),
            label: const Text('Scan again'),
          ),
        ),
      ],
    );
  }
}

class _DuplicateGroupCard extends StatelessWidget {
  const _DuplicateGroupCard({
    required this.group,
    required this.groupNumber,
    required this.selectedIds,
    required this.onToggleSelection,
  });

  final DuplicateGroup group;
  final int groupNumber;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggleSelection;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Group $groupNumber · ${group.screenshots.length} similar',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: group.screenshots.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.78,
              ),
              itemBuilder: (context, index) {
                final match = group.screenshots[index];
                final isSelected = selectedIds.contains(match.asset.id);
                return Column(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => onToggleSelection(match.asset.id),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _DuplicateThumbnail(assetId: match.asset.id),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Icon(
                                isSelected
                                    ? Icons.check_circle
                                    : Icons.circle_outlined,
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.white,
                                shadows: const [
                                  Shadow(color: Colors.black, blurRadius: 4),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      _formatDate(match.asset.takenAt),
                      style: Theme.of(context).textTheme.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ScreenshotDetailScreen(assetId: match.asset.id),
                          ),
                        );
                      },
                      child: const Text('Review'),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '$month/$day/${local.year}';
  }
}

class _DuplicateThumbnail extends ConsumerWidget {
  const _DuplicateThumbnail({required this.assetId});

  final String assetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thumbnail = ref.watch(screenshotThumbnailProvider(assetId));
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: thumbnail.when(
          loading: () =>
              const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          error: (_, _) =>
              const Center(child: Icon(Icons.broken_image_outlined)),
          data: (bytes) => bytes == null
              ? const Center(child: Icon(Icons.image_not_supported_outlined))
              : Image.memory(bytes, fit: BoxFit.cover),
        ),
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.content,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final Widget? content;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (content != null) ...[const SizedBox(height: 20), content!],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
