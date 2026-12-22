import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/categories/domain/screenshot_category.dart';
import 'package:snapseek/features/categories/presentation/category_ui.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';

/// Watches live metadata for a single screenshot from Drift.
final screenshotDetailProvider = StreamProvider.autoDispose
    .family<Screenshot?, String>((ref, assetId) {
      final db = ref.watch(appDatabaseProvider);
      return db.watchScreenshotById(assetId);
    });

/// Loads a higher-resolution preview image bounded in size to avoid OOM on
/// very tall scrolling screenshots.
final screenshotPreviewProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>((ref, assetId) {
      final repo = ref.watch(galleryRepositoryProvider);
      return repo.loadThumbnail(assetId, size: 1200);
    });

class ScreenshotDetailScreen extends ConsumerStatefulWidget {
  const ScreenshotDetailScreen({
    required this.assetId,
    super.key,
  });

  final String assetId;

  @override
  ConsumerState<ScreenshotDetailScreen> createState() =>
      _ScreenshotDetailScreenState();
}

class _ScreenshotDetailScreenState
    extends ConsumerState<ScreenshotDetailScreen> {
  bool _isDeleting = false;

  Future<void> _copyText(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Text copied to clipboard')),
      );
  }

  Future<void> _togglePin(Screenshot screenshot) async {
    final nextPinned = !screenshot.isPinned;
    await ref
        .read(appDatabaseProvider)
        .setPinned(screenshot.id, isPinned: nextPinned);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            nextPinned ? 'Screenshot pinned' : 'Screenshot unpinned',
          ),
        ),
      );
  }

  Future<void> _toggleArchive(Screenshot screenshot) async {
    final nextArchived = !screenshot.isArchived;
    await ref
        .read(appDatabaseProvider)
        .setArchived(screenshot.id, isArchived: nextArchived);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            nextArchived ? 'Screenshot archived' : 'Screenshot unarchived',
          ),
        ),
      );
  }

  Future<void> _editNote(Screenshot screenshot) async {
    final savedNote = await showDialog<String>(
      context: context,
      builder: (_) => _NoteEditorDialog(initialNote: screenshot.userNote),
    );

    if (savedNote == null || !mounted) {
      return;
    }

    await ref
        .read(appDatabaseProvider)
        .updateUserNote(screenshot.id, savedNote);
  }

  Future<void> _pickCategory(Screenshot screenshot) async {
    final current = ScreenshotCategory.fromDbValue(screenshot.category);
    final chosen = await showModalBottomSheet<ScreenshotCategory>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Text(
                  'Choose category',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final category in ScreenshotCategory.values)
                      ListTile(
                        leading: Icon(category.icon),
                        title: Text(category.displayName),
                        trailing: category == current
                            ? Icon(
                                Icons.check,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(category),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );

    if (chosen == null || !mounted) {
      return;
    }

    await ref
        .read(appDatabaseProvider)
        .setManualCategory(screenshot.id, chosen.dbValue);
  }

  Future<void> _confirmAndDelete(Screenshot? screenshot) async {
    if (_isDeleting) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete screenshot?'),
          content: const Text(
            'This will permanently delete the screenshot from your device and remove it from SnapSeek.',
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
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _isDeleting = true);

    try {
      final deleted = await ref
          .read(galleryRepositoryProvider)
          .deleteAsset(widget.assetId);

      if (!mounted) {
        return;
      }

      if (deleted) {
        await ref
            .read(appDatabaseProvider)
            .deleteScreenshotById(widget.assetId);
        await ref.read(screenshotsControllerProvider.notifier).refresh();
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Screenshot deleted')),
          );
        Navigator.of(context).pop(true);
      } else {
        setState(() => _isDeleting = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Deletion canceled')),
          );
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not delete screenshot')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(screenshotDetailProvider(widget.assetId));
    final previewAsync = ref.watch(screenshotPreviewProvider(widget.assetId));
    final accessStatus = ref.watch(screenshotsControllerProvider).value?.accessStatus;
    final isPartialAccess = accessStatus == GalleryAccessStatus.partial;
    final screenshot = detailAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Screenshot'),
        actions: [
          if (screenshot != null) ...[
            IconButton(
              icon: Icon(
                screenshot.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
              ),
              tooltip: screenshot.isPinned ? 'Unpin' : 'Pin',
              onPressed: _isDeleting ? null : () => _togglePin(screenshot),
            ),
            IconButton(
              icon: Icon(
                screenshot.isArchived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
              ),
              tooltip: screenshot.isArchived ? 'Unarchive' : 'Archive',
              onPressed: _isDeleting ? null : () => _toggleArchive(screenshot),
            ),
          ],
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete screenshot',
            onPressed: _isDeleting ? null : () => _confirmAndDelete(screenshot),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _PreviewCard(
              previewAsync: previewAsync,
              isPartialAccess: isPartialAccess,
              onManagePartialAccess: () async {
                await ref
                    .read(screenshotsControllerProvider.notifier)
                    .managePartialAccess();
                ref.invalidate(screenshotPreviewProvider(widget.assetId));
              },
            ),
            const SizedBox(height: 16),
            if (detailAsync.isLoading && screenshot == null)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (screenshot == null)
              const _NotIndexedNotice()
            else ...[
              _CategoryAndMetaRow(
                screenshot: screenshot,
                onChangeCategory: () => _pickCategory(screenshot),
              ),
              const SizedBox(height: 16),
              _NoteSection(
                note: screenshot.userNote,
                onEditNote: () => _editNote(screenshot),
              ),
              const SizedBox(height: 16),
              _ExtractedTextSection(
                screenshot: screenshot,
                onCopyText: screenshot.ocrText.trim().isEmpty
                    ? null
                    : () => _copyText(screenshot.ocrText),
              ),
              if (screenshot.labels.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                _LabelsSection(labelsText: screenshot.labels),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.previewAsync,
    required this.isPartialAccess,
    required this.onManagePartialAccess,
  });

  final AsyncValue<Uint8List?> previewAsync;
  final bool isPartialAccess;
  final VoidCallback onManagePartialAccess;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 320,
        color: colorScheme.surfaceContainerHighest,
        child: previewAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Icon(
              Icons.broken_image_outlined,
              size: 48,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          data: (bytes) {
            if (bytes == null || bytes.isEmpty) {
              if (isPartialAccess) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.visibility_off_outlined,
                          size: 44,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Hidden under limited photo access',
                          style: theme.textTheme.titleSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Your saved text and notes remain intact. Grant access to view the image.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: onManagePartialAccess,
                          child: const Text('Manage access'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Center(
                child: Icon(
                  Icons.image_not_supported_outlined,
                  size: 48,
                  color: colorScheme.onSurfaceVariant,
                ),
              );
            }
            return InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CategoryAndMetaRow extends StatelessWidget {
  const _CategoryAndMetaRow({
    required this.screenshot,
    required this.onChangeCategory,
  });

  final Screenshot screenshot;
  final VoidCallback onChangeCategory;

  @override
  Widget build(BuildContext context) {
    final category = ScreenshotCategory.fromDbValue(screenshot.category);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ActionChip(
          avatar: Icon(category.icon, size: 18),
          label: Text(
            screenshot.isCategoryManual
                ? '${category.displayName} (Manual)'
                : category.displayName,
          ),
          onPressed: onChangeCategory,
        ),
        if (screenshot.isPinned)
          const Chip(
            avatar: Icon(Icons.push_pin, size: 16),
            label: Text('Pinned'),
          ),
        if (screenshot.isArchived)
          const Chip(
            avatar: Icon(Icons.archive_outlined, size: 16),
            label: Text('Archived'),
          ),
      ],
    );
  }
}

class _NoteSection extends StatelessWidget {
  const _NoteSection({
    required this.note,
    required this.onEditNote,
  });

  final String note;
  final VoidCallback onEditNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final trimmed = note.trim();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.note_outlined, size: 18, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Note',
                    style: theme.textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: onEditNote,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(trimmed.isEmpty ? 'Add note' : 'Edit'),
                ),
              ],
            ),
            if (trimmed.isNotEmpty)
              Text(trimmed, style: theme.textTheme.bodyMedium)
            else
              Text(
                'Add a personal note to make this screenshot even easier to find.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ExtractedTextSection extends StatelessWidget {
  const _ExtractedTextSection({
    required this.screenshot,
    required this.onCopyText,
  });

  final Screenshot screenshot;
  final VoidCallback? onCopyText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final trimmed = screenshot.ocrText.trim();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.text_snippet_outlined,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Extracted text',
                    style: theme.textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: onCopyText,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copy text'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (trimmed.isNotEmpty)
              SelectableText(
                trimmed,
                style: theme.textTheme.bodyMedium,
              )
            else
              Text(
                screenshot.status == ScreenshotStatus.pending
                    ? 'Waiting to be indexed...'
                    : screenshot.status == ScreenshotStatus.failed
                    ? 'Could not extract text from this screenshot.'
                    : 'No text detected in this screenshot.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LabelsSection extends StatelessWidget {
  const _LabelsSection({required this.labelsText});

  final String labelsText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labels = labelsText
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.label_outline,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text('Detected labels', style: theme.textTheme.titleSmall),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final label in labels)
                  Chip(
                    label: Text(label),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteEditorDialog extends StatefulWidget {
  const _NoteEditorDialog({required this.initialNote});

  final String initialNote;

  @override
  State<_NoteEditorDialog> createState() => _NoteEditorDialogState();
}

class _NoteEditorDialogState extends State<_NoteEditorDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initialNote.trim().isEmpty ? 'Add note' : 'Edit note',
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 4,
        minLines: 2,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          hintText: 'Write a searchable note...',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _NotIndexedNotice extends StatelessWidget {
  const _NotIndexedNotice();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'This screenshot has not been queued in SnapSeek yet.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
