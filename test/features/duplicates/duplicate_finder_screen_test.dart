import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/duplicates/application/duplicate_scan_service.dart';
import 'package:snapseek/features/duplicates/presentation/duplicate_finder_screen.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

final Uint8List _thumbnail = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _FakeGalleryRepository implements GalleryRepository {
  _FakeGalleryRepository(this.assets);

  final List<GalleryAsset> assets;
  final List<Set<String>> deleteRequests = [];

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
  }) async {
    final start = page * pageSize;
    if (start >= assets.length) {
      return const [];
    }
    final end = (start + pageSize).clamp(0, assets.length);
    return assets.sublist(start, end);
  }

  @override
  Future<Uint8List?> loadThumbnail(String assetId, {int size = 300}) async =>
      _thumbnail;

  @override
  Future<File?> resolveImageFile(String assetId) async => null;

  @override
  Future<bool> deleteAsset(String assetId) async => true;

  @override
  Future<Set<String>> deleteAssets(Iterable<String> assetIds) async {
    final requested = Set<String>.of(assetIds);
    deleteRequests.add(requested);
    return requested.contains('duplicate_a') ? {'duplicate_a'} : {};
  }

  @override
  Future<bool> assetExists(String assetId) async => true;
}

void main() {
  late AppDatabase db;
  late _FakeGalleryRepository galleryRepository;

  setUp(() async {
    db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final takenAt = DateTime.utc(2026, 12, 25);
    await db.insertPendingScreenshot(id: 'duplicate_a', takenAt: takenAt);
    await db.insertPendingScreenshot(id: 'duplicate_b', takenAt: takenAt);
    galleryRepository = _FakeGalleryRepository([
      GalleryAsset(
        id: 'duplicate_a',
        takenAt: takenAt,
        width: 1080,
        height: 2400,
      ),
      GalleryAsset(
        id: 'duplicate_b',
        takenAt: takenAt,
        width: 1080,
        height: 2400,
      ),
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('requires confirmation and only removes OS-confirmed assets', (
    tester,
  ) async {
    final scanService = DuplicateScanService(
      galleryRepository: galleryRepository,
      hashCalculator: (_) async => 42,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          galleryRepositoryProvider.overrideWithValue(galleryRepository),
          duplicateScanServiceProvider.overrideWithValue(scanService),
        ],
        child: const MaterialApp(
          home: DuplicateFinderScreen(
            album: ScreenshotAlbum(
              id: 'screenshots',
              name: 'Screenshots',
              assetCount: 2,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Scan album'));
    await tester.pumpAndSettle();
    expect(find.text('Group 1 · 2 similar'), findsOneWidget);

    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete selected (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Delete selected screenshots?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(galleryRepository.deleteRequests, isEmpty);
    expect(await db.getScreenshotById('duplicate_a'), isNotNull);

    await tester.tap(find.text('Delete selected (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(galleryRepository.deleteRequests, [
      {'duplicate_a'},
    ]);
    expect(await db.getScreenshotById('duplicate_a'), isNull);
    expect(await db.getScreenshotById('duplicate_b'), isNotNull);
  });
}
