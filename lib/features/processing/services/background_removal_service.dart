import 'dart:async';

abstract class BackgroundRemovalService {
  /// Takes an image path and returns the path to the resulting mask (grayscale PNG).
  Future<String> removeBackground(String imagePath);
}
