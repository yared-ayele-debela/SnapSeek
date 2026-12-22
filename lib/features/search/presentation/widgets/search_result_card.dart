import 'package:flutter/material.dart';
import 'package:snapseek/features/categories/presentation/category_ui.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/presentation/widgets/screenshot_thumbnail_tile.dart';
import 'package:snapseek/features/search/domain/search_models.dart';
import 'package:snapseek/features/search/presentation/widgets/highlighted_snippet_text.dart';

class SearchResultCard extends StatelessWidget {
  const SearchResultCard({
    required this.item,
    this.onTap,
    super.key,
  });

  final SearchResultItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final screenshot = item.screenshot;
    final category = item.category;

    final asset = GalleryAsset(
      id: screenshot.id,
      takenAt: screenshot.takenAt,
      width: 0,
      height: 0,
    );

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: ScreenshotThumbnailTile(asset: asset),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          category.icon,
                          size: 14,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            category.displayName,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (screenshot.isPinned) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.push_pin,
                            size: 14,
                            color: colorScheme.tertiary,
                            semanticLabel: 'Pinned',
                          ),
                        ],
                        if (screenshot.isArchived) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.archive_outlined,
                            size: 14,
                            color: colorScheme.onSurfaceVariant,
                            semanticLabel: 'Archived',
                          ),
                        ],
                        const Spacer(),
                        Text(
                          _formatDate(screenshot.takenAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (item.snippet.isNotEmpty)
                      HighlightedSnippetText(
                        snippet: item.snippet,
                        maxLines: 3,
                      )
                    else
                      Text(
                        'No extracted text',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    if (screenshot.userNote.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.note_outlined,
                            size: 13,
                            color: colorScheme.secondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              screenshot.userNote.trim(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.secondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = dt.toLocal();
    return '${months[local.month - 1]} ${local.day}, ${local.year}';
  }
}
