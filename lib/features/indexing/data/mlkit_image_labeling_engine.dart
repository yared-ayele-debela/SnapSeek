import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';
import 'package:snapseek/features/indexing/domain/image_labeling_engine.dart';

/// On-device image labeling backed by Google ML Kit's bundled base model.
///
/// Reuses a single native [ImageLabeler] instance until [close] is called.
class MlKitImageLabelingEngine implements ImageLabelingEngine {
  MlKitImageLabelingEngine({
    this.confidenceThreshold = 0.6,
    this.maxLabels = 8,
  });

  final double confidenceThreshold;
  final int maxLabels;

  ImageLabeler? _labeler;

  ImageLabeler get _instance => _labeler ??= ImageLabeler(
    options: ImageLabelerOptions(confidenceThreshold: confidenceThreshold),
  );

  @override
  Future<List<String>> extractLabels(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final detected = await _instance.processImage(inputImage);

    final sorted = [...detected]
      ..sort((a, b) => b.confidence.compareTo(a.confidence));

    return normalizeLabels(
      sorted.map((item) => item.label),
      maxCount: maxLabels,
    );
  }

  @override
  Future<void> close() async {
    final labeler = _labeler;
    _labeler = null;
    if (labeler != null) {
      await labeler.close();
    }
  }

  /// Trims, deduplicates (case-insensitively), and caps detected label strings.
  static List<String> normalizeLabels(
    Iterable<String> rawLabels, {
    int maxCount = 8,
  }) {
    final seen = <String>{};
    final result = <String>[];

    for (final raw in rawLabels) {
      final cleaned = raw.trim();
      if (cleaned.isEmpty) {
        continue;
      }
      final key = cleaned.toLowerCase();
      if (seen.add(key)) {
        result.add(cleaned);
        if (result.length >= maxCount) {
          break;
        }
      }
    }

    return result;
  }
}
