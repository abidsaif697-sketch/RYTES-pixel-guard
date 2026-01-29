import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:image/image.dart' as img;
import 'background_removal_service.dart';

class LocalBackgroundRemovalService implements BackgroundRemovalService {
  final selfieSegmenter = SelfieSegmenter(
    mode: SegmenterMode.single,
    enableRawSizeMask: true,
  );

  @override
  Future<String> removeBackground(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final mask = await selfieSegmenter.processImage(inputImage);

      if (mask == null) throw Exception('Segmentation mask is null');

      // 2. Decode original image to apply mask
      final imageBytes = await File(imagePath).readAsBytes();
      final originalImage = img.decodeImage(imageBytes);
      if (originalImage == null) throw Exception('Failed to decode original image');

      // 3. Process mask (ML Kit returns a mask where pixels are 0..1 for confidence)
      // We'll create a transparent PNG based on this mask.
      
      final width = originalImage.width;
      final height = originalImage.height;
      
      // Note: mask.confidences is a List<double> of length width * height
      final confidences = mask.confidences;
      
      // Create a new image with alpha
      final resultImage = img.Image(width: width, height: height, numChannels: 4);
      
      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          final confidence = confidences[y * width + x];
          final pixel = originalImage.getPixel(x, y);
          
          // Apply confidence (0..1) directly to alpha (0..255)
          final alpha = (confidence * 255).toInt();
          
          resultImage.setPixelRgba(x, y, pixel.r, pixel.g, pixel.b, alpha);
        }
      }

      // 4. Save result
      final tempDir = await getTemporaryDirectory();
      final targetPath = '${tempDir.path}/bg_removed_local_${const Uuid().v4()}.png';
      await File(targetPath).writeAsBytes(img.encodePng(resultImage));

      return targetPath;
    } catch (e) {
      throw Exception('Local Background Removal Failed: $e');
    }
  }

  void dispose() {
    selfieSegmenter.close();
  }
}
