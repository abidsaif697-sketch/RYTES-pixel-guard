import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/collage_service.dart';

class CollageState {
  final List<CollageCell> cells;
  final double padding;
  final double cornerRadius;
  final Color backgroundColor;
  final Color borderColor;
  final CollageTemplateType activeTemplate;

  CollageState({
    required this.cells,
    this.padding = 0.0,
    this.cornerRadius = 0.0,
    this.backgroundColor = Colors.white,
    this.borderColor = const Color(0xFF0068FF), // Teal Accent
    this.activeTemplate = CollageTemplateType.grid2x2,
  });

  CollageState copyWith({
    List<CollageCell>? cells,
    double? padding,
    double? cornerRadius,
    Color? backgroundColor,
    Color? borderColor,
    CollageTemplateType? activeTemplate,
  }) {
    return CollageState(
      cells: cells ?? this.cells,
      padding: padding ?? this.padding,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      borderColor: borderColor ?? this.borderColor,
      activeTemplate: activeTemplate ?? this.activeTemplate,
    );
  }
}

class CollageController extends StateNotifier<CollageState> {
  final CollageLayoutService _service;

  CollageController(this._service) : super(CollageState(cells: [])) {
    // Initialize with default standard
    applyTemplate(CollageTemplateType.grid2x2); 
  }

  void applyTemplate(CollageTemplateType type) {
    final newLayout = _service.getTemplate(type);
    
    // Logic: Try to preserve existing images if we are switching templates
    List<CollageCell> updatedCells = [];
    int imageIndex = 0;
    final existingImages = state.cells.map((c) => c.imagePath).where((p) => p != null).toList();

    for (var cell in newLayout) {
      String? path;
      if (imageIndex < existingImages.length) {
        path = existingImages[imageIndex];
        imageIndex++;
      }
      updatedCells.add(cell.copyWith(imagePath: path));
    }

    state = state.copyWith(
      activeTemplate: type,
      cells: updatedCells,
    );
  }

  void updateCellImage(String id, String path) {
    state = state.copyWith(
      cells: state.cells.map((c) => c.id == id ? c.copyWith(imagePath: path) : c).toList(),
    );
  }

  void updateCellTransform(String id, {double? scale, Offset? offset}) {
    state = state.copyWith(
      cells: state.cells.map((c) => c.id == id ? c.copyWith(scale: scale, offset: offset) : c).toList(),
    );
  }
  
  void swapCells(String id1, String id2) {
    final cell1Index = state.cells.indexWhere((c) => c.id == id1);
    final cell2Index = state.cells.indexWhere((c) => c.id == id2);
    
    if (cell1Index == -1 || cell2Index == -1) return;
    
    // Swap paths only (keep layout)
    final path1 = state.cells[cell1Index].imagePath;
    final path2 = state.cells[cell2Index].imagePath;
    
    List<CollageCell> newCells = List.from(state.cells);
    newCells[cell1Index] = newCells[cell1Index].copyWith(imagePath: path2, scale: 1.0, offset: Offset.zero);
    newCells[cell2Index] = newCells[cell2Index].copyWith(imagePath: path1, scale: 1.0, offset: Offset.zero);
    
    state = state.copyWith(cells: newCells);
  }

  void updatePadding(double val) => state = state.copyWith(padding: val);
  void updateCornerRadius(double val) => state = state.copyWith(cornerRadius: val);
}

final collageControllerProvider = StateNotifierProvider<CollageController, CollageState>((ref) {
  return CollageController(ref.watch(collageServiceProvider));
});
