import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// --- Domain Models ---

class CollageCell {
  final String id;
  final Rect normalizedBounds; // 0.0 to 1.0
  final String? imagePath;
  final double scale;
  final Offset offset; // Pan offset within the cell
  
  CollageCell({
    required this.id,
    required this.normalizedBounds,
    this.imagePath,
    this.scale = 1.0,
    this.offset = Offset.zero,
  });

  CollageCell copyWith({
    String? imagePath,
    double? scale,
    Offset? offset,
    Rect? normalizedBounds,
  }) {
    return CollageCell(
      id: id,
      normalizedBounds: normalizedBounds ?? this.normalizedBounds,
      imagePath: imagePath ?? this.imagePath,
      scale: scale ?? this.scale,
      offset: offset ?? this.offset,
    );
  }
}

enum CollageTemplateType {
  grid2x2,
  splitVertical,
  splitHorizontal,
  threeBand,
  mix1plus2,
}

// --- Service ---

final collageServiceProvider = Provider((ref) => CollageLayoutService());

class CollageLayoutService {
  
  // SOP 2: Grid Logic (The "Template" System)
  List<CollageCell> getTemplate(CollageTemplateType type) {
    switch (type) {
      case CollageTemplateType.splitVertical:
        return [
          CollageCell(id: 'c1', normalizedBounds: const Rect.fromLTWH(0.0, 0.0, 0.5, 1.0)),
          CollageCell(id: 'c2', normalizedBounds: const Rect.fromLTWH(0.5, 0.0, 0.5, 1.0)),
        ];
      case CollageTemplateType.splitHorizontal:
        return [
          CollageCell(id: 'c1', normalizedBounds: const Rect.fromLTWH(0.0, 0.0, 1.0, 0.5)),
          CollageCell(id: 'c2', normalizedBounds: const Rect.fromLTWH(0.0, 0.5, 1.0, 0.5)),
        ];
      case CollageTemplateType.grid2x2:
        return [
          CollageCell(id: 'c1', normalizedBounds: const Rect.fromLTWH(0.0, 0.0, 0.5, 0.5)),
          CollageCell(id: 'c2', normalizedBounds: const Rect.fromLTWH(0.5, 0.0, 0.5, 0.5)),
          CollageCell(id: 'c3', normalizedBounds: const Rect.fromLTWH(0.0, 0.5, 0.5, 0.5)),
          CollageCell(id: 'c4', normalizedBounds: const Rect.fromLTWH(0.5, 0.5, 0.5, 0.5)),
        ];
      case CollageTemplateType.threeBand:
         return [
          CollageCell(id: 'c1', normalizedBounds: const Rect.fromLTWH(0.0, 0.0, 0.33, 1.0)),
          CollageCell(id: 'c2', normalizedBounds: const Rect.fromLTWH(0.33, 0.0, 0.34, 1.0)),
          CollageCell(id: 'c3', normalizedBounds: const Rect.fromLTWH(0.67, 0.0, 0.33, 1.0)),
        ];
      case CollageTemplateType.mix1plus2:
         return [
          CollageCell(id: 'c1', normalizedBounds: const Rect.fromLTWH(0.0, 0.0, 0.5, 1.0)),
          CollageCell(id: 'c2', normalizedBounds: const Rect.fromLTWH(0.5, 0.0, 0.5, 0.5)),
          CollageCell(id: 'c3', normalizedBounds: const Rect.fromLTWH(0.5, 0.5, 0.5, 0.5)),
        ];
    }
  }
}
