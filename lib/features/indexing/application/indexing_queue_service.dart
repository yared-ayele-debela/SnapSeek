import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/domain/indexing_models.dart';

/// Processes queued screenshots in small batches, newest first.
///
/// Key guarantees:
/// - Saves to Drift immediately after each image so interrupted runs resume.
/// - Catches per-image errors so one unreadable file never halts the queue.
/// - Retries failed items up to [maxRetries] times across runs without
///   re-trying the same failing image in a tight loop within a single run.
/// - Never logs OCR text.
class IndexingQueueService {
  IndexingQueueService({
    required AppDatabase database,
    DateTime Function()? clock,
  }) : _database = database,
       _clock = clock ?? DateTime.now;

  static const int defaultBatchSize = 10;
  static const int maxRetries = 3;

  final AppDatabase _database;
  final DateTime Function() _clock;

  Future<QueueRunResult> processQueue({
    required ScreenshotProcessor processor,
    int batchSize = defaultBatchSize,
    int? maxItems,
    bool Function()? isCancelled,
    void Function(QueueRunProgress progress)? onProgress,
  }) async {
    var processedCount = 0;
    var failedCount = 0;
    var wasCancelled = false;
    final attemptedInRun = <String>{};

    bool reachedLimit() =>
        maxItems != null && (processedCount + failedCount) >= maxItems;

    while (true) {
      if (isCancelled?.call() ?? false) {
        wasCancelled = true;
        break;
      }
      if (reachedLimit()) {
        break;
      }

      final remainingBudget = maxItems == null
          ? batchSize
          : (maxItems - (processedCount + failedCount)).clamp(1, batchSize);

      // First drain `pending` items newest first; once drained, retry failed
      // items from earlier runs that still have retries left.
      var batch = await _database.fetchPendingBatch(
        limit: remainingBudget,
        excludeIds: attemptedInRun,
      );

      if (batch.isEmpty) {
        batch = await _database.fetchRetryableFailedBatch(
          maxRetries: maxRetries,
          limit: remainingBudget,
          excludeIds: attemptedInRun,
        );
      }

      if (batch.isEmpty) {
        break;
      }

      for (final item in batch) {
        if (isCancelled?.call() ?? false) {
          wasCancelled = true;
          break;
        }
        if (reachedLimit()) {
          break;
        }

        attemptedInRun.add(item.id);

        try {
          final result = await processor.process(item);
          await _database.saveIndexedContent(
            id: item.id,
            ocrText: result.ocrText,
            labels: result.labels,
            autoCategory: result.autoCategory,
            indexedAt: _clock(),
          );
          processedCount++;
        } catch (_) {
          // One unreadable image must never stop the queue.
          // Never log OCR text or image contents here.
          await _database.recordIndexingFailure(item.id);
          failedCount++;
        }

        onProgress?.call(
          QueueRunProgress(
            processedInRun: processedCount,
            failedInRun: failedCount,
            currentAssetId: item.id,
          ),
        );
      }

      if (wasCancelled) {
        break;
      }

      // Yield briefly between batches so foreground UI scrolling stays smooth.
      await Future<void>.delayed(Duration.zero);
    }

    // Merge FTS5 index segments after larger runs to keep search snappy.
    if (processedCount >= 50) {
      try {
        await _database.optimizeFtsIndex();
      } catch (_) {
        // Best-effort maintenance.
      }
    }

    return QueueRunResult(
      processedCount: processedCount,
      failedCount: failedCount,
      wasCancelled: wasCancelled,
    );
  }
}
