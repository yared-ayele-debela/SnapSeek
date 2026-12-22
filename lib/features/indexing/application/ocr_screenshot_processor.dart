import 'dart:io';

import 'package:snapseek/core/database/app_database.dart';
import 'package:snapseek/features/categories/domain/screenshot_categorizer.dart';
import 'package:snapseek/features/indexing/data/mlkit_image_labeling_engine.dart';
import 'package:snapseek/features/indexing/domain/image_labeling_engine.dart';
import 'package:snapseek/features/indexing/domain/indexing_models.dart';
import 'package:snapseek/features/indexing/domain/ocr_engine.dart';
import 'package:snapseek/features/screenshots/domain/gallery_repository.dart';

/// Thrown when a queued screenshot file is missing or cannot be read.
/// Never includes OCR text or sensitive content in its message.
class ScreenshotFileUnreadableException implements Exception {
  const ScreenshotFileUnreadableException(this.assetId);

  final String assetId;

  @override
  String toString() => 'ScreenshotFileUnreadableException(assetId: $assetId)';
}

/// Processes a single queued screenshot using on-device OCR, plus on-device
/// image labeling when the extracted text is sparse ([lowTextCharThreshold]).
/// (Automatic category classification rules are added in Step 7.)
class OcrScreenshotProcessor implements ScreenshotProcessor {
  OcrScreenshotProcessor({
    required GalleryRepository galleryRepository,
    required OcrEngine ocrEngine,
    required ImageLabelingEngine imageLabelingEngine,
    this.lowTextCharThreshold = defaultLowTextCharThreshold,
  }) : _galleryRepository = galleryRepository,
       _ocrEngine = ocrEngine,
       _imageLabelingEngine = imageLabelingEngine;

  /// Screenshots with fewer non-whitespace OCR characters than this threshold
  /// are also analyzed by [ImageLabelingEngine].
  static const int defaultLowTextCharThreshold = 25;

  final GalleryRepository _galleryRepository;
  final OcrEngine _ocrEngine;
  final ImageLabelingEngine _imageLabelingEngine;
  final int lowTextCharThreshold;

  /// Returns `true` when [ocrText] has fewer than [threshold] non-whitespace
  /// characters.
  static bool isLowText(
    String ocrText, {
    int threshold = defaultLowTextCharThreshold,
  }) {
    final compactLength = ocrText.replaceAll(RegExp(r'\s+'), '').length;
    return compactLength < threshold;
  }

  @override
  Future<ProcessedScreenshot> process(Screenshot screenshot) async {
    final file = await _galleryRepository.resolveImageFile(screenshot.id);
    if (file == null || !file.existsSync()) {
      throw ScreenshotFileUnreadableException(screenshot.id);
    }

    try {
      final ocrText = await _ocrEngine.extractText(file.path);

      var normalizedLabels = const <String>[];
      if (isLowText(ocrText, threshold: lowTextCharThreshold)) {
        try {
          final detectedLabels = await _imageLabelingEngine.extractLabels(
            file.path,
          );
          normalizedLabels = MlKitImageLabelingEngine.normalizeLabels(
            detectedLabels,
          );
        } catch (_) {
          // Image labeling is a secondary enrichment for low-text screenshots;
          // degrade gracefully so OCR output is still preserved.
          normalizedLabels = const <String>[];
        }
      }

      final category = ScreenshotCategorizer.classify(
        ocrText: ocrText,
        labels: normalizedLabels,
      );

      return ProcessedScreenshot(
        ocrText: ocrText,
        labels: normalizedLabels.join(', '),
        autoCategory: category.dbValue,
      );
    } finally {
      // On iOS, photo_manager creates a temporary copy inside the app sandbox.
      // Never delete on Android where `entity.file` points to the real gallery file.
      if (Platform.isIOS) {
        try {
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {
          // Best-effort temp cache cleanup on iOS.
        }
      }
    }
  }
}
