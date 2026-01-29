import 'dart:ui';
import '../domain/edit_action.dart';
import '../domain/layer.dart';

enum EditorStatus { initial, loading, success, error }

class EditorState {
  final EditorStatus status;
  final String? originalPath;
  final String? previewPath;
  final String? maskPath;
  final String? errorMessage;
  final bool isProcessing;
  final String? projectId;

  // Edit History
  final List<EditAction> history;
  final int historyIndex; // Points to the current state in history

  // Current Values (Derived from history for UI convenience, or managed separately if we want "live" updates before commit)
  // For simplicity, let's track "current values" derived from the stack + current slider interaction.
  final double brightness;
  final double contrast;
  final double saturation;

  final FilterType selectedFilter;
  final double filterIntensity;

  // Layers
  final List<Layer> layers;
  final String? selectedLayerId;

  // Background
  final String? backgroundImagePath;
  final int? backgroundColor; // ARGB int

  // Eraser / Object Removal
  final List<Offset?> eraserPoints; // Nulls for line breaks
  final bool isEraserActive;
  final double eraserSize;

  // Scissors / Cut & Paste
  final List<Offset> scissorsPoints;
  final bool isScissorsActive;

  // Generative Object Relighting
  final Offset? lightSourcePosition;
  final bool isRelightingActive;

  // Semantic Magic Eraser
  final List<Offset> magicEraserPoints;
  final bool isMagicEraserActive;

  // AI Style Transfer
  final bool isStyleTransferActive;
  final String? selectedStyleId;
  final List<double>? appliedStyleMatrix;

  // Timeline State
  final double currentTime; // in seconds
  final double duration;    // in seconds
  final bool isPlaying;
  final double zoomLevel; // Timeline zoom factor

  const EditorState({
    this.status = EditorStatus.initial,
    this.originalPath,
    this.previewPath,
    this.maskPath,
    this.backgroundImagePath,
    this.backgroundColor,
    this.eraserPoints = const [],
    this.isEraserActive = false,
    this.eraserSize = 20.0,
    this.scissorsPoints = const [],
    this.isScissorsActive = false,
    this.lightSourcePosition,
    this.isRelightingActive = false,
    this.magicEraserPoints = const [],
    this.isMagicEraserActive = false,
    this.isStyleTransferActive = false,
    this.selectedStyleId,
    this.appliedStyleMatrix,
    this.errorMessage,
    this.isProcessing = false,
    this.history = const [],
    this.historyIndex = -1,
    this.brightness = 0.0,
    this.contrast = 1.0,
    this.saturation = 1.0,
    this.selectedFilter = FilterType.none,
    this.filterIntensity = 1.0,
    this.layers = const [],
    this.selectedLayerId,
    this.currentTime = 0.0,
    this.duration = 15.0, // Default 15s to match SOP example
    this.isPlaying = false,
    this.projectId,
    this.zoomLevel = 1.0,
  });

  EditorState copyWith({
    EditorStatus? status,
    Object? originalPath = _sentinel,
    Object? previewPath = _sentinel,
    Object? maskPath = _sentinel,
    Object? backgroundImagePath = _sentinel,
    Object? backgroundColor = _sentinel,
    List<Offset?>? eraserPoints,
    bool? isEraserActive,
    double? eraserSize,
    List<Offset>? scissorsPoints,
    bool? isScissorsActive,
    Offset? lightSourcePosition,
    bool? isRelightingActive,
    List<Offset>? magicEraserPoints,
    bool? isMagicEraserActive,
    bool? isStyleTransferActive,
    String? selectedStyleId,
    List<double>? appliedStyleMatrix,
    Object? errorMessage = _sentinel,
    bool? isProcessing,
    List<EditAction>? history,
    int? historyIndex,
    double? brightness,
    double? contrast,
    double? saturation,
    FilterType? selectedFilter,
    double? filterIntensity,
    List<Layer>? layers,
    Object? selectedLayerId = _sentinel,
    double? currentTime,
    double? duration,
    bool? isPlaying,
    Object? projectId = _sentinel,
    double? zoomLevel,
  }) {
    return EditorState(
      status: status ?? this.status,
      originalPath: originalPath == _sentinel ? this.originalPath : (originalPath as String?),
      previewPath: previewPath == _sentinel ? this.previewPath : (previewPath as String?),
      maskPath: maskPath == _sentinel ? this.maskPath : (maskPath as String?),
      backgroundImagePath: backgroundImagePath == _sentinel ? this.backgroundImagePath : (backgroundImagePath as String?),
      backgroundColor: backgroundColor == _sentinel ? this.backgroundColor : (backgroundColor as int?),
      eraserPoints: eraserPoints ?? this.eraserPoints,
      isEraserActive: isEraserActive ?? this.isEraserActive,
      eraserSize: eraserSize ?? this.eraserSize,
      scissorsPoints: scissorsPoints ?? this.scissorsPoints,
      isScissorsActive: isScissorsActive ?? this.isScissorsActive,
      lightSourcePosition: lightSourcePosition ?? this.lightSourcePosition,
      isRelightingActive: isRelightingActive ?? this.isRelightingActive,
      magicEraserPoints: magicEraserPoints ?? this.magicEraserPoints,
      isMagicEraserActive: isMagicEraserActive ?? this.isMagicEraserActive,
      isStyleTransferActive: isStyleTransferActive ?? this.isStyleTransferActive,
      selectedStyleId: selectedStyleId ?? this.selectedStyleId,
      appliedStyleMatrix: appliedStyleMatrix ?? this.appliedStyleMatrix,
      errorMessage: errorMessage == _sentinel ? this.errorMessage : (errorMessage as String?),
      isProcessing: isProcessing ?? this.isProcessing,
      history: history ?? this.history,
      historyIndex: historyIndex ?? this.historyIndex,
      brightness: brightness ?? this.brightness,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      filterIntensity: filterIntensity ?? this.filterIntensity,
      layers: layers ?? this.layers,
      selectedLayerId: selectedLayerId == _sentinel ? this.selectedLayerId : (selectedLayerId as String?),
      currentTime: currentTime ?? this.currentTime,
      duration: duration ?? this.duration,
      isPlaying: isPlaying ?? this.isPlaying,
      projectId: projectId == _sentinel ? this.projectId : (projectId as String?),
      zoomLevel: zoomLevel ?? this.zoomLevel,
    );
  }

  static const _sentinel = Object();
  
  bool get canUndo => historyIndex >= 0;
  bool get canRedo => historyIndex < history.length - 1;

  Map<String, dynamic> toMap() {
    return {
      'originalPath': originalPath,
      'previewPath': previewPath,
      'history': history.map((e) => e.toMap()).toList(),
      'historyIndex': historyIndex,
      'brightness': brightness,
      'contrast': contrast,
      'saturation': saturation,
      'selectedFilter': selectedFilter.name,
      'filterIntensity': filterIntensity,
      'layers': layers.map((e) => e.toMap()).toList(),
      'selectedLayerId': selectedLayerId,
      'backgroundImagePath': backgroundImagePath,
      'backgroundColor': backgroundColor,
      'currentTime': currentTime,
      'duration': duration,
      'projectId': projectId,
      'zoomLevel': zoomLevel,
    };
  }

  factory EditorState.fromMap(Map<dynamic, dynamic> map) {
    return EditorState(
      status: EditorStatus.success,
      originalPath: map['originalPath'] as String?,
      previewPath: map['previewPath'] as String?,
      history: (map['history'] as List).map((e) => EditAction.fromMap(e as Map)).toList(),
      historyIndex: map['historyIndex'] as int,
      brightness: (map['brightness'] as num).toDouble(),
      contrast: (map['contrast'] as num).toDouble(),
      saturation: (map['saturation'] as num).toDouble(),
      selectedFilter: FilterType.values.byName(map['selectedFilter'] as String),
      filterIntensity: (map['filterIntensity'] as num).toDouble(),
      layers: (map['layers'] as List).map((e) => Layer.fromMap(e as Map)).toList(),
      selectedLayerId: map['selectedLayerId'] as String?,
      backgroundImagePath: map['backgroundImagePath'] as String?,
      backgroundColor: map['backgroundColor'] as int?,
      currentTime: (map['currentTime'] as num).toDouble(),
      duration: (map['duration'] as num).toDouble(),
      projectId: map['projectId'] as String?,
      zoomLevel: (map['zoomLevel'] as num?)?.toDouble() ?? 1.0,
    );
  }
}
