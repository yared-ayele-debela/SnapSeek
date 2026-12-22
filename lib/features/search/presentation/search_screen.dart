import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/widgets/app_state_view.dart';
import 'package:snapseek/features/categories/domain/screenshot_category.dart';
import 'package:snapseek/features/categories/presentation/category_ui.dart';
import 'package:snapseek/features/screenshots/presentation/screenshot_detail_screen.dart';
import 'package:snapseek/features/search/application/search_controller.dart';
import 'package:snapseek/features/search/presentation/widgets/search_result_card.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _clearQuery() {
    _textController.clear();
    ref.read(searchControllerProvider.notifier).setQuery('');
  }

  void _clearAllFilters() {
    _textController.clear();
    ref.read(searchControllerProvider.notifier).clearAllFilters();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchControllerProvider);
    final controller = ref.read(searchControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _textController,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Search text, labels, notes...',
            border: InputBorder.none,
          ),
          onChanged: controller.setQuery,
        ),
        actions: [
          if (state.rawQuery.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Clear search',
              onPressed: _clearQuery,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _CategoryFilterBar(
              selectedCategory: state.selectedCategory,
              includeArchived: state.includeArchived,
              onSelectCategory: controller.selectCategory,
              onToggleArchived: controller.toggleIncludeArchived,
            ),
            if (state.isLoading)
              const LinearProgressIndicator(minHeight: 2)
            else
              const Divider(height: 1),
            Expanded(
              child: _buildBody(context, state),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, SearchState state) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (state.errorMessage != null) {
      return AppStateView(
        icon: Icons.error_outline,
        title: 'Search unavailable',
        message: state.errorMessage!,
        isError: true,
        primaryAction: FilledButton(
          onPressed: () =>
              ref.read(searchControllerProvider.notifier).refresh(),
          child: const Text('Retry'),
        ),
      );
    }

    if (!state.hasActiveFilter) {
      return const AppStateView(
        icon: Icons.search,
        title: 'Search your screenshots',
        message:
            'Type any word, code, address, label, or note — or tap a category chip above to browse.',
      );
    }

    if (state.results.isEmpty && !state.isLoading) {
      return AppStateView(
        icon: Icons.search_off_outlined,
        title: 'No matching screenshots',
        message: 'Try another keyword or clear your category filter.',
        primaryAction: OutlinedButton(
          onPressed: _clearAllFilters,
          child: const Text('Clear filters'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Text(
            state.results.length == 1
                ? '1 result'
                : '${state.results.length} results',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
            itemCount: state.results.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = state.results[index];
              return SearchResultCard(
                item: item,
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ScreenshotDetailScreen(
                        assetId: item.screenshot.id,
                      ),
                    ),
                  );
                  if (mounted) {
                    await ref
                        .read(searchControllerProvider.notifier)
                        .refresh();
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CategoryFilterBar extends StatelessWidget {
  const _CategoryFilterBar({
    required this.selectedCategory,
    required this.includeArchived,
    required this.onSelectCategory,
    required this.onToggleArchived,
  });

  final ScreenshotCategory? selectedCategory;
  final bool includeArchived;
  final ValueChanged<ScreenshotCategory?> onSelectCategory;
  final VoidCallback onToggleArchived;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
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
                label: Text(category.displayName),
                selected: selectedCategory == category,
                onSelected: (selected) {
                  onSelectCategory(selected ? category : null);
                },
              ),
            ),
          FilterChip(
            avatar: const Icon(Icons.archive_outlined, size: 16),
            label: const Text('Archived'),
            selected: includeArchived,
            onSelected: (_) => onToggleArchived(),
          ),
        ],
      ),
    );
  }
}
