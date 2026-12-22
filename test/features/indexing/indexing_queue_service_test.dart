import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/application/indexing_queue_service.dart';
import 'package:snapseek/features/indexing/domain/indexing_models.dart';

class _FakeScreenshotProcessor implements ScreenshotProcessor {
  _FakeScreenshotProcessor({
    this.failingIds = const {},
    this.failOnceIds = const {},
  });

  final Set<String> failingIds;
  final Set<String> failOnceIds;
  final List<String> processedOrder = [];
  final Set<String> _failedOnceAlready = {};

  @override
  Future<ProcessedScreenshot> process(Screenshot screenshot) async {
    processedOrder.add(screenshot.id);

    if (failingIds.contains(screenshot.id)) {
      throw Exception('Unreadable image');
    }

    if (failOnceIds.contains(screenshot.id) &&
        !_failedOnceAlready.contains(screenshot.id)) {
      _failedOnceAlready.add(screenshot.id);
      throw Exception('Transient read error');
    }

    return ProcessedScreenshot(
      ocrText: 'OCR for ${screenshot.id}',
      labels: 'screen',
      autoCategory: 'notes',
    );
  }
}

void main() {
  late AppDatabase db;
  late IndexingQueueService queueService;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    queueService = IndexingQueueService(
      database: db,
      clock: () => DateTime.utc(2026, 12, 22, 20, 0),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('IndexingQueueService', () {
    test('processes pending rows in small batches, newest first', () async {
      await db.insertPendingScreenshotsBatch([
        (id: 'oldest', takenAt: DateTime.utc(2026, 1, 1)),
        (id: 'middle', takenAt: DateTime.utc(2026, 6, 1)),
        (id: 'newest', takenAt: DateTime.utc(2026, 12, 1)),
        (id: 'second_newest', takenAt: DateTime.utc(2026, 9, 1)),
      ]);

      final processor = _FakeScreenshotProcessor();
      final result = await queueService.processQueue(
        processor: processor,
        batchSize: 2,
      );

      expect(result.processedCount, 4);
      expect(result.failedCount, 0);
      expect(result.wasCancelled, isFalse);
      expect(processor.processedOrder, [
        'newest',
        'second_newest',
        'middle',
        'oldest',
      ]);
      expect(
        await db.getQueueCounts(),
        const QueueCounts(pending: 0, done: 4, failed: 0),
      );
    });

    test('saves after each image so an interrupted run resumes cleanly', () async {
      await db.insertPendingScreenshotsBatch([
        (id: 'a', takenAt: DateTime.utc(2026, 12, 1)),
        (id: 'b', takenAt: DateTime.utc(2026, 12, 2)),
        (id: 'c', takenAt: DateTime.utc(2026, 12, 3)),
        (id: 'd', takenAt: DateTime.utc(2026, 12, 4)),
      ]);

      final processor = _FakeScreenshotProcessor();
      var shouldCancel = false;

      // Interrupt after saving 2 images.
      final firstRun = await queueService.processQueue(
        processor: processor,
        batchSize: 2,
        isCancelled: () => shouldCancel,
        onProgress: (progress) {
          if (progress.processedInRun >= 2) {
            shouldCancel = true;
          }
        },
      );

      expect(firstRun.processedCount, 2);
      expect(firstRun.wasCancelled, isTrue);
      expect(processor.processedOrder, ['d', 'c']);
      expect(
        await db.getQueueCounts(),
        const QueueCounts(pending: 2, done: 2, failed: 0),
      );

      // Resume -> picks up only the remaining 2 pending items.
      final secondRun = await queueService.processQueue(
        processor: processor,
        batchSize: 2,
      );

      expect(secondRun.processedCount, 2);
      expect(secondRun.wasCancelled, isFalse);
      expect(processor.processedOrder, ['d', 'c', 'b', 'a']);
      expect(
        await db.getQueueCounts(),
        const QueueCounts(pending: 0, done: 4, failed: 0),
      );
    });

    test('isolates unreadable image failures and retries up to 3 times max', () async {
      await db.insertPendingScreenshotsBatch([
        (id: 'good_1', takenAt: DateTime.utc(2026, 12, 3)),
        (id: 'corrupt', takenAt: DateTime.utc(2026, 12, 2)),
        (id: 'good_2', takenAt: DateTime.utc(2026, 12, 1)),
      ]);

      final processor = _FakeScreenshotProcessor(failingIds: {'corrupt'});

      // Run 1: corrupt fails (retry_count = 1), good_1 & good_2 still succeed.
      final run1 = await queueService.processQueue(processor: processor);
      expect(run1.processedCount, 2);
      expect(run1.failedCount, 1);
      expect((await db.getScreenshotById('corrupt'))!.retryCount, 1);
      expect(
        (await db.getScreenshotById('corrupt'))!.status,
        ScreenshotStatus.failed,
      );

      // Run 2: retries corrupt (retry_count = 2).
      final run2 = await queueService.processQueue(processor: processor);
      expect(run2.failedCount, 1);
      expect((await db.getScreenshotById('corrupt'))!.retryCount, 2);

      // Run 3: retries corrupt a 3rd time (retry_count = 3).
      final run3 = await queueService.processQueue(processor: processor);
      expect(run3.failedCount, 1);
      expect((await db.getScreenshotById('corrupt'))!.retryCount, 3);

      // Run 4: max retries (3) reached -> corrupt is no longer retried.
      final run4 = await queueService.processQueue(processor: processor);
      expect(run4.processedCount, 0);
      expect(run4.failedCount, 0);
      expect((await db.getScreenshotById('corrupt'))!.retryCount, 3);
    });

    test('recovers a transient failure on the next run', () async {
      await db.insertPendingScreenshot(
        id: 'flaky',
        takenAt: DateTime.utc(2026, 12, 22),
      );

      final processor = _FakeScreenshotProcessor(failOnceIds: {'flaky'});

      final run1 = await queueService.processQueue(processor: processor);
      expect(run1.failedCount, 1);
      expect((await db.getScreenshotById('flaky'))!.retryCount, 1);

      final run2 = await queueService.processQueue(processor: processor);
      expect(run2.processedCount, 1);
      expect(run2.failedCount, 0);

      final recovered = await db.getScreenshotById('flaky');
      expect(recovered!.status, ScreenshotStatus.done);
      expect(recovered.ocrText, 'OCR for flaky');
    });

    test('respects maxItems cap for bounded background passes', () async {
      await db.insertPendingScreenshotsBatch([
        (id: 'i1', takenAt: DateTime.utc(2026, 12, 1)),
        (id: 'i2', takenAt: DateTime.utc(2026, 12, 2)),
        (id: 'i3', takenAt: DateTime.utc(2026, 12, 3)),
      ]);

      final processor = _FakeScreenshotProcessor();
      final result = await queueService.processQueue(
        processor: processor,
        maxItems: 2,
      );

      expect(result.processedCount, 2);
      expect(result.wasCancelled, isFalse);
      expect(processor.processedOrder, ['i3', 'i2']);
      expect(
        await db.getQueueCounts(),
        const QueueCounts(pending: 1, done: 2, failed: 0),
      );
    });
  });
}
