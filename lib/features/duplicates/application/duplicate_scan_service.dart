import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/features/duplicates/domain/perceptual_hash.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

typedef ScreenshotHashCalculator = Future<int?> Function(Uint8List imageBytes);
typedef DuplicateScanProgressCallback =
    void Function(DuplicateScanProgress progress);

final duplicateScanServiceProvider = Provider<DuplicateScanService>((ref) {
  return DuplicateScanService(
    galleryRepository: ref.watch(galleryRepositoryProvider),
  );
});

class DuplicateScanProgress {
  const DuplicateScanProgress({
    required this.scannedCount,
    required this.expectedCount,
    required this.skippedCount,
  });

  final int scannedCount;
  final int expectedCount;
  final int skippedCount;
}

class DuplicateScreenshot {
  const DuplicateScreenshot({required this.asset, required this.hash});

  final GalleryAsset asset;
  final int hash;
}

class DuplicateGroup {
  const DuplicateGroup(this.screenshots);

  final List<DuplicateScreenshot> screenshots;
}

class DuplicateScanResult {
  const DuplicateScanResult({
    required this.groups,
    required this.scannedCount,
    required this.skippedCount,
  });

  final List<DuplicateGroup> groups;
  final int scannedCount;
  final int skippedCount;
}

class DuplicateScanService {
  DuplicateScanService({
    required GalleryRepository galleryRepository,
    ScreenshotHashCalculator hashCalculator = PerceptualHash.calculate,
    this.pageSize = 60,
    this.thumbnailSize = 48,
    this.maxHammingDistance = 6,
  }) : _galleryRepository = galleryRepository,
       _hashCalculator = hashCalculator {
    if (pageSize <= 0 ||
        thumbnailSize <= 0 ||
        maxHammingDistance < 0 ||
        maxHammingDistance > 64) {
      throw ArgumentError(
        'Scan sizes must be positive and threshold must be between 0 and 64.',
      );
    }
  }

  final GalleryRepository _galleryRepository;
  final ScreenshotHashCalculator _hashCalculator;
  final int pageSize;
  final int thumbnailSize;
  final int maxHammingDistance;

  Future<DuplicateScanResult> scanAlbum({
    required String albumId,
    required int expectedCount,
    DuplicateScanProgressCallback? onProgress,
  }) async {
    final candidates = <DuplicateScreenshot>[];
    var scannedCount = 0;
    var skippedCount = 0;
    var page = 0;

    while (true) {
      final assets = await _galleryRepository.getAssetsPage(
        albumId: albumId,
        page: page,
        pageSize: pageSize,
      );
      if (assets.isEmpty) {
        break;
      }

      for (final asset in assets) {
        try {
          final thumbnail = await _galleryRepository.loadThumbnail(
            asset.id,
            size: thumbnailSize,
          );
          if (thumbnail == null || thumbnail.isEmpty) {
            skippedCount++;
          } else {
            final hash = await _hashCalculator(thumbnail);
            if (hash == null) {
              skippedCount++;
            } else {
              candidates.add(DuplicateScreenshot(asset: asset, hash: hash));
            }
          }
        } catch (_) {
          // A single unreadable image should not stop the rest of the scan.
          skippedCount++;
        }

        scannedCount++;
        onProgress?.call(
          DuplicateScanProgress(
            scannedCount: scannedCount,
            expectedCount: expectedCount,
            skippedCount: skippedCount,
          ),
        );
      }

      page++;
      if (assets.length < pageSize) {
        break;
      }
    }

    return DuplicateScanResult(
      groups: findDuplicateGroups(
        candidates,
        maxHammingDistance: maxHammingDistance,
      ),
      scannedCount: scannedCount,
      skippedCount: skippedCount,
    );
  }

  static List<DuplicateGroup> findDuplicateGroups(
    Iterable<DuplicateScreenshot> candidates, {
    int maxHammingDistance = 6,
    double maxAspectRatioDifference = 0.08,
  }) {
    final groups = <List<DuplicateScreenshot>>[];
    for (final candidate in candidates) {
      var bestGroupIndex = -1;
      var closestDistance = maxHammingDistance + 1;

      for (var index = 0; index < groups.length; index++) {
        final representative = groups[index].first;
        if (!_similarAspectRatio(
          candidate.asset,
          representative.asset,
          maxDifference: maxAspectRatioDifference,
        )) {
          continue;
        }
        final distance = PerceptualHash.hammingDistance(
          candidate.hash,
          representative.hash,
        );
        if (distance <= maxHammingDistance && distance < closestDistance) {
          bestGroupIndex = index;
          closestDistance = distance;
        }
      }

      if (bestGroupIndex == -1) {
        groups.add([candidate]);
      } else {
        groups[bestGroupIndex].add(candidate);
      }
    }

    return [
      for (final group in groups)
        if (group.length > 1) DuplicateGroup(List.unmodifiable(group)),
    ];
  }

  static bool _similarAspectRatio(
    GalleryAsset first,
    GalleryAsset second, {
    required double maxDifference,
  }) {
    if (first.width <= 0 ||
        first.height <= 0 ||
        second.width <= 0 ||
        second.height <= 0) {
      return false;
    }
    final firstRatio = first.width / first.height;
    final secondRatio = second.width / second.height;
    return (firstRatio - secondRatio).abs() /
            (firstRatio > secondRatio ? firstRatio : secondRatio) <=
        maxDifference;
  }
}
