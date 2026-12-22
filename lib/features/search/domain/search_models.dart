import 'package:flutter/foundation.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/core/database/fts_query_builder.dart';
import 'package:snapseek/features/categories/domain/screenshot_category.dart';

/// A single item shown in the search/filter results list.
@immutable
class SearchResultItem {
  const SearchResultItem({
    required this.screenshot,
    required this.snippet,
    this.rank,
  });

  final Screenshot screenshot;

  /// Highlight-marked snippet (from FTS5 `snippet()`) or plain preview text
  /// when browsing by category without a text query.
  final String snippet;

  /// Negative SQLite `bm25()` score when produced by FTS5 search, or `null`
  /// when browsing by category.
  final double? rank;

  ScreenshotCategory get category =>
      ScreenshotCategory.fromDbValue(screenshot.category);
}

/// One plain or highlighted slice parsed from an FTS5 snippet string.
@immutable
class SnippetSegment {
  const SnippetSegment({
    required this.text,
    required this.isHighlighted,
  });

  final String text;
  final bool isHighlighted;

  @override
  bool operator ==(Object other) {
    return other is SnippetSegment &&
        other.text == text &&
        other.isHighlighted == isHighlighted;
  }

  @override
  int get hashCode => Object.hash(text, isHighlighted);
}

/// Parses FTS5 sentinel highlight markers into renderable [SnippetSegment]s.
abstract final class SnippetParser {
  static List<SnippetSegment> parse(
    String rawSnippet, {
    String startMarker = FtsQueryBuilder.defaultHighlightStart,
    String endMarker = FtsQueryBuilder.defaultHighlightEnd,
  }) {
    if (rawSnippet.isEmpty) {
      return const [];
    }

    final segments = <SnippetSegment>[];
    var cursor = 0;

    while (cursor < rawSnippet.length) {
      final startIdx = rawSnippet.indexOf(startMarker, cursor);
      if (startIdx == -1) {
        final tail = rawSnippet.substring(cursor).replaceAll(endMarker, '');
        if (tail.isNotEmpty) {
          segments.add(SnippetSegment(text: tail, isHighlighted: false));
        }
        break;
      }

      if (startIdx > cursor) {
        final plain = rawSnippet
            .substring(cursor, startIdx)
            .replaceAll(endMarker, '');
        if (plain.isNotEmpty) {
          segments.add(SnippetSegment(text: plain, isHighlighted: false));
        }
      }

      final highlightStart = startIdx + startMarker.length;
      final endIdx = rawSnippet.indexOf(endMarker, highlightStart);
      if (endIdx == -1) {
        final rest = rawSnippet.substring(highlightStart);
        if (rest.isNotEmpty) {
          segments.add(SnippetSegment(text: rest, isHighlighted: true));
        }
        break;
      }

      final highlighted = rawSnippet.substring(highlightStart, endIdx);
      if (highlighted.isNotEmpty) {
        segments.add(SnippetSegment(text: highlighted, isHighlighted: true));
      }

      cursor = endIdx + endMarker.length;
    }

    return segments;
  }

  /// Builds a clean fallback preview snippet for a [Screenshot] when browsing
  /// without an FTS5 match snippet.
  static String fallbackPreview(Screenshot screenshot) {
    final candidates = [
      screenshot.userNote.trim(),
      screenshot.ocrText.trim(),
      screenshot.labels.trim(),
    ];

    for (final candidate in candidates) {
      if (candidate.isNotEmpty) {
        return candidate.replaceAll(RegExp(r'\s+'), ' ');
      }
    }
    return '';
  }
}
