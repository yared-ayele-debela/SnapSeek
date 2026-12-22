/// Abstraction over on-device OCR (`MlKitOcrEngine` in production,
/// fake implementation in tests).
abstract class OcrEngine {
  /// Extracts text from the image stored at [imagePath].
  Future<String> extractText(String imagePath);

  /// Releases underlying native OCR resources.
  Future<void> close();
}
