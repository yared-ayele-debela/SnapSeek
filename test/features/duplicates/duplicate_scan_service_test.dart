import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/features/duplicates/application/duplicate_scan_service.dart';
import 'package:snapseek/features/duplicates/domain/perceptual_hash.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

class _FakeGalleryRepository implements GalleryRepository {
  _FakeGalleryRepository(this.assets, {this.unreadableIds = const {}});

  final List<GalleryAsset> assets;
  final Set<String> unreadableIds;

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
  Future<Uint8List?> loadThumbnail(String assetId, {int size = 300}) async {
    if (unreadableIds.contains(assetId)) {
      return null;
    }
    final assetIndex = assets.indexWhere((asset) => asset.id == assetId);
    return Uint8List.fromList([assetIndex]);
  }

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

GalleryAsset _asset(String id, {int width = 1080, int height = 2400}) {
  return GalleryAsset(
    id: id,
    takenAt: DateTime.utc(2026, 12, 25),
    width: width,
    height: height,
  );
}

void main() {
  group('PerceptualHash', () {
    test('calculates a hash from an encoded thumbnail', () async {
      final thumbnail = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );

      expect(await PerceptualHash.calculate(thumbnail), isA<int>());
    });

    test('encodes horizontal grayscale gradients into difference bits', () {
      final pixels = List<int>.filled(
        PerceptualHash.width * PerceptualHash.height,
        0,
      );
      for (var row = 0; row < PerceptualHash.height; row++) {
        pixels[row * PerceptualHash.width] = 255;
      }

      final expected = [
        for (var row = 0; row < PerceptualHash.height; row++) 1 << (row * 8),
      ].fold<int>(0, (hash, bit) => hash | bit);

      expect(PerceptualHash.fromGrayscalePixels(pixels), expected);
    });

    test('counts differing bits in two hashes', () {
      expect(PerceptualHash.hammingDistance(0, 0), 0);
      expect(PerceptualHash.hammingDistance(0, 0xff), 8);
      expect(PerceptualHash.hammingDistance(0, -1), 64);
    });

    test('rejects grayscale input with an invalid size', () {
      expect(
        () => PerceptualHash.fromGrayscalePixels([0]),
        throwsArgumentError,
      );
    });
  });

  group('DuplicateScanService', () {
    test(
      'scans all album pages, groups close hashes, and reports progress',
      () async {
        final assets = [
          _asset('first'),
          _asset('near-copy'),
          _asset('unrelated'),
          _asset('unreadable'),
          _asset('landscape', width: 2400, height: 1080),
        ];
        final service = DuplicateScanService(
          galleryRepository: _FakeGalleryRepository(
            assets,
            unreadableIds: const {'unreadable'},
          ),
          pageSize: 2,
          hashCalculator: (bytes) async => switch (bytes.first) {
            0 => 0,
            1 => 1,
            2 => 0xfff,
            _ => 0,
          },
        );
        final progress = <DuplicateScanProgress>[];

        final result = await service.scanAlbum(
          albumId: 'screenshots',
          expectedCount: assets.length,
          onProgress: progress.add,
        );

        expect(result.scannedCount, 5);
        expect(result.skippedCount, 1);
        expect(result.groups, hasLength(1));
        expect(
          result.groups.single.screenshots.map((match) => match.asset.id),
          ['first', 'near-copy'],
        );
        expect(progress, hasLength(5));
        expect(progress.last.scannedCount, 5);
        expect(progress.last.skippedCount, 1);
      },
    );

    test(
      'keeps screenshots with different aspect ratios in separate groups',
      () {
        final groups = DuplicateScanService.findDuplicateGroups([
          DuplicateScreenshot(asset: _asset('portrait'), hash: 0),
          DuplicateScreenshot(
            asset: _asset('landscape', width: 2400, height: 1080),
            hash: 0,
          ),
        ]);

        expect(groups, isEmpty);
      },
    );
  });
}
