import 'package:flutter/foundation.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/application/indexing_queue_service.dart';
import 'package:snapseek/features/indexing/application/screenshot_discovery_service.dart';
import 'package:snapseek/features/indexing/domain/indexing_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';
import 'package:snapseek/features/screenshots/domain/screenshot_album_finder.dart';

@immutable
class BackgroundIndexingResult {
  const BackgroundIndexingResult({
    required this.ran,
    this.newlyQueuedCount = 0,
    this.processedCount = 0,
    this.failedCount = 0,
  });

  final bool ran;
  final int newlyQueuedCount;
  final int processedCount;
  final int failedCount;
}

/// Runs a single bounded, best-effort background indexing pass (discovery +
/// OCR/labeling/categorization) suitable for WorkManager execution.
class BackgroundIndexingRunner {
  BackgroundIndexingRunner({
    required AppDatabase database,
    required GalleryRepository galleryRepository,
    required ScreenshotProcessor processor,
    this.maxItemsPerRun = defaultMaxItemsPerRun,
    this.maxRunDuration = defaultMaxRunDuration,
    DateTime Function()? clock,
  }) : _database = database,
       _galleryRepository = galleryRepository,
       _processor = processor,
       _clock = clock ?? DateTime.now;

  static const int defaultMaxItemsPerRun = 25;
  static const Duration defaultMaxRunDuration = Duration(minutes: 4);

  final AppDatabase _database;
  final GalleryRepository _galleryRepository;
  final ScreenshotProcessor _processor;
  final int maxItemsPerRun;
  final Duration maxRunDuration;
  final DateTime Function() _clock;

  Future<BackgroundIndexingResult> run() async {
    final startedAt = _clock();
    bool isTimedOut() => _clock().difference(startedAt) >= maxRunDuration;

    final album = await _resolveTargetAlbum();
    if (album == null) {
      return const BackgroundIndexingResult(ran: false);
    }

    final discoveryService = ScreenshotDiscoveryService(
      galleryRepository: _galleryRepository,
      database: _database,
    );
    final discovery = await discoveryService.discoverAlbum(
      album.id,
      isCancelled: isTimedOut,
    );

    if (isTimedOut()) {
      return BackgroundIndexingResult(
        ran: true,
        newlyQueuedCount: discovery.newlyQueuedCount,
      );
    }

    final queueService = IndexingQueueService(
      database: _database,
      clock: _clock,
    );
    final queueResult = await queueService.processQueue(
      processor: _processor,
      batchSize: 5,
      maxItems: maxItemsPerRun,
      isCancelled: isTimedOut,
    );

    return BackgroundIndexingResult(
      ran: true,
      newlyQueuedCount: discovery.newlyQueuedCount,
      processedCount: queueResult.processedCount,
      failedCount: queueResult.failedCount,
    );
  }

  Future<ScreenshotAlbum?> _resolveTargetAlbum() async {
    final persistedId = await _database.getSetting(
      AppSettingKeys.selectedAlbumId,
    );
    final albums = await _galleryRepository.getImageAlbums();
    if (albums.isEmpty) {
      return null;
    }

    if (persistedId != null && persistedId.isNotEmpty) {
      for (final album in albums) {
        if (album.id == persistedId) {
          return album;
        }
      }
    }

    return ScreenshotAlbumFinder.findBestMatch(albums);
  }
}
