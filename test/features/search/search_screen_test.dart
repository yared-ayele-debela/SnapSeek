import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';
import 'package:snapseek/features/search/application/search_controller.dart';
import 'package:snapseek/features/search/presentation/search_screen.dart';
import 'package:snapseek/features/search/presentation/widgets/highlighted_snippet_text.dart';
import 'package:snapseek/features/search/presentation/widgets/search_result_card.dart';

final Uint8List _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _ThumbOnlyGalleryRepository implements GalleryRepository {
  @override
  Future<GalleryAccessStatus> requestAccess() async =>
      GalleryAccessStatus.granted;

  @override
  Future<GalleryAccessStatus> getAccessStatus() async =>
      GalleryAccessStatus.granted;

  @override
  Future<void> presentLimitedPicker() async {}

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<List<ScreenshotAlbum>> getImageAlbums() async => const [];

  @override
  Future<List<GalleryAsset>> getAssetsPage({
    required String albumId,
    required int page,
    required int pageSize,
  }) async => const [];

  @override
  Future<Uint8List?> loadThumbnail(String assetId, {int size = 300}) async =>
      _tinyPng;

  @override
  Future<File?> resolveImageFile(String assetId) async => null;

  @override
  Future<bool> deleteAsset(String assetId) async => true;

  @override
  Future<Set<String>> deleteAssets(Iterable<String> assetIds) async =>
      assetIds.toSet();

  @override
  Future<bool> assetExists(String assetId) async => true;
}

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );

    final now = DateTime.utc(2026, 12, 22, 12, 0);
    await db.insertPendingScreenshotsBatch([
      (id: 'receipt_1', takenAt: now),
      (id: 'recipe_1', takenAt: now.subtract(const Duration(hours: 1))),
      (id: 'pinned_1', takenAt: now.subtract(const Duration(hours: 2))),
      (id: 'archived_1', takenAt: now.subtract(const Duration(hours: 3))),
    ]);

    await db.saveIndexedContent(
      id: 'receipt_1',
      ocrText: 'Caffè Roma Scontrino TOTALE € 4,50',
      labels: '',
      autoCategory: 'receipts',
      indexedAt: now,
    );
    await db.saveIndexedContent(
      id: 'recipe_1',
      ocrText: 'Tiramisù ricetta con caffè espresso e mascarpone',
      labels: '',
      autoCategory: 'recipes',
      indexedAt: now,
    );
    await db.saveIndexedContent(
      id: 'pinned_1',
      ocrText: 'Note: try this caffè place next week',
      labels: '',
      autoCategory: 'notes',
      indexedAt: now,
    );
    await db.setPinned('pinned_1', isPinned: true);

    await db.saveIndexedContent(
      id: 'archived_1',
      ocrText: 'Old caffè receipt archived',
      labels: '',
      autoCategory: 'receipts',
      indexedAt: now,
    );
    await db.setArchived('archived_1', isArchived: true);
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildSearchApp() {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        galleryRepositoryProvider.overrideWithValue(
          _ThumbOnlyGalleryRepository(),
        ),
      ],
      child: const MaterialApp(home: SearchScreen()),
    );
  }

  testWidgets('debounces live search, highlights snippets, and ranks pinned first', (
    tester,
  ) async {
    await tester.pumpWidget(buildSearchApp());
    expect(find.text('Search your screenshots'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'caffe');
    // Before debounce elapses, results are not yet displayed.
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(SearchResultCard), findsNothing);

    // After debounce elapses, all 3 non-archived matches appear (pinned first).
    await tester.pump(ScreenshotSearchController.debounceDuration);
    await tester.pumpAndSettle();

    expect(find.text('3 results'), findsOneWidget);
    final cards = tester
        .widgetList<SearchResultCard>(find.byType(SearchResultCard))
        .toList();
    expect(cards.first.item.screenshot.id, 'pinned_1');
    expect(find.byType(HighlightedSnippetText), findsNWidgets(3));
  });

  testWidgets('filters by category chip both with and without a text query', (
    tester,
  ) async {
    await tester.pumpWidget(buildSearchApp());

    // Browse Receipts without typing a query.
    await tester.tap(find.text('Receipts'));
    await tester.pumpAndSettle();

    expect(find.text('1 result'), findsOneWidget);
    final browseCard = tester.widget<SearchResultCard>(
      find.byType(SearchResultCard),
    );
    expect(browseCard.item.screenshot.id, 'receipt_1');

    // Combine text query + Recipes chip.
    await tester.tap(find.text('Recipes'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'caffe');
    await tester.pump(ScreenshotSearchController.debounceDuration);
    await tester.pumpAndSettle();

    expect(find.text('1 result'), findsOneWidget);
    final filteredCard = tester.widget<SearchResultCard>(
      find.byType(SearchResultCard),
    );
    expect(filteredCard.item.screenshot.id, 'recipe_1');
  });

  testWidgets('handles hostile queries safely and toggles archived filter', (
    tester,
  ) async {
    await tester.pumpWidget(buildSearchApp());

    // Symbols-only input must not throw and should display empty results state.
    await tester.enterText(find.byType(TextField), '""" --- (***)');
    await tester.pump(ScreenshotSearchController.debounceDuration);
    await tester.pumpAndSettle();

    expect(find.text('No matching screenshots'), findsOneWidget);

    // FTS5 operator keywords inside symbols are escaped as literal prefix terms
    // ("NOT"* matches "Note" on pinned_1 without throwing).
    await tester.enterText(find.byType(TextField), '""" NOT (***)');
    await tester.pump(ScreenshotSearchController.debounceDuration);
    await tester.pumpAndSettle();

    expect(find.text('1 result'), findsOneWidget);

    // Search "caffe" then scroll chip bar and enable Archived toggle.
    await tester.enterText(find.byType(TextField), 'caffe');
    await tester.pump(ScreenshotSearchController.debounceDuration);
    await tester.pumpAndSettle();
    expect(find.text('3 results'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Archived'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Archived'));
    await tester.pumpAndSettle();

    expect(find.text('4 results'), findsOneWidget);
  });
}
