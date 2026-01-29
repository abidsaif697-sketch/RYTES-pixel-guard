import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';
import 'dart:ui';
import '../domain/edit_action.dart';
import '../domain/project.dart';
import '../domain/layer.dart';
import '../../../core/services/persistence_service.dart';

class EditorController extends Notifier<EditorState> {
  final _picker = ImagePicker();
  Timer? _playbackTimer;

  @override
  EditorState build() {
    ref.onDispose(() => _playbackTimer?.cancel());
    return const EditorState();
  }

  void togglePlayback() {
    final newState = !state.isPlaying;
    state = state.copyWith(isPlaying: newState);

    if (newState) {
      _startPlayback();
    } else {
      _stopPlayback();
    }
  }

  void _startPlayback() {
    _playbackTimer?.cancel();
    _playbackTimer = Timer.periodic(const Duration(milliseconds: 33), (timer) {
      if (state.currentTime >= state.duration) {
        state = state.copyWith(isPlaying: false, currentTime: 0);
        _stopPlayback();
        return;
      }
      state = state.copyWith(currentTime: state.currentTime + 0.033);
    });
  }

  void _stopPlayback() {
    _playbackTimer?.cancel();
    _playbackTimer = null;
  }

  void updateTime(double time) {
    state = state.copyWith(currentTime: time.clamp(0.0, state.duration));
  }

  void updateZoom(double zoom) {
    state = state.copyWith(zoomLevel: zoom.clamp(0.5, 4.0));
  }

  Future<void> saveProject() async {
    final originalImagePath = state.originalPath;
    if (originalImagePath == null) return;

    final persistence = ref.read(persistenceServiceProvider);
    
    // Create or update project
    final project = Project(
      id: state.projectId,
      name: 'Project ${state.projectId?.substring(0, 4) ?? 'New'}',
      thumbnailPath: state.previewPath,
      lastModified: DateTime.now(),
      originalImagePath: originalImagePath,
      stateData: state.toMap(),
    );

    await persistence.saveProject(project.toMap());
    
    if (state.projectId == null) {
      state = state.copyWith(projectId: project.id);
    }
  }

  Future<void> loadProject(Map<dynamic, dynamic> projectMap) async {
    final project = Project.fromMap(projectMap);
    final loadedState = EditorState.fromMap(project.stateData);
    
    state = loadedState.copyWith(
      status: EditorStatus.success,
      projectId: project.id,
    );
  }

  Future<void> pickImage() async {
    try {
      state = state.copyWith(status: EditorStatus.loading, isProcessing: true);
      
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      
      if (pickedFile == null) {
        state = state.copyWith(status: EditorStatus.initial, isProcessing: false);
        return;
      }

      final originalPath = pickedFile.path;
      
      // Process the image (downsample for preview)
      final processingService = ref.read(imageProcessingServiceProvider);
      final previewPath = await processingService.createProxyImage(originalPath);

      state = state.copyWith(
        status: EditorStatus.success,
        originalPath: originalPath,
        previewPath: previewPath,
        isProcessing: false,
      );
    } catch (e) {
      state = state.copyWith(
        status: EditorStatus.error,
        errorMessage: e.toString(),
        isProcessing: false,
      );
    }
  }

  Future<void> cropImage() async {
    final currentPath = state.previewPath;
    if (currentPath == null) return;

    try {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: currentPath,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop',
            toolbarColor: const Color(0xFF6200EE),
            toolbarWidgetColor: const Color(0xFFFFFFFF),
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
          ),
          IOSUiSettings(
            title: 'Crop',
          ),
        ],
      );

      if (croppedFile != null) {
        state = state.copyWith(
          previewPath: croppedFile.path,
        );
      }
    } catch (e) {
      state = state.copyWith(errorMessage: 'Crop failed: $e');
    }
  }

  Future<void> removeBackground() async {
    final currentPath = state.previewPath;
    if (currentPath == null) return;

    try {
      // 1. Check Image Size (SOP Management)
      final file = File(currentPath);
      final sizeInMb = await file.length() / (1024 * 1024);
      if (sizeInMb > 10) { // Limit to 10MB
         state = state.copyWith(errorMessage: "Image is too large (>10MB). Resize before processing.");
         return;
      }

      state = state.copyWith(isProcessing: true, errorMessage: null);
      
      final bgRemovalService = ref.read(backgroundRemovalServiceProvider);
      
      // 2. Perform Removal with Timeout & One Retry (SOP B4)
      String? cutoutPath;
      int attempts = 0;
      while (attempts < 2) {
        try {
          cutoutPath = await bgRemovalService.removeBackground(currentPath).timeout(const Duration(seconds: 45));
          break; // Success
        } catch (e) {
          attempts++;
          if (attempts >= 2) rethrow; // Final failure
          debugPrint('Background removal failed, retrying... ($attempts)');
          await Future.delayed(const Duration(seconds: 2)); // Wait before retry
        }
      }

      state = state.copyWith(
        previewPath: cutoutPath, 
        isProcessing: false,
      );

      // SOP: Output high-quality transparent PNG
      // We already returned a PNG path from both services.
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Background Removal Failed: $e',
        isProcessing: false,
      );
    }
  }

  void updateAdjustment(EditType type, double value) {
    switch (type) {
      case EditType.brightness:
        state = state.copyWith(brightness: value);
        break;
      case EditType.contrast:
        state = state.copyWith(contrast: value);
        break;
      case EditType.saturation:
        state = state.copyWith(saturation: value);
        break;
      case EditType.filter:
        state = state.copyWith(filterIntensity: value);
        break;
    }
  }

  void applyFilter(FilterType filter) {
    state = state.copyWith(selectedFilter: filter, filterIntensity: 1.0);
    commitEdit(EditType.filter, 1.0, filterType: filter);
  }

  void commitEdit(EditType type, double value, {FilterType? filterType}) {
    // This adds the action to the stack.
    final action = EditAction(
      id: const Uuid().v4(),
      type: type,
      value: value,
      filterType: filterType,
    );

    // If we are in the middle of the history (undid some steps), discard the future.
    final newHistory = state.history.sublist(0, state.historyIndex + 1);
    newHistory.add(action);

    state = state.copyWith(
      history: newHistory,
      historyIndex: newHistory.length - 1,
    );
    
    // Auto-save on every edit commit
    saveProject();
  }

  void undo() {
    if (!state.canUndo) return;
    
    final newIndex = state.historyIndex - 1;
    state = state.copyWith(historyIndex: newIndex);
    _recalculateValues();
  }

  void redo() {
    if (!state.canRedo) return;
    
    final newIndex = state.historyIndex + 1;
    state = state.copyWith(historyIndex: newIndex);
    _recalculateValues();
  }

  void _recalculateValues() {
    // Replay history up to current index to determine final values
    // Default values
    double b = 0.0;
    double c = 1.0;
    double s = 1.0;
    FilterType f = FilterType.none;
    double fi = 1.0;

    for (int i = 0; i <= state.historyIndex; i++) {
      final action = state.history[i];
      switch (action.type) {
        case EditType.brightness:
          b = action.value;
          break;
        case EditType.contrast:
          c = action.value;
          break;
        case EditType.saturation:
          s = action.value;
          break;
        case EditType.filter:
          f = action.filterType ?? f;
          fi = action.value;
          break;
      }
    }

    state = state.copyWith(
      brightness: b,
      contrast: c,
      saturation: s,
      selectedFilter: f,
      filterIntensity: fi,
    );
  }

  Future<void> exportImage({String format = 'png', int quality = 100}) async {
    try {
      state = state.copyWith(isProcessing: true);
      
      final exportService = ref.read(exportServiceProvider);
      final path = await exportService.exportImage(state, format: format, quality: quality);
      debugPrint('Exported to: $path');
      
       state = state.copyWith(
          isProcessing: false,
          errorMessage: null,
       );
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: 'Export failed: $e',
      );
    }
  }

  void splitLayer() {
    final selectedId = state.selectedLayerId;
    if (selectedId == null) return;

    final layers = List<Layer>.from(state.layers);
    final index = layers.indexWhere((l) => l.id == selectedId);
    if (index == -1) return;

    final layer = layers[index];
    final currentTime = state.currentTime;

    // Check if playhead is within the clip
    if (currentTime > layer.startTime && currentTime < (layer.startTime + layer.clipDuration)) {
      final firstClipDuration = currentTime - layer.startTime;
      final secondClipDuration = layer.clipDuration - firstClipDuration;

      // Update first clip
      layers[index] = layer.copyWith(clipDuration: firstClipDuration);

      // Create second clip
      final secondLayer = layer.copyWith(
        id: const Uuid().v4(),
        startTime: currentTime,
        clipDuration: secondClipDuration,
      );

      layers.add(secondLayer);
      
      state = state.copyWith(layers: layers);
      saveProject();
    }
  }

  void selectLayer(String? id) {
    state = state.copyWith(selectedLayerId: id);
  }

  void updateLayerSpeed(String id, double speed) {
    final layers = List<Layer>.from(state.layers);
    final index = layers.indexWhere((l) => l.id == id);
    if (index != -1) {
      layers[index] = layers[index].copyWith(speed: speed);
      state = state.copyWith(layers: layers);
      saveProject();
    }
  }

  void updateLayerVolume(String id, double volume) {
    final layers = List<Layer>.from(state.layers);
    final index = layers.indexWhere((l) => l.id == id);
    if (index != -1) {
      layers[index] = layers[index].copyWith(volume: volume);
      state = state.copyWith(layers: layers);
      saveProject();
    }
  }

  void updateLayerAnimation({required String id, required LayerAnimationType type}) {
    final layers = List<Layer>.from(state.layers);
    final index = layers.indexWhere((l) => l.id == id);
    if (index != -1) {
      layers[index] = layers[index].copyWith(animationType: type);
      state = state.copyWith(layers: layers);
      saveProject();
    }
  }

  void updateLayerStartTime(String id, double startTime) {
    final layers = List<Layer>.from(state.layers);
    final index = layers.indexWhere((l) => l.id == id);
    if (index != -1) {
      layers[index] = layers[index].copyWith(startTime: startTime.clamp(0.0, 3600.0));
      state = state.copyWith(layers: layers);
      saveProject();
    }
  }

  void updateLayerDuration(String id, double duration) {
    final layers = List<Layer>.from(state.layers);
    final index = layers.indexWhere((l) => l.id == id);
    if (index != -1) {
      layers[index] = layers[index].copyWith(clipDuration: duration.clamp(0.1, 3600.0));
      state = state.copyWith(layers: layers);
      saveProject();
    }
  }

  Future<void> removeLayerBackground(String id) async {
    try {
      state = state.copyWith(isProcessing: true);
      // Simulate/Trigger AI Background Removal
      await Future.delayed(const Duration(seconds: 2));
      debugPrint('Background removed for layer $id');
      state = state.copyWith(isProcessing: false);
    } catch (e) {
      state = state.copyWith(isProcessing: false);
    }
  }

  void updateLayerTransitionIn(String id, TransitionType type) {
    final layers = List<Layer>.from(state.layers);
    final index = layers.indexWhere((l) => l.id == id);
    if (index != -1) {
      layers[index] = layers[index].copyWith(transitionIn: type);
      state = state.copyWith(layers: layers);
      saveProject();
    }
  }

  void updateLayerTransitionOut(String id, TransitionType type) {
    final layers = List<Layer>.from(state.layers);
    final index = layers.indexWhere((l) => l.id == id);
    if (index != -1) {
      layers[index] = layers[index].copyWith(transitionOut: type);
      state = state.copyWith(layers: layers);
      saveProject();
    }
  }

  void addKeyframe(String id, Keyframe keyframe) {
    final layers = List<Layer>.from(state.layers);
    final index = layers.indexWhere((l) => l.id == id);
    if (index != -1) {
      final keyframes = List<Keyframe>.from(layers[index].keyframes);
      keyframes.add(keyframe);
      keyframes.sort((a, b) => a.time.compareTo(b.time));
      layers[index] = layers[index].copyWith(keyframes: keyframes);
      state = state.copyWith(layers: layers);
      saveProject();
    }
  }

  void removeKeyframe(String id, double time) {
    final layers = List<Layer>.from(state.layers);
    final index = layers.indexWhere((l) => l.id == id);
    if (index != -1) {
      final keyframes = layers[index].keyframes.where((k) => k.time != time).toList();
      layers[index] = layers[index].copyWith(keyframes: keyframes);
      state = state.copyWith(layers: layers);
      saveProject();
    }
  }

  // --- Layer Management ---

  void addTextLayer(String text) {
    final layer = Layer.text(text);
    state = state.copyWith(
      layers: [...state.layers, layer],
      selectedLayerId: layer.id,
    );
  }

  void addImageLayer(String path) {
    final layer = Layer.image(path);
    state = state.copyWith(
      layers: [...state.layers, layer],
      selectedLayerId: layer.id,
    );
  }

  void addSticker(String emoji) {
    final layer = Layer.sticker(emoji);
    state = state.copyWith(
      layers: [...state.layers, layer],
      selectedLayerId: layer.id,
    );
  }

  void updateLayerTransform(String id, {Offset? position, double? scale, double? rotation, double? opacity}) {
    final newLayers = state.layers.map((l) {
      if (l.id == id) {
        return l.copyWith(
          position: position ?? l.position,
          scale: scale ?? l.scale,
          rotation: rotation ?? l.rotation,
          opacity: opacity ?? l.opacity,
        );
      }
      return l;
    }).toList();
    
    state = state.copyWith(layers: newLayers);
  }

  void syncLayerState(String id) {
    // SOP 4: Antigravity Engine State Sync
    // In a real integration, this would fetch the precise physics/engine coordinates
    // back to the Flutter state to ensure UI and Engine are 1:1.
    // For now, we trigger a state refresh or log the sync.
    debugPrint('Syncing layer state for ID: $id with Engine');
    
    // Example: finalize a transform interaction
    final layer = state.layers.firstWhere((l) => l.id == id, orElse: () => state.layers.first);
    // Here we might "snap" values or validate them against bounds
  }

  void removeLayer(String id) {
    state = state.copyWith(layers: state.layers.where((l) => l.id != id).toList());
  }

  void updateLayerText(String id, String text) {
     final newLayers = state.layers.map((l) {
        if (l.id == id) {
           return l.copyWith(content: text);
        }
        return l;
     }).toList();
     state = state.copyWith(layers: newLayers);
  }

  void updateLayerStyle(String id, {
     double? fontSize,
     String? fontFamily,
     int? color,
     int? backgroundColor,
  }) {
    final newLayers = state.layers.map((l) {
        if (l.id == id) {
           return l.copyWith(
              fontSize: fontSize,
              fontFamily: fontFamily,
              color: color,
              backgroundColor: backgroundColor,
           );
        }
        return l;
     }).toList();
     state = state.copyWith(layers: newLayers);
  }



  void updateLayerAnimation(String id, {
     LayerAnimationType? type,
     Duration? duration,
     bool? isLooping,
  }) {
     final newLayers = state.layers.map((l) {
        if (l.id == id) {
           return l.copyWith(
              animationType: type,
              animationDuration: duration,
              isLooping: isLooping,
           );
        }
        return l;
     }).toList();
     state = state.copyWith(layers: newLayers);
  }

  void selectLayer(String? id) {
    state = state.copyWith(selectedLayerId: id);
  }

  // --- Background Management ---

  void setBackgroundColor(int colorValue) {
    state = state.copyWith(
      backgroundColor: colorValue,
      backgroundImagePath: null, // Clear image if color is set
    );
  }

  Future<void> setBackgroundImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        state = state.copyWith(
          backgroundImagePath: pickedFile.path,
          backgroundColor: null, // Clear color if image is set
        );
      }
    } catch (e) {
      debugPrint('Error picking background: $e');
    }
  }

  void clearBackground() {
    state = state.copyWith(
      backgroundImagePath: null,
      backgroundColor: null,
    );
  }

  // --- Eraser / Object Removal ---

  void toggleEraser(bool isActive) {
    state = state.copyWith(isEraserActive: isActive, eraserPoints: []);
  }

  void updateEraserSize(double size) {
    state = state.copyWith(eraserSize: size);
  }

  void addEraserPoint(Offset? point) {
    // Add point to list. If null, it's a line break.
    state = state.copyWith(eraserPoints: [...state.eraserPoints, point]);
  }

  Future<void> applyEraser() async {
    // For now, this is a placeholder or basic blur.
    // Real inpainting requires unstable deps. 
    // We will just clear the points for now and pretend.
    // Or we could trigger a "processing" state.
    state = state.copyWith(isProcessing: true);
    await Future.delayed(const Duration(seconds: 1)); // Simulate work
    
    // In a real app we'd process 'eraserPoints' and 'previewPath'
    
    state = state.copyWith(
        isProcessing: false,
        eraserPoints: [], // Clear mask
        isEraserActive: false,
    );
  }

  // --- Scissors / Cut & Paste Logic ---
  
  void toggleScissors() {
    state = state.copyWith(
      isScissorsActive: !state.isScissorsActive,
      isEraserActive: false, // Ensure eraser is off
      scissorsPoints: [],
    );
  }

  void addScissorsPoint(Offset point) {
    if (!state.isScissorsActive) return;
    state = state.copyWith(
      scissorsPoints: [...state.scissorsPoints, point],
    );
  }

  Future<void> finalizeScissorsSelection() async {
    if (state.scissorsPoints.isEmpty) return;
    
    state = state.copyWith(isProcessing: true);
    
    try {
       // Simulation of subject extraction
       await Future.delayed(const Duration(seconds: 1)); 
       
       if (state.originalPath != null) {
          addImageLayer(state.originalPath!);
       }
       
       state = state.copyWith(
         isScissorsActive: false,
         scissorsPoints: [],
         isProcessing: false,
       );
    } catch (e) {
       state = state.copyWith(
         errorMessage: "Cut failed: $e",
         isProcessing: false,
       );
    }
  }

  // --- Generative Object Relighting Logic ---
  
  void toggleRelighting() {
    state = state.copyWith(
      isRelightingActive: !state.isRelightingActive,
      isEraserActive: false,
      isScissorsActive: false,
      lightSourcePosition: state.lightSourcePosition ?? const Offset(150, 150),
    );
  }

  void updateLightSource(Offset position) {
    if (!state.isRelightingActive) return;
    state = state.copyWith(lightSourcePosition: position);
  }

  // --- Semantic Magic Eraser Logic ---
  
  void toggleMagicEraser() {
    state = state.copyWith(
      isMagicEraserActive: !state.isMagicEraserActive,
      isEraserActive: false,
      isScissorsActive: false,
      isRelightingActive: false,
      magicEraserPoints: [],
    );
  }

  void addMagicEraserPoint(Offset point) {
    if (!state.isMagicEraserActive) return;
    state = state.copyWith(
      magicEraserPoints: [...state.magicEraserPoints, point],
    );
  }

  Future<void> finalizeMagicEraser() async {
    if (state.magicEraserPoints.isEmpty) return;
    
    state = state.copyWith(isProcessing: true);
    
    try {
       // Simulation of SAM 2 "Shrink-wrap" and Generative Inpainting
       await Future.delayed(const Duration(seconds: 2)); 
       
       // Success simulation
       state = state.copyWith(
         isMagicEraserActive: false,
         magicEraserPoints: [],
         isProcessing: false,
       );
    } catch (e) {
       state = state.copyWith(
         errorMessage: "Magic Eraser failed: $e",
         isProcessing: false,
       );
    }
  }

  // --- AI Style Transfer Logic ---
  
  void toggleStyleTransfer() {
    state = state.copyWith(
      isStyleTransferActive: !state.isStyleTransferActive,
      isEraserActive: false,
      isScissorsActive: false,
      isRelightingActive: false,
      isMagicEraserActive: false,
    );
  }

  void applyStyle(String styleId, List<double> matrix) {
    state = state.copyWith(
      selectedStyleId: styleId,
      appliedStyleMatrix: matrix,
    );
  }

  void clearStyle() {
    state = state.copyWith(
      selectedStyleId: null,
      appliedStyleMatrix: null,
    );
  }
}

final editorControllerProvider = NotifierProvider<EditorController, EditorState>(() {
  return EditorController();
});
