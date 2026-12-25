import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/indexing/application/indexing_queue_service.dart';
import 'package:snapseek/features/indexing/application/ocr_screenshot_processor.dart';
import 'package:snapseek/features/indexing/data/mlkit_image_labeling_engine.dart';
import 'package:snapseek/features/indexing/data/mlkit_ocr_engine.dart';
import 'package:snapseek/features/indexing/domain/image_labeling_engine.dart';
import 'package:snapseek/features/indexing/domain/ocr_engine.dart';
import 'package:snapseek/features/screenshots/domain/gallery_models.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

class _StubGalleryRepository implements GalleryRepository {
  _StubGalleryRepository(this.filesById);

  final Map<String, File?> filesById;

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
      null;

  @override
  Future<File?> resolveImageFile(String assetId) async => filesById[assetId];

  @override
  Future<bool> deleteAsset(String assetId) async => true;

  @override
  Future<Set<String>> deleteAssets(Iterable<String> assetIds) async =>
      assetIds.toSet();

  @override
  Future<bool> assetExists(String assetId) async => true;
}

class _FakeOcrEngine implements OcrEngine {
  _FakeOcrEngine({
    required this.textByPath,
    this.failingPaths = const {},
  });

  final Map<String, String> textByPath;
  final Set<String> failingPaths;
  bool closed = false;

  @override
  Future<String> extractText(String imagePath) async {
    if (failingPaths.contains(imagePath)) {
      throw Exception('ML Kit decode error');
    }
    return MlKitOcrEngine.normalizeOcrText(textByPath[imagePath] ?? '');
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

class _FakeImageLabelingEngine implements ImageLabelingEngine {
  _FakeImageLabelingEngine({
    this.labelsByPath = const {},
    this.failingPaths = const {},
  });

  final Map<String, List<String>> labelsByPath;
  final Set<String> failingPaths;
  final List<String> labeledPaths = [];
  bool closed = false;

  @override
  Future<List<String>> extractLabels(String imagePath) async {
    labeledPaths.add(imagePath);
    if (failingPaths.contains(imagePath)) {
      throw Exception('ML Kit labeling failure');
    }
    return labelsByPath[imagePath] ?? const [];
  }

  @override
  Future<void> close() async {
    closed = true;
  }
}

void main() {
  late Directory tempDir;
  late AppDatabase db;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('snapseek_ocr_test_');
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('normalizeOcrText cleans line endings and collapses excess blank lines', () {
    expect(
      MlKitOcrEngine.normalizeOcrText('  Line 1\r\n\r\n\r\nLine 2\rLine 3  '),
      'Line 1\n\nLine 2\nLine 3',
    );
    expect(MlKitOcrEngine.normalizeOcrText('   \n  '), '');
  });

  test('normalizeLabels trims, deduplicates case-insensitively, and caps count', () {
    expect(
      MlKitImageLabelingEngine.normalizeLabels(
        [' Food ', 'food', '', 'Pizza', 'Tableware', 'Plate'],
        maxCount: 3,
      ),
      ['Food', 'Pizza', 'Tableware'],
    );
  });

  test('isLowText counts only non-whitespace characters', () {
    expect(OcrScreenshotProcessor.isLowText(''), isTrue);
    expect(OcrScreenshotProcessor.isLowText('   EUR 49.99   '), isTrue);
    expect(
      OcrScreenshotProcessor.isLowText('This screenshot has plenty of text.'),
      isFalse,
    );
  });

  test('runs OCR + low-text image labeling and indexes both into FTS5', () async {
    final textHeavyFile = await File('${tempDir.path}/s1.png').writeAsBytes([1]);
    final badFile = await File('${tempDir.path}/s2.png').writeAsBytes([2]);
    final lowTextFile = await File('${tempDir.path}/s3.png').writeAsBytes([3]);
    final labelFailFile = await File('${tempDir.path}/s4.png').writeAsBytes([4]);

    await db.insertPendingScreenshotsBatch([
      (id: 's1', takenAt: DateTime.utc(2026, 12, 22, 10, 0)),
      (id: 's2', takenAt: DateTime.utc(2026, 12, 22, 11, 0)),
      (id: 's3', takenAt: DateTime.utc(2026, 12, 22, 12, 0)),
      (id: 's4', takenAt: DateTime.utc(2026, 12, 22, 12, 30)),
      (id: 'missing', takenAt: DateTime.utc(2026, 12, 22, 13, 0)),
    ]);

    final gallery = _StubGalleryRepository({
      's1': textHeavyFile,
      's2': badFile,
      's3': lowTextFile,
      's4': labelFailFile,
      'missing': null,
    });
    final ocrEngine = _FakeOcrEngine(
      textByPath: {
        // >= 25 non-whitespace chars -> image labeling MUST be skipped.
        textHeavyFile.path: 'TOTALE EUR 18.40\r\nCaffè Roma · Via Nazionale 12',
        // < 25 non-whitespace chars -> image labeling MUST run.
        lowTextFile.path: '€ 89',
        // < 25 non-whitespace chars -> labeling fails, OCR still preserved.
        labelFailFile.path: 'PIN 1234',
      },
      failingPaths: {badFile.path},
    );
    final labelingEngine = _FakeImageLabelingEngine(
      labelsByPath: {
        lowTextFile.path: ['Shoe', 'Footwear', 'shoe', 'Sneaker'],
      },
      failingPaths: {labelFailFile.path},
    );

    final processor = OcrScreenshotProcessor(
      galleryRepository: gallery,
      ocrEngine: ocrEngine,
      imageLabelingEngine: labelingEngine,
    );
    final queueService = IndexingQueueService(
      database: db,
      clock: () => DateTime.utc(2026, 12, 22, 14, 0),
    );

    final result = await queueService.processQueue(processor: processor);

    expect(result.processedCount, 3);
    expect(result.failedCount, 2);
    expect(
      await db.getQueueCounts(),
      const QueueCounts(pending: 0, done: 3, failed: 2),
    );

    // Image labeling skipped for text-heavy s1, executed only for s3 & s4.
    expect(labelingEngine.labeledPaths, isNot(contains(textHeavyFile.path)));
    expect(labelingEngine.labeledPaths, contains(lowTextFile.path));
    expect(labelingEngine.labeledPaths, contains(labelFailFile.path));

    // Low-text screenshot saved deduplicated labels, auto-categorized as
    // products, and is searchable via FTS5.
    final s3Row = await db.getScreenshotById('s3');
    expect(s3Row!.labels, 'Shoe, Footwear, Sneaker');
    expect(s3Row.category, 'products');
    expect((await db.search('sneak')).map((r) => r.s.id), ['s3']);

    // Text-heavy screenshot has OCR searchable, auto-categorized as receipts,
    // and empty labels.
    final s1Row = await db.getScreenshotById('s1');
    expect(s1Row!.labels, '');
    expect(s1Row.category, 'receipts');
    expect((await db.search('caffe')).map((r) => r.s.id), ['s1']);

    // Labeling error on s4 degraded gracefully without losing OCR text and
    // still auto-categorized as codes_and_passwords.
    final s4Row = await db.getScreenshotById('s4');
    expect(s4Row!.status, ScreenshotStatus.done);
    expect(s4Row.ocrText, 'PIN 1234');
    expect(s4Row.labels, '');
    expect(s4Row.category, 'codes_and_passwords');

    // Failed screenshots have retry_count incremented to 1.
    expect((await db.getScreenshotById('s2'))!.retryCount, 1);
    expect((await db.getScreenshotById('missing'))!.retryCount, 1);
  });
}
