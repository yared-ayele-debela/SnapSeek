import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/core/database/fts_query_builder.dart';
import 'package:snapseek/features/categories/domain/screenshot_category.dart';
import 'package:snapseek/features/search/domain/search_models.dart';

@immutable
class SearchState {
  const SearchState({
    this.rawQuery = '',
    this.selectedCategory,
    this.includeArchived = false,
    this.isLoading = false,
    this.results = const [],
    this.hasActiveFilter = false,
    this.errorMessage,
  });

  final String rawQuery;
  final ScreenshotCategory? selectedCategory;
  final bool includeArchived;
  final bool isLoading;
  final List<SearchResultItem> results;
  final bool hasActiveFilter;
  final String? errorMessage;

  bool get hasQuery => rawQuery.trim().isNotEmpty;

  SearchState copyWith({
    String? rawQuery,
    ScreenshotCategory? selectedCategory,
    bool clearCategory = false,
    bool? includeArchived,
    bool? isLoading,
    List<SearchResultItem>? results,
    bool? hasActiveFilter,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SearchState(
      rawQuery: rawQuery ?? this.rawQuery,
      selectedCategory: clearCategory
          ? null
          : (selectedCategory ?? this.selectedCategory),
      includeArchived: includeArchived ?? this.includeArchived,
      isLoading: isLoading ?? this.isLoading,
      results: results ?? this.results,
      hasActiveFilter: hasActiveFilter ?? this.hasActiveFilter,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final searchControllerProvider =
    NotifierProvider.autoDispose<ScreenshotSearchController, SearchState>(
      ScreenshotSearchController.new,
    );

/// Manages debounced live FTS5 search and immediate category/archive filters.
class ScreenshotSearchController extends Notifier<SearchState> {
  static const Duration debounceDuration = Duration(milliseconds: 200);

  Timer? _debounceTimer;
  int _generation = 0;

  @override
  SearchState build() {
    ref.onDispose(() {
      _debounceTimer?.cancel();
      _debounceTimer = null;
    });
    return const SearchState();
  }

  /// Updates the search text and runs a debounced FTS5 query.
  void setQuery(String query) {
    _debounceTimer?.cancel();
    state = state.copyWith(rawQuery: query, clearError: true);

    if (query.trim().isEmpty) {
      // Clear or switch to category-browse immediately without waiting.
      unawaited(_executeSearch());
      return;
    }

    state = state.copyWith(isLoading: true, hasActiveFilter: true);
    _debounceTimer = Timer(debounceDuration, () {
      if (ref.mounted) {
        unawaited(_executeSearch());
      }
    });
  }

  /// Selects (or clears, when `null`) a category filter chip immediately.
  void selectCategory(ScreenshotCategory? category) {
    _debounceTimer?.cancel();
    state = state.copyWith(
      selectedCategory: category,
      clearCategory: category == null,
      clearError: true,
    );
    unawaited(_executeSearch());
  }

  /// Toggles whether archived screenshots are included in search results.
  void toggleIncludeArchived() {
    _debounceTimer?.cancel();
    state = state.copyWith(
      includeArchived: !state.includeArchived,
      clearError: true,
    );
    unawaited(_executeSearch());
  }

  /// Clears search text, category filter, and archived toggle.
  void clearAllFilters() {
    _debounceTimer?.cancel();
    _generation++;
    state = const SearchState();
  }

  /// Re-runs the active search/filter (e.g. after a screenshot is edited).
  Future<void> refresh() => _executeSearch();

  Future<void> _executeSearch() async {
    final generation = ++_generation;
    final trimmedQuery = state.rawQuery.trim();
    final category = state.selectedCategory;
    final includeArchived = state.includeArchived;

    final hasFilter =
        trimmedQuery.isNotEmpty || category != null || includeArchived;

    if (!hasFilter) {
      state = state.copyWith(
        isLoading: false,
        results: const [],
        hasActiveFilter: false,
        clearError: true,
      );
      return;
    }

    state = state.copyWith(
      isLoading: true,
      hasActiveFilter: true,
      clearError: true,
    );

    try {
      final db = ref.read(appDatabaseProvider);
      final List<SearchResultItem> items;

      if (trimmedQuery.isNotEmpty) {
        if (FtsQueryBuilder.build(trimmedQuery) == null) {
          items = const [];
        } else {
          final rows = await db.search(
            trimmedQuery,
            category: category?.dbValue,
            includeArchived: includeArchived,
          );
          items = [
            for (final row in rows)
              SearchResultItem(
                screenshot: row.s,
                snippet: (row.matchSnippet ?? '').trim().isNotEmpty
                    ? row.matchSnippet!.trim()
                    : SnippetParser.fallbackPreview(row.s),
                rank: row.rank,
              ),
          ];
        }
      } else {
        final rows = await db.listIndexedScreenshots(
          category: category?.dbValue,
          includeArchived: includeArchived,
        );
        items = [
          for (final row in rows)
            SearchResultItem(
              screenshot: row,
              snippet: SnippetParser.fallbackPreview(row),
            ),
        ];
      }

      if (!ref.mounted || generation != _generation) {
        return;
      }

      state = state.copyWith(
        isLoading: false,
        results: items,
        hasActiveFilter: true,
      );
    } catch (_) {
      if (!ref.mounted || generation != _generation) {
        return;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Search failed. Please try again.',
      );
    }
  }
}
