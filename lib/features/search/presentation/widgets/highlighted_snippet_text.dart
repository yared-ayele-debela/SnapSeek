import 'package:flutter/material.dart';
import 'package:snapseek/features/search/domain/search_models.dart';

/// Renders an FTS5 snippet with highlighted match spans styled for Material 3
/// light and dark themes.
class HighlightedSnippetText extends StatelessWidget {
  const HighlightedSnippetText({
    required this.snippet,
    this.maxLines = 3,
    super.key,
  });

  final String snippet;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final baseStyle = theme.textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
      height: 1.35,
    );
    final highlightStyle = baseStyle?.copyWith(
      color: colorScheme.onPrimaryContainer,
      backgroundColor: colorScheme.primaryContainer,
      fontWeight: FontWeight.w600,
    );

    final segments = SnippetParser.parse(snippet);
    if (segments.isEmpty) {
      return const SizedBox.shrink();
    }

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          for (final segment in segments)
            TextSpan(
              text: segment.text,
              style: segment.isHighlighted ? highlightStyle : null,
            ),
        ],
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
