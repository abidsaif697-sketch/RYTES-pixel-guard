import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class ImageProcessingService {
  const ImageProcessingService();
  Future<String> createProxyImage(String path) async {
    // 1. Decode the image
    // Note: decodeImage will handle various formats (JPG, PNG, WebP)
    final file = File(path);
    final bytes = await file.readAsBytes();
    final image = img.decodeImage(bytes);

    if (image == null) {
      throw Exception('Failed to decode image');
    }

    // 2. Resize if too large (e.g. > 1080p width)
    // Keeping aspect ratio.
    img.Image resized;
    if (image.width > 1920) {
      resized = img.copyResize(image, width: 1920);
    } else {
      resized = image;
    }

    // 3. Save to temp directory as PNG (or JPG for speed? PNG for lossless editing loop)
    // The SOP mentions "Proxy" to keep editor snappy.
    // We'll use JPG for the proxy to save memory/disk speed if it's just for preview, 
    // but PNG is safer for transparency. Let's stick to PNG for now or JPG if no alpha.
    // If background removal happens later, we need Alpha. 
    // But this valid input image might be a JPG.
    
    final tempDir = await getTemporaryDirectory();
    final fileName = '${const Uuid().v4()}.png';
    final targetPath = '${tempDir.path}/$fileName';

    // Encode to PNG
    final encoded = img.encodePng(resized);
    await File(targetPath).writeAsBytes(encoded);

    return targetPath;
  }
}
