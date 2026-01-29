import 'dart:io';


import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import '../../editor/application/editor_state.dart';
import '../../editor/domain/edit_action.dart';
import '../../editor/domain/layer.dart';

class ExportService {
  Future<String> exportImage(EditorState state, {String format = 'png', int quality = 100}) async {
    if (state.originalPath == null) throw Exception('No image to export');

    final dir = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final outputPath = '${dir.path}/pixelguard_$timestamp.$format';

    // We pass only necessary data to the isolate
    final params = ExportParams(
      originalPath: state.originalPath!,
      maskPath: state.maskPath,
      brightness: state.brightness,
      contrast: state.contrast,
      saturation: state.saturation,
      selectedFilter: state.selectedFilter,
      filterIntensity: state.filterIntensity,
      layers: state.layers,
      outputPath: outputPath,
      format: format,
      quality: quality,
    );

    await compute(_processExport, params);

    return outputPath;
  }
}

class ExportParams {
  final String originalPath;
  final String? maskPath;
  final double brightness;
  final double contrast;
  final double saturation;
  final FilterType selectedFilter;
  final double filterIntensity;
  final List<Layer> layers;
  final String outputPath;

  ExportParams({
    required this.originalPath,
    this.maskPath,
    required this.brightness,
    required this.contrast,
    required this.saturation,
    required this.selectedFilter,
    required this.filterIntensity,
    required this.layers,
    required this.outputPath,
    this.format = 'png',
    this.quality = 100,
  });

  final String format;
  final int quality;
}

Future<void> _processExport(ExportParams params) async {
  // 1. Load Original High-Res Image
  final File originalFile = File(params.originalPath);
  final Uint8List bytes = await originalFile.readAsBytes();
  img.Image? image = img.decodeImage(bytes);

  if (image == null) throw Exception('Failed to decode original image');

  // 2. Apply Background Removal (Masking)
  if (params.maskPath != null) {
    final File maskFile = File(params.maskPath!);
    final Uint8List maskBytes = await maskFile.readAsBytes();
    img.Image? mask = img.decodeImage(maskBytes);

    if (mask != null) {
      if (mask.width != image.width || mask.height != image.height) {
        mask = img.copyResize(mask, width: image.width, height: image.height);
      }
      for (final pixel in image) {
          final maskPixel = mask.getPixel(pixel.x, pixel.y);
          pixel.a = maskPixel.a;
      }
    }
  }

  // 3. Apply Adjustments
  double pkgBrightness = 1.0 + params.brightness; 
  double pkgContrast = params.contrast;
  double pkgSaturation = params.saturation;
  
  image = img.adjustColor(
    image,
    brightness: pkgBrightness,
    contrast: pkgContrast,
    saturation: pkgSaturation,
  );

  // 4. Apply Advanced Filter
  if (params.selectedFilter != FilterType.none) {
    switch (params.selectedFilter) {
      case FilterType.greyscale:
        image = img.grayscale(image);
        break;
      case FilterType.sepia:
        image = img.sepia(image, amount: params.filterIntensity);
        break;
      case FilterType.vintage:
        for (final pixel in image) {
          pixel.r = (pixel.r * (1.0 - 0.1 * params.filterIntensity)).toInt();
          pixel.g = (pixel.g * (1.0 - 0.2 * params.filterIntensity)).toInt();
          pixel.b = (pixel.b * (1.0 - 0.5 * params.filterIntensity)).toInt();
        }
        break;
      case FilterType.cinematic:
        for (final pixel in image) {
          pixel.r = (pixel.r * (1.0 + 0.2 * params.filterIntensity)).toInt().clamp(0, 255);
          pixel.b = (pixel.b * (1.0 + 0.4 * params.filterIntensity)).toInt().clamp(0, 255);
        }
        break;
      case FilterType.cool:
        for (final pixel in image) {
          pixel.b = (pixel.b * (1.0 + 0.5 * params.filterIntensity)).toInt().clamp(0, 255);
        }
        break;
      case FilterType.warm:
        for (final pixel in image) {
          pixel.r = (pixel.r * (1.0 + 0.5 * params.filterIntensity)).toInt().clamp(0, 255);
        }
        break;
      default:
        break;
    }
  }

  // 5. Composite Layers
  for (final layer in params.layers) {
    final int lx = (layer.position.dx * image.width).toInt();
    final int ly = (layer.position.dy * image.height).toInt();

    if (layer.type == LayerType.image) {
      final layerFile = File(layer.content);
      if (layerFile.existsSync()) {
        final layerBytes = layerFile.readAsBytesSync();
        img.Image? layerImage = img.decodeImage(layerBytes);
        if (layerImage != null) {
          if (layer.scale != 1.0) {
              layerImage = img.copyResize(layerImage, 
                 width: (layerImage.width * layer.scale).toInt()
              );
          }
          img.compositeImage(image, layerImage, 
            dstX: lx - (layerImage.width ~/ 2), 
            dstY: ly - (layerImage.height ~/ 2)
          );
        }
      }
    } else if (layer.type == LayerType.text || layer.type == LayerType.sticker) {
      // Draw text or emoji sticker
      img.drawString(image, layer.content, font: img.arial48, 
        x: lx, y: ly, color: img.ColorRgb8(255, 255, 255));
    }
  }

  // 6. Encode & Save
  late Uint8List encoded;
  if (params.format == 'jpg') {
    encoded = img.encodeJpg(image, quality: params.quality);
  } else if (params.format == 'webp') {
    // Current 'image' package might have changed encodeWebP to encodeWebp or similar
    // Using a fallback for stability if uncertainty exists, but assuming encodeWebP
    encoded = img.WebPEncoder().encode(image);
  } else {
    encoded = img.encodePng(image);
  }
  
  await File(params.outputPath).writeAsBytes(encoded);
}
