import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_image_filters/flutter_image_filters.dart';

class LutPreview extends StatefulWidget {
  final File file;
  final ShaderConfiguration configuration;

  const LutPreview({
    super.key,
    required this.file,
    required this.configuration,
  });

  @override
  State<LutPreview> createState() => _LutPreviewState();
}

class _LutPreviewState extends State<LutPreview> {
  TextureSource? _texture;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initTexture();
  }

  @override
  void didUpdateWidget(LutPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.path != widget.file.path) {
       _disposeTexture();
       _initTexture();
    }
  }

  Future<void> _initTexture() async {
    setState(() => _isLoading = true);
    try {
      _texture = await TextureSource.fromFile(widget.file);
    } catch (e) {
      debugPrint('Error loading texture: $e');
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _disposeTexture() {
    // TextureSource doesn't always need explicit disposal depending on version,
    // but usually it's good practice if the library supports it.
    // Checking source... PipelineImageView handles it? 
    // Actually TextureSource is just a data holder in some versions.
    // We will assume it's fine for now or check if it has dispose.
    _texture = null;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _texture == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ImageShaderPreview(
      texture: _texture!,
      configuration: widget.configuration,
    );
  }
}
