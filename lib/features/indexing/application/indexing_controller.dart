import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/application/deleted_screenshots_cleanup_service.dart';
import 'package:snapseek/features/indexing/application/indexing_queue_service.dart';
import 'package:snapseek/features/indexing/application/ocr_screenshot_processor.dart';
import 'package:snapseek/features/indexing/application/screenshot_discovery_service.dart';
import 'package:snapseek/features/indexing/data/mlkit_image_labeling_engine.dart';
import 'package:snapseek/features/indexing/data/mlkit_ocr_engine.dart';
import 'package:snapseek/features/indexing/data/workmanager_background_scheduler.dart';
import 'package:snapseek/features/indexing/domain/image_labeling_engine.dart';
import 'package:snapseek/features/indexing/domain/indexing_models.dart';
import 'package:snapseek/features/indexing/domain/ocr_engine.dart';
import 'package:snapseek/features/screenshots/application/screenshots_controller.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';

final ocrEngineProvider = Provider<OcrEngine>((ref) {
  final engine = MlKitOcrEngine();
  ref.onDispose(engine.close);
  return engine;
});

final imageLabelingEngineProvider = Provider<ImageLabelingEngine>((ref) {
  final engine = MlKitImageLabelingEngine();
  ref.onDispose(engine.close);
  return engine;
});

final screenshotProcessorProvider = Provider<ScreenshotProcessor>((ref) {
  return OcrScreenshotProcessor(
    galleryRepository: ref.watch(galleryRepositoryProvider),
    ocrEngine: ref.watch(ocrEngineProvider),
    imageLabelingEngine: ref.watch(imageLabelingEngineProvider),
  );
});

final screenshotDiscoveryServiceProvider = Provider<ScreenshotDiscoveryService>(
  (ref) {
    return ScreenshotDiscoveryService(
      galleryRepository: ref.watch(galleryRepositoryProvider),
      database: ref.watch(appDatabaseProvider),
    );
  },
);

final indexingQueueServiceProvider = Provider<IndexingQueueService>((ref) {
  return IndexingQueueService(
    database: ref.watch(appDatabaseProvider),
  );
});

final deletedScreenshotsCleanupServiceProvider =
    Provider<DeletedScreenshotsCleanupService>((ref) {
      return DeletedScreenshotsCleanupService(
        database: ref.watch(appDatabaseProvider),
        galleryRepository: ref.watch(galleryRepositoryProvider),
      );
    });

final backgroundIndexingSchedulerProvider =
    Provider<BackgroundIndexingScheduler>((ref) {
      return WorkmanagerBackgroundScheduler();
    });

/// Streams live pending / done / failed counts from Drift.
final queueCountsProvider = StreamProvider<QueueCounts>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.watchQueueCounts();
});

enum IndexingPhase {
  idle,
  discovering,
  indexing,
  paused,
}

@immutable
class IndexingUiState {
  const IndexingUiState({
    this.phase = IndexingPhase.idle,
    this.lastDiscoveryResult,
    this.lastCleanupResult,
    this.lastQueueResult,
    this.lastAlbumId,
    this.errorMessage,
  });

  final IndexingPhase phase;
  final DiscoveryResult? lastDiscoveryResult;
  final CleanupResult? lastCleanupResult;
  final QueueRunResult? lastQueueResult;
  final String? lastAlbumId;
  final String? errorMessage;

  bool get isBusy =>
      phase == IndexingPhase.discovering || phase == IndexingPhase.indexing;

  bool get isPaused => phase == IndexingPhase.paused;

  IndexingUiState copyWith({
    IndexingPhase? phase,
    DiscoveryResult? lastDiscoveryResult,
    CleanupResult? lastCleanupResult,
    QueueRunResult? lastQueueResult,
    String? lastAlbumId,
    String? errorMessage,
    bool clearError = false,
  }) {
    return IndexingUiState(
      phase: phase ?? this.phase,
      lastDiscoveryResult: lastDiscoveryResult ?? this.lastDiscoveryResult,
      lastCleanupResult: lastCleanupResult ?? this.lastCleanupResult,
      lastQueueResult: lastQueueResult ?? this.lastQueueResult,
      lastAlbumId: lastAlbumId ?? this.lastAlbumId,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final indexingControllerProvider =
    NotifierProvider<IndexingController, IndexingUiState>(
      IndexingController.new,
    );

/// Coordinates foreground screenshot discovery and on-device OCR indexing.
class IndexingController extends Notifier<IndexingUiState> {
  bool _running = false;
  bool _pauseRequested = false;
  bool _periodicScheduled = false;

  @override
  IndexingUiState build() {
    ref.listen<AsyncValue<ScreenshotsState>>(
      screenshotsControllerProvider,
      (previous, next) {
        final nextState = next.value;
        final prevState = previous?.value;
        final nextAlbum = nextState?.selectedAlbum;
        final prevAlbum = prevState?.selectedAlbum;
        if (nextAlbum != null &&
            (nextAlbum.id != prevAlbum?.id ||
                nextAlbum.assetCount != prevAlbum?.assetCount ||
                nextState?.accessStatus != prevState?.accessStatus ||
                nextState?.refreshToken != prevState?.refreshToken)) {
          Future.microtask(() {
            if (ref.mounted) {
              runForAlbum(
                nextAlbum.id,
                accessStatus: nextState?.accessStatus,
              );
            }
          });
        }
      },
      fireImmediately: true,
    );

    return const IndexingUiState();
  }

  /// Discovers new screenshots in [albumId], cleans up deleted rows (ONLY
  /// when [accessStatus] is [GalleryAccessStatus.granted]), and then runs OCR
  /// over all queued and retryable rows in small batches, newest first.
  Future<void> runForAlbum(
    String albumId, {
    GalleryAccessStatus? accessStatus,
  }) async {
    if (_running) {
      return;
    }

    _running = true;
    _pauseRequested = false;
    if (!_periodicScheduled) {
      _periodicScheduled = true;
      _schedulePeriodicBestEffort();
    }
    state = state.copyWith(
      phase: IndexingPhase.discovering,
      lastAlbumId: albumId,
      clearError: true,
    );

    try {
      final discoveryService = ref.read(screenshotDiscoveryServiceProvider);
      final discoveryResult = await discoveryService.discoverAlbum(
        albumId,
        isCancelled: () => !ref.mounted || _pauseRequested,
      );

      if (!ref.mounted) {
        return;
      }

      if (_pauseRequested) {
        state = state.copyWith(
          phase: IndexingPhase.paused,
          lastDiscoveryResult: discoveryResult,
        );
        return;
      }

      final effectiveStatus =
          accessStatus ??
          ref.read(screenshotsControllerProvider).value?.accessStatus ??
          GalleryAccessStatus.denied;

      final cleanupService = ref.read(deletedScreenshotsCleanupServiceProvider);
      final cleanupResult = await cleanupService.cleanupDeletedScreenshots(
        accessStatus: effectiveStatus,
        activeAlbumAssetIds: discoveryResult.discoveredAssetIds,
        discoveryCompleted: discoveryResult.completed,
        isCancelled: () => !ref.mounted || _pauseRequested,
      );

      if (!ref.mounted) {
        return;
      }

      state = state.copyWith(
        phase: IndexingPhase.indexing,
        lastDiscoveryResult: discoveryResult,
        lastCleanupResult: cleanupResult,
      );

      final queueService = ref.read(indexingQueueServiceProvider);
      final processor = ref.read(screenshotProcessorProvider);
      final queueResult = await queueService.processQueue(
        processor: processor,
        isCancelled: () => !ref.mounted || _pauseRequested,
      );

      if (!ref.mounted) {
        return;
      }

      state = state.copyWith(
        phase: _pauseRequested ? IndexingPhase.paused : IndexingPhase.idle,
        lastQueueResult: queueResult,
      );
    } catch (_) {
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(
        phase: IndexingPhase.idle,
        errorMessage: 'Indexing interrupted. Pull to refresh to resume.',
      );
    } finally {
      _running = false;
    }
  }

  /// Requests a cooperative pause after the current image finishes saving.
  void pause() {
    if (!_running) {
      return;
    }
    _pauseRequested = true;
  }

  /// Resumes processing the queue (and retries any retryable failed items).
  Future<void> resumeOrRetry() async {
    final albumId =
        state.lastAlbumId ??
        ref.read(screenshotsControllerProvider).value?.selectedAlbum?.id;
    if (albumId != null) {
      await runForAlbum(albumId);
    }
  }

  /// Marks all indexed screenshots as `pending` (preserving manual categories,
  /// notes, pins, and archive flags) and starts a fresh foreground indexing run.
  Future<void> reindexAll() async {
    pause();
    await _waitUntilIdle();
    if (!ref.mounted) {
      return;
    }

    await ref.read(appDatabaseProvider).resetAllForReindex();
    if (!ref.mounted) {
      return;
    }

    final albumId =
        state.lastAlbumId ??
        ref.read(screenshotsControllerProvider).value?.selectedAlbum?.id;
    if (albumId != null) {
      await runForAlbum(albumId);
    }
  }

  /// Resets all failed screenshots (even those at 3 retries) back to `pending`
  /// and runs indexing again.
  Future<void> retryAllFailed() async {
    pause();
    await _waitUntilIdle();
    if (!ref.mounted) {
      return;
    }

    final resetCount = await ref.read(appDatabaseProvider).resetFailedForRetry();
    if (!ref.mounted || resetCount == 0) {
      return;
    }

    final albumId =
        state.lastAlbumId ??
        ref.read(screenshotsControllerProvider).value?.selectedAlbum?.id;
    if (albumId != null) {
      await runForAlbum(albumId);
    }
  }

  /// Clears SnapSeek's local database index without deleting any image files
  /// on the device.
  Future<void> clearIndex() async {
    pause();
    await _waitUntilIdle();
    if (!ref.mounted) {
      return;
    }

    try {
      await ref.read(backgroundIndexingSchedulerProvider).cancelAll();
    } catch (_) {
      // Best-effort cancellation.
    }

    await ref.read(appDatabaseProvider).clearScreenshotIndex();
    if (!ref.mounted) {
      return;
    }

    _periodicScheduled = false;
    state = IndexingUiState(
      phase: IndexingPhase.idle,
      lastAlbumId: state.lastAlbumId,
    );
  }

  Future<void> _waitUntilIdle() async {
    var attempts = 0;
    while (_running && attempts < 100) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
      attempts++;
    }
  }

  /// Schedules a best-effort one-off WorkManager catch-up task when the app
  /// moves to the background with remaining `pending` screenshots.
  Future<void> scheduleBackgroundCatchUpIfPending() async {
    try {
      final counts = await ref.read(appDatabaseProvider).getQueueCounts();
      if (counts.pending > 0) {
        await ref
            .read(backgroundIndexingSchedulerProvider)
            .scheduleCatchUpIndexing();
      }
    } catch (_) {
      // Best-effort extra; never disrupt app lifecycle transitions.
    }
  }

  void _schedulePeriodicBestEffort() {
    ref
        .read(backgroundIndexingSchedulerProvider)
        .schedulePeriodicIndexing()
        .catchError((_) {});
  }
}
