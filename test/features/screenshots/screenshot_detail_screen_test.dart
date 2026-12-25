import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';
import 'package:snapseek/features/screenshots/presentation/screenshot_detail_screen.dart';

final Uint8List _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _FakeDetailGalleryRepository implements GalleryRepository {
  bool deleteResult = true;
  final List<String> deletedIds = [];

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
  Future<bool> deleteAsset(String assetId) async {
    deletedIds.add(assetId);
    return deleteResult;
  }

  @override
  Future<Set<String>> deleteAssets(Iterable<String> assetIds) async {
    final deleted = <String>{};
    for (final id in assetIds) {
      if (await deleteAsset(id)) {
        deleted.add(id);
      }
    }
    return deleted;
  }

  @override
  Future<bool> assetExists(String assetId) async => true;
}

void main() {
  late AppDatabase db;
  late _FakeDetailGalleryRepository galleryRepo;

  setUp(() async {
    db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    galleryRepo = _FakeDetailGalleryRepository();

    final now = DateTime.utc(2026, 12, 22, 18, 0);
    await db.insertPendingScreenshot(id: 'shot_1', takenAt: now);
    await db.saveIndexedContent(
      id: 'shot_1',
      ocrText: 'TOTALE EUR 14.50\nBar Roma',
      labels: 'Receipt, Paper',
      autoCategory: 'receipts',
      indexedAt: now,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildDetailHost() {
    return ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        galleryRepositoryProvider.overrideWithValue(galleryRepo),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const ScreenshotDetailScreen(assetId: 'shot_1'),
                    ),
                  );
                },
                child: const Text('Open Detail'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('supports copy text, pin, archive, add note, and manual category', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map<dynamic, dynamic>)['text']
              as String?;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    await tester.pumpWidget(buildDetailHost());
    await tester.tap(find.text('Open Detail'));
    await tester.pumpAndSettle();

    expect(find.text('Receipts'), findsOneWidget);
    expect(find.text('TOTALE EUR 14.50\nBar Roma'), findsOneWidget);

    // 1. Copy OCR text.
    await tester.ensureVisible(find.text('Copy text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy text'));
    await tester.pumpAndSettle();
    expect(copiedText, 'TOTALE EUR 14.50\nBar Roma');

    // Verify detected labels card renders cleanly.
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Receipt'), findsOneWidget);

    // 2. Pin screenshot.
    await tester.tap(find.byTooltip('Pin'));
    await tester.pumpAndSettle();
    expect((await db.getScreenshotById('shot_1'))!.isPinned, isTrue);

    // 3. Archive screenshot.
    await tester.tap(find.byTooltip('Archive'));
    await tester.pumpAndSettle();
    expect((await db.getScreenshotById('shot_1'))!.isArchived, isTrue);

    // Scroll back up to inspect badges and edit note / category.
    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('Pinned'), findsOneWidget);
    expect(find.text('Archived'), findsOneWidget);

    // 4. Add a searchable personal note.
    await tester.tap(find.text('Add note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Expense report Milan');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect((await db.getScreenshotById('shot_1'))!.userNote, 'Expense report Milan');
    expect(
      (await db.search('Expense', includeArchived: true)).map((r) => r.s.id),
      ['shot_1'],
    );

    // 5. Override category manually.
    await tester.tap(find.text('Receipts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();

    final updated = await db.getScreenshotById('shot_1');
    expect(updated!.category, 'notes');
    expect(updated.isCategoryManual, isTrue);
    expect(find.text('Notes (Manual)'), findsOneWidget);
  });

  testWidgets('delete requires confirmation and removes DB row only when OS approves', (
    tester,
  ) async {
    await tester.pumpWidget(buildDetailHost());
    await tester.tap(find.text('Open Detail'));
    await tester.pumpAndSettle();

    // Cancel confirmation dialog -> nothing deleted.
    await tester.tap(find.byTooltip('Delete screenshot'));
    await tester.pumpAndSettle();
    expect(find.text('Delete screenshot?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(galleryRepo.deletedIds, isEmpty);
    expect(await db.getScreenshotById('shot_1'), isNotNull);

    // Confirm dialog when OS denies/cancels -> DB row stays intact.
    galleryRepo.deleteResult = false;
    await tester.tap(find.byTooltip('Delete screenshot'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(galleryRepo.deletedIds, ['shot_1']);
    expect(await db.getScreenshotById('shot_1'), isNotNull);
    expect(find.byType(ScreenshotDetailScreen), findsOneWidget);

    // Confirm dialog when OS approves -> DB row removed and screen pops.
    galleryRepo.deleteResult = true;
    await tester.tap(find.byTooltip('Delete screenshot'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(await db.getScreenshotById('shot_1'), isNull);
    expect(find.byType(ScreenshotDetailScreen), findsNothing);
    expect(find.text('Open Detail'), findsOneWidget);
  });
}
