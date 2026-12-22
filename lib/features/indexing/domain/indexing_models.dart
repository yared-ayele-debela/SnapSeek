import 'package:flutter/foundation.dart';
import 'package:snapseek/core/database/app_database.dart';

/// Result of scanning a gallery album and queuing unknown asset IDs.
@immutable
class DiscoveryResult {
  const DiscoveryResult({
    required this.scannedCount,
    required this.newlyQueuedCount,
    this.discoveredAssetIds = const {},
    this.completed = true,
  });

  final int scannedCount;
  final int newlyQueuedCount;
  final Set<String> discoveredAssetIds;
  final bool completed;
}

/// Result of checking for deleted screenshots and removing stale DB rows.
@immutable
class CleanupResult {
  const CleanupResult({
    required this.removedCount,
    this.skipped = false,
  });

  final int removedCount;
  final bool skipped;
}

/// Output produced by an image processor (OCR + labels + category in Steps 5–7).
@immutable
class ProcessedScreenshot {
  const ProcessedScreenshot({
    required this.ocrText,
    required this.labels,
    required this.autoCategory,
  });

  final String ocrText;
  final String labels;
  final String autoCategory;
}

/// Pluggable processor called by [IndexingQueueService] for each queued image.
abstract class ScreenshotProcessor {
  Future<ProcessedScreenshot> process(Screenshot screenshot);
}

/// Live progress emitted while processing queued screenshots.
@immutable
class QueueRunProgress {
  const QueueRunProgress({
    required this.processedInRun,
    required this.failedInRun,
    required this.currentAssetId,
  });

  final int processedInRun;
  final int failedInRun;
  final String currentAssetId;
}

/// Final summary returned when a queue processing pass finishes or stops.
@immutable
class QueueRunResult {
  const QueueRunResult({
    required this.processedCount,
    required this.failedCount,
    required this.wasCancelled,
  });

  final int processedCount;
  final int failedCount;
  final bool wasCancelled;
}
