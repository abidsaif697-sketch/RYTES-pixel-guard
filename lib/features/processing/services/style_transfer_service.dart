import 'package:flutter/material.dart';

class StylePreset {
  final String id;
  final String name;
  final List<double> matrix;
  final Color previewColor;

  StylePreset({
    required this.id,
    required this.name,
    required this.matrix,
    required this.previewColor,
  });
}

class StyleTransferService {
  static final List<StylePreset> presets = [
    StylePreset(
      id: 'vibe_retro',
      name: 'Retro 80s',
      previewColor: const Color(0xFFFF4DBC),
      matrix: [
        1.2, 0.1, 0.0, 0.0, 20, // R
        0.0, 1.0, 0.0, 0.0, 10, // G
        0.1, 0.0, 1.3, 0.0, 30, // B
        0.0, 0.0, 0.0, 1.0, 0,  // A
      ],
    ),
    StylePreset(
      id: 'vibe_cyber',
      name: 'Neon Cyber',
      previewColor: const Color(0xFF00FFF0),
      matrix: [
        0.8, 0.0, 1.0, 0.0, 0,
        0.0, 1.2, 0.5, 0.0, 20,
        0.5, 0.0, 1.5, 0.0, 40,
        0.0, 0.0, 0.0, 1.0, 0,
      ],
    ),
    StylePreset(
      id: 'vibe_dreamy',
      name: 'Dreamy Pastel',
      previewColor: const Color(0xFFFFD1DC),
      matrix: [
        1.1, 0.2, 0.2, 0.0, 10,
        0.1, 1.1, 0.1, 0.0, 10,
        0.2, 0.1, 1.2, 0.0, 20,
        0.0, 0.0, 0.0, 1.0, 0,
      ],
    ),
    StylePreset(
      id: 'vibe_bw',
      name: 'Noir Luxe',
      previewColor: const Color(0xFF333333),
      matrix: [
        0.2126, 0.7152, 0.0722, 0.0, 0,
        0.2126, 0.7152, 0.0722, 0.0, 0,
        0.2126, 0.7152, 0.0722, 0.0, 0,
        0.0,    0.0,    0.0,    1.0, 0,
      ],
    ),
    StylePreset(
      id: 'vibe_warm',
      name: 'Golden Hour',
      previewColor: const Color(0xFFFFC04A),
      matrix: [
        1.3, 0.1, 0.0, 0.0, 30,
        0.1, 1.1, 0.0, 0.0, 10,
        0.0, 0.0, 0.9, 0.0, -10,
        0.0, 0.0, 0.0, 1.0, 0,
      ],
    ),
  ];
}
