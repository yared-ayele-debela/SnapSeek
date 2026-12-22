import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:snapseek/features/indexing/domain/ocr_engine.dart';

/// On-device Latin-script OCR backed by Google ML Kit Text Recognition.
///
/// Reuses a single native [TextRecognizer] instance until [close] is called.
/// Never logs extracted OCR text.
class MlKitOcrEngine implements OcrEngine {
  TextRecognizer? _recognizer;

  TextRecognizer get _instance =>
      _recognizer ??= TextRecognizer(script: TextRecognitionScript.latin);

  @override
  Future<String> extractText(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognized = await _instance.processImage(inputImage);
    return normalizeOcrText(recognized.text);
  }

  @override
  Future<void> close() async {
    final recognizer = _recognizer;
    _recognizer = null;
    if (recognizer != null) {
      await recognizer.close();
    }
  }

  /// Normalizes line endings and trims whitespace while keeping line structure
  /// intact for downstream category heuristics and FTS5 snippets.
  static String normalizeOcrText(String rawText) {
    if (rawText.isEmpty) {
      return '';
    }
    return rawText
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
