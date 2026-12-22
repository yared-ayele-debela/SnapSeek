/// Abstraction over on-device image labeling (`MlKitImageLabelingEngine` in
/// production, fake implementation in tests).
abstract class ImageLabelingEngine {
  /// Returns detected semantic labels for the image at [imagePath].
  Future<List<String>> extractLabels(String imagePath);

  /// Releases underlying native ML Kit resources.
  Future<void> close();
}
