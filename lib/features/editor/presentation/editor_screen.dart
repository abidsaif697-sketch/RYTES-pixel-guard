import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_image_filters/flutter_image_filters.dart';
import 'package:google_fonts/google_fonts.dart';

import 'widgets/lut_preview.dart';
import 'widgets/text_editor_sheet.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/capcut_components.dart';
import 'autocut_preview_screen.dart';
import '../../collage/presentation/collage_editor_screen.dart';
import '../application/editor_controller.dart';
import '../application/editor_state.dart';
import '../domain/edit_action.dart';
import '../domain/layer.dart';
import '../../processing/providers.dart';
import '../../processing/services/relighting_service.dart';
import '../../processing/services/style_transfer_service.dart';

class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key});

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  // UI State: Which panel is open?

  bool _isAdjusting = false;
  bool _isComparing = false;
  bool _isFiltering = false;
  bool _isLayersOpen = false;
  bool _isStickerOpen = false;
  bool _isBackgroundOpen = false;
  bool _isEraserOpen = false;
  bool _isBgRemovalSettingsOpen = false;
  String? _longPressedTrack;
  String? _selectedToolbarTool;
  double _initialZoom = 1.0;
  bool _isSpeedPanelOpen = false;
  bool _isVolumePanelOpen = false;
  bool _isAnimationPanelOpen = false;
  bool _isTransitionPanelOpen = false;
  String? _selectedTransitionLayerId;
  late ScrollController _timelineScrollController;

  @override
  void initState() {
    super.initState();
    _timelineScrollController = ScrollController();
  }

  @override
  void dispose() {
    _timelineScrollController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final editorState = ref.watch(editorControllerProvider);
    final controller = ref.read(editorControllerProvider.notifier);

    ref.listen<double>(
      editorControllerProvider.select((s) => s.currentTime),
      (previous, next) {
        if (editorState.isPlaying && _timelineScrollController.hasClients) {
          _timelineScrollController.jumpTo(next * 50.0 * editorState.zoomLevel);
        }
      },
    );

    return AppScaffold(
      appBar: EditorAppBar(
        title: 'PixelGuard',
        onBack: () => Navigator.pop(context),
        canUndo: editorState.canUndo,
        canRedo: editorState.canRedo,
        onUndo: () => controller.undo(),
        onRedo: () => controller.redo(),
        onExport: () => _showExportSheet(context, ref, editorState, controller),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Section A: The Preview Window (Top 40%)
              Expanded(
                flex: 4,
                child: Container(
                  width: double.infinity,
                  color: Colors.black,
                  child: _buildBody(context, ref, editorState),
                ),
              ),

              // Section B: The Layered Timeline (Middle 40%)
              Expanded(
                flex: 4,
                child: Container(
                  color: AppColors.bg0,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final centerX = constraints.maxWidth / 2;
                      final double pixelsPerSecond = 50.0 * editorState.zoomLevel;

                      return GestureDetector(
                          onScaleStart: (details) => _initialZoom = editorState.zoomLevel,
                          onScaleUpdate: (details) => controller.updateZoom(_initialZoom * details.scale),
                          child: NotificationListener<ScrollNotification>(
                            onNotification: (notification) {
                              if (notification is ScrollUpdateNotification) {
                                final time = notification.metrics.pixels / pixelsPerSecond;
                                controller.updateTime(time);
                              }
                              return true;
                            },
                            child: Stack(
                              children: [
                                SingleChildScrollView(
                                  controller: _timelineScrollController,
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      SizedBox(width: centerX),
                                      SizedBox(
                                        width: editorState.duration * pixelsPerSecond,
                                        child: Stack(
                                          children: [
                                            ...List.generate((editorState.duration + 2).toInt(), (i) {
                                              return Positioned(
                                                left: i * pixelsPerSecond,
                                                top: 0,
                                                bottom: 0,
                                                child: Container(width: 1, color: AppColors.stroke),
                                              );
                                            }),
                                            Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                _buildTimelineTrack("Main", Icons.movie_filter, editorState.duration, pixelsPerSecond, editorState.layers.where((l) => l.type != LayerType.audio).toList(), editorState.selectedLayerId, controller),
                                                const SizedBox(height: 8),
                                                _buildTimelineTrack("Audio", Icons.audiotrack, editorState.duration, pixelsPerSecond, editorState.layers.where((l) => l.type == LayerType.audio).toList(), editorState.selectedLayerId, controller),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(width: centerX),
                                    ],
                                  ),
                                ),
                                Center(
                                  child: Container(
                                    width: 2,
                                    height: double.infinity,
                                    color: AppColors.accent,
                                    boxShadow: [
                                      BoxShadow(color: AppColors.accent.withOpacity(0.5), blurRadius: 8),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Section C: The Action Toolbar (Bottom 20%)
              Container(
                height: 110,
                padding: const EdgeInsets.symmetric(vertical: 8),
                color: AppColors.bg0,
                child: Column(
                  children: [
                    Expanded(
                      child: _selectedToolbarTool == "Edit"
                          ? ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              children: [
                                ToolTile(icon: Icons.arrow_back, label: "Back", onTap: () => setState(() => _selectedToolbarTool = null)),
                                ToolTile(icon: Icons.content_cut, label: "Split", onTap: () => controller.splitLayer()),
                                ToolTile(icon: Icons.speed, label: "Speed", onTap: () => setState(() => _isSpeedPanelOpen = true)),
                                ToolTile(icon: Icons.volume_up, label: "Volume", onTap: () => setState(() => _isVolumePanelOpen = true)),
                                ToolTile(icon: Icons.animation, label: "Animation", onTap: () => setState(() => _isAnimationPanelOpen = true)),
                                ToolTile(icon: Icons.diamond_outlined, label: "Keyframe", onTap: () {
                                  if (editorState.selectedLayerId != null) {
                                    final layer = editorState.layers.firstWhere((l) => l.id == editorState.selectedLayerId);
                                    final relativeTime = editorState.currentTime - layer.startTime;
                                    controller.addKeyframe(layer.id, Keyframe(time: relativeTime));
                                  }
                                }),
                                if (editorState.selectedLayerId != null && editorState.layers.firstWhere((l) => l.id == editorState.selectedLayerId).type == LayerType.image)
                                  ToolTile(icon: Icons.person_off, label: "Remove BG", onTap: () => controller.removeLayerBackground(editorState.selectedLayerId!)),
                                ToolTile(icon: Icons.crop, label: "Crop", onTap: () => controller.cropImage()),
                                ToolTile(icon: Icons.delete_outline, label: "Delete", onTap: () {
                                  if (editorState.selectedLayerId != null) {
                                    controller.removeLayer(editorState.selectedLayerId!);
                                    controller.selectLayer(null);
                                  }
                                }),
                              ],
                            )
                          : ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              children: [
                                ToolTile(
                                  icon: Icons.edit,
                                  label: "Edit",
                                  onTap: () => setState(() => _selectedToolbarTool = "Edit"),
                                  isActive: _selectedToolbarTool == "Edit",
                                ),
                                ToolTile(icon: Icons.audiotrack, label: "Audio", onTap: () {}),
                                ToolTile(icon: Icons.text_fields, label: "Text", onTap: () => _showAddTextDialog(context, controller)),
                                ToolTile(icon: Icons.layers, label: "Overlay", onTap: () => setState(() => _isLayersOpen = true)),
                                ToolTile(icon: Icons.auto_fix_high, label: "Effects", onTap: () => setState(() => _isFiltering = true)),
                                ToolTile(icon: Icons.tune, label: "Adjust", onTap: () => setState(() => _isAdjusting = true)),
                                ToolTile(icon: Icons.person_off, label: "Remove BG", onTap: () => setState(() => _isBgRemovalSettingsOpen = true)),
                                ToolTile(icon: Icons.auto_awesome, label: "AutoCut", onTap: _onAutoCutPressed),
                                ToolTile(icon: Icons.grid_view, label: "Collage", onTap: () {
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => const CollageEditorScreen()));
                                }),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Floating Overlays (Panels)
          if (_isSpeedPanelOpen) _buildSpeedPanel(context, ref, editorState, controller),
          if (_isVolumePanelOpen) _buildVolumePanel(context, ref, editorState, controller),
          if (_isAnimationPanelOpen) _buildAnimationPanel(context, ref, editorState, controller),
          if (_isTransitionPanelOpen) _buildTransitionPanel(context, ref, editorState, controller),
          if (_isLayersOpen) _buildLayersPanel(context, ref, editorState),
          if (_isFiltering) _buildFilterPanel(context, ref, editorState),
          if (_isAdjusting) _buildAdjustmentPanel(context, ref, editorState),
          if (_isBgRemovalSettingsOpen) _buildBgRemovalPanel(context, ref, editorState),
          if (_isEraserOpen) _buildEraserPanel(context, ref, editorState),
          if (_isStickerOpen) _buildStickerPanel(context, ref, editorState),
          if (_isBackgroundOpen) _buildBackgroundPanel(context, ref, editorState),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, EditorState state) {
    final controller = ref.read(editorControllerProvider.notifier);
    if (state.previewPath != null) {
      if (_isComparing) {
        return Image.file(File(state.previewPath!));
      }
      
      // Calculate Color Matrix
      // 1. Contrast
      // 2. Brightness
      // 3. Saturation
      
      // Standard matrix manipulations
      final double brightness = state.brightness; // -1.0 to 1.0 (0 default)
      final double contrast = state.contrast; // 0.0 to 2.0 (1 default)
      final double saturation = state.saturation; // 0.0 to 2.0 (1 default)

      // Contrast Matrix
      final double t = (1.0 - contrast) / 2.0;
      final List<double> contrastMatrix = [
        contrast, 0, 0, 0, t * 255,
        0, contrast, 0, 0, t * 255,
        0, 0, contrast, 0, t * 255,
        0, 0, 0, 1, 0,
      ];

      // Saturation Matrix (approximate)
      const double lumR = 0.3086;
      const double lumG = 0.6094;
      const double lumB = 0.0820;
      final double oneMinusSat = 1.0 - saturation;
      
      final List<double> saturationMatrix = [
        (lumR * oneMinusSat) + saturation, (lumG * oneMinusSat), (lumB * oneMinusSat), 0, 0,
        (lumR * oneMinusSat), (lumG * oneMinusSat) + saturation, (lumB * oneMinusSat), 0, 0,
        (lumR * oneMinusSat), (lumG * oneMinusSat), (lumB * oneMinusSat) + saturation, 0, 0,
        0, 0, 0, 1, 0,
      ];
      
      // We need to multiply these matrices conceptually. 
      // For simplicity in this non-GPU shader implementation, let's chain ColorFiltered widgets.
      // Order: Saturation -> Contrast -> Brightness (using a simplifeied approach for Brightness)
      
      // Brightness is just adding offset. 
      // Note: ColorFiltered only takes one matrix. Chaining them creates nested widgets.
      
      Widget imageWidget = Image.file(File(state.previewPath!));

      // Apply Saturation
      imageWidget = ColorFiltered(
        colorFilter: ColorFilter.matrix(saturationMatrix),
        child: imageWidget,
      );

      // Apply Contrast
      imageWidget = ColorFiltered(
        colorFilter: ColorFilter.matrix(contrastMatrix),
        child: imageWidget,
      );
      
      // Apply Brightness (Simple offset)
      // Matrix for brightness [1,0,0,0, b, 0,1,0,0,b, 0,0,1,0,b, 0,0,0,1,0]
      // assuming b is in -255 to 255 range if we map it directly? 
      // Or -0.5 to 0.5? Let's say user input -0.5 to 0.5 maps to -128 to 128.
      final bOffset = brightness * 255;
      final List<double> brightnessMatrix = [
        1, 0, 0, 0, bOffset,
        0, 1, 0, 0, bOffset,
        0, 0, 1, 0, bOffset,
        0, 0, 0, 1, 0,
      ];
      
      imageWidget = ColorFiltered(
        colorFilter: ColorFilter.matrix(brightnessMatrix),
        child: imageWidget,
      );

      // Apply AI Style Transfer Matrix (The "Vibe")
      if (state.appliedStyleMatrix != null && !_isComparing) {
        imageWidget = ColorFiltered(
          colorFilter: ColorFilter.matrix(state.appliedStyleMatrix!),
          child: imageWidget,
        );
      }

      // Apply Selected Filter
      // Apply Selected Filter (GPU)
      if (state.selectedFilter != FilterType.none) {
        final config = ref.read(lutServiceProvider).getFilterConfiguration(state.selectedFilter);
        if (config != null) {
           ref.read(lutServiceProvider).configureFilter(config, state.selectedFilter, state.filterIntensity);
           imageWidget = LutPreview(
              file: File(state.previewPath!),
              configuration: config,
           );
        }
      }

      return LayoutBuilder(
        builder: (context, constraints) {
          // In a real app, we'd calculate the actual image display size to keep layers relative to the image
          // For now, let's assume the stack fills the constraints.
          return Stack(
            fit: StackFit.expand,
            children: [
              // Background Layer
              if (state.backgroundImagePath != null)
                 Positioned.fill(child: Image.file(File(state.backgroundImagePath!), fit: BoxFit.cover)),
              
              if (state.backgroundColor != null)
                 Positioned.fill(child: Container(color: Color(state.backgroundColor!))),

              // Main Image (Cutout if processed)
              imageWidget,

              // Eraser Overlay
              if (_isEraserOpen)
                Positioned.fill(
                  child: GestureDetector(
                    onPanUpdate: (details) {
                       controller.addEraserPoint(details.localPosition);
                    },
                    onPanEnd: (_) => controller.addEraserPoint(null),
                    child: CustomPaint(
                      painter: EraserPainter(points: state.eraserPoints, strokeWidth: state.eraserSize),
                      child: Container(color: Colors.transparent),
                    ),
                  ),
                ),

              // Layers
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onDoubleTapDown: (details) {
                  final RenderBox box = context.findRenderObject() as RenderBox;
                  final localPosition = box.globalToLocal(details.globalPosition);
                  final layerId = _findLayerAtPosition(localPosition, constraints.maxWidth, constraints.maxHeight);
                  if (layerId != null) {
                     final layer = state.layers.firstWhere((l) => l.id == layerId);
                     if (layer.type == LayerType.text) {
                        _showTextEditor(context, layer);
                     }
                  }
                },
                onScaleStart: (details) {
                  final RenderBox box = context.findRenderObject() as RenderBox;
                  final localPosition = box.globalToLocal(details.focalPoint);
                  final layerId = _findLayerAtPosition(localPosition, constraints.maxWidth, constraints.maxHeight);
                  if (layerId != null) {
                    controller.selectLayer(layerId);
                  } else {
                     controller.selectLayer(null);
                  }
                },
                onScaleUpdate: (details) {
                  final isScaling = details.scale != 1.0;
                  // If we have a selected layer, transform it
                  if (state.selectedLayerId != null) {
                    final layer = state.layers.firstWhere((l) => l.id == state.selectedLayerId);
                    
                    if (isScaling) {
                         controller.updateLayerTransform(
                            layer.id,
                            scale: layer.scale * details.scale,
                            rotation: layer.rotation + details.rotation,
                          );
                    } else {
                         // Panning
                         // Convert delta to relative coordinates (0..1)
                         final dx = details.focalPointDelta.dx / constraints.maxWidth;
                         final dy = details.focalPointDelta.dy / constraints.maxHeight;
                         
                         controller.updateLayerTransform(
                            layer.id,
                            position: Offset(layer.position.dx + dx, layer.position.dy + dy),
                          );
                    }
                  }
                },
                onScaleEnd: (details) {
                   if (state.selectedLayerId != null) {
                     controller.syncLayerState(state.selectedLayerId!);
                     // Also snap or boundary check here if needed
                   }
                },
                child: Stack(
                  children: [
                     ...state.layers.map((layer) => _buildLayerItem(
                        context, 
                        ref, 
                        layer, 
                        state.selectedLayerId == layer.id,
                        constraints.maxWidth,
                        constraints.maxHeight,
                      )),
                  ],
                ),
              ),
            ],
          );
        }
      );
    }

    if (state.errorMessage != null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          Text(state.errorMessage!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => ref.read(editorControllerProvider.notifier).pickImage(),
            child: const Text('Try Again'),
          ),
        ],
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.add_photo_alternate_outlined, size: 64, color: Colors.grey),
        const SizedBox(height: 16),
        const Text(
          'No Image Selected',
          style: TextStyle(color: Colors.grey, fontSize: 18),
        ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: () => ref.read(editorControllerProvider.notifier).pickImage(),
          icon: const Icon(Icons.add),
          label: const Text('Open Photo'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildAdjustmentPanel(BuildContext context, WidgetRef ref, EditorState state) {
    final controller = ref.read(editorControllerProvider.notifier);
    
    return _buildBottomTray(
      title: 'Adjustments',
      onClose: () => setState(() => _isAdjusting = false),
      child: Column(
        children: [
          SliderRow(
            label: 'Brightness',
            value: (state.brightness + 0.5), // Map -0.5..0.5 to 0..1
            onChanged: (val) => controller.updateAdjustment(EditType.brightness, val - 0.5),
            onReset: () => controller.updateAdjustment(EditType.brightness, 0.0),
          ),
          SliderRow(
            label: 'Contrast',
            value: (state.contrast - 0.5), // Map 0.5..1.5 to 0..1
            onChanged: (val) => controller.updateAdjustment(EditType.contrast, val + 0.5),
            onReset: () => controller.updateAdjustment(EditType.contrast, 1.0),
          ),
          SliderRow(
            label: 'Saturation',
            value: state.saturation / 2.0, // Map 0..2 to 0..1
            onChanged: (val) => controller.updateAdjustment(EditType.saturation, val * 2.0),
            onReset: () => controller.updateAdjustment(EditType.saturation, 1.0),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPanel(BuildContext context, WidgetRef ref, EditorState state) {
    final controller = ref.read(editorControllerProvider.notifier);
    
    return _buildBottomTray(
      title: 'Filters',
      onClose: () => setState(() => _isFiltering = false),
      child: Column(
        children: [
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: FilterType.values.length,
              itemBuilder: (context, index) {
                final filter = FilterType.values[index];
                final isSelected = state.selectedFilter == filter;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.applyFilter(filter);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 12),
                    width: 80,
                    decoration: BoxDecoration(
                      border: isSelected ? Border.all(color: AppColors.accent, width: 2) : Border.all(color: AppColors.stroke),
                      borderRadius: BorderRadius.circular(AppRadius.r8),
                      color: AppColors.bg0,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Expanded(
                          child: LutPreview(
                            file: File(state.previewPath!),
                            configuration: ref.read(lutServiceProvider).getFilterConfiguration(filter) ?? MonochromeShaderConfiguration(),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Text(filter.name.toUpperCase(), style: AppText.caption.copyWith(fontSize: 8)),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (state.selectedFilter != FilterType.none)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: SliderRow(
                label: 'Intensity',
                value: state.filterIntensity,
                onChanged: (val) => controller.updateAdjustment(EditType.filter, val),
                onReset: () => controller.updateAdjustment(EditType.filter, 1.0),
              ),
            ),
        ],
      ),
    );
  }



  Widget _buildSlider(String label, double value, double min, double max, Function(double) onChanged, Function(double) onChangedEnd) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            Text(value.toStringAsFixed(2), style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          onChanged: onChanged,
          onChangeEnd: onChangedEnd,
        ),
      ],
    );
  }

  Widget _buildLayersPanel(BuildContext context, WidgetRef ref, EditorState state) {
    final controller = ref.read(editorControllerProvider.notifier);
    
    return _buildBottomTray(
      title: 'Layers',
      onClose: () => setState(() => _isLayersOpen = false),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ToolTile(
                icon: Icons.text_fields, 
                label: 'Add Text', 
                onTap: () => _showAddTextDialog(context, controller),
              ),
              ToolTile(
                icon: Icons.emoji_emotions, 
                label: 'Sticker', 
                onTap: () => setState(() {
                  _isStickerOpen = true;
                  _isLayersOpen = false;
                }),
              ),
              ToolTile(
                icon: Icons.image, 
                label: 'Image', 
                onTap: () async {
                  final picker = ImagePicker();
                  final image = await picker.pickImage(source: ImageSource.gallery);
                  if (image != null) controller.addImageLayer(image.path);
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: state.layers.length,
              itemBuilder: (context, index) {
                final layer = state.layers[index];
                final isSelected = state.selectedLayerId == layer.id;
                return ToolTile(
                  icon: layer.type == LayerType.text ? Icons.text_fields : (layer.type == LayerType.sticker ? Icons.emoji_emotions : Icons.image),
                  label: layer.type == LayerType.text ? layer.content : (layer.type == LayerType.sticker ? 'Sticker' : 'Image'),
                  onTap: () => controller.selectLayer(layer.id),
                  isActive: isSelected,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundPanel(BuildContext context, WidgetRef ref, EditorState state) {
    final controller = ref.read(editorControllerProvider.notifier);
    final colors = [
      Colors.transparent, Colors.white, Colors.black, Colors.grey, Colors.red, Colors.blue, Colors.green, Colors.yellow, Colors.purple, Colors.orange, Colors.cyan
    ];

    return _buildBottomTray(
      title: 'Background',
      onClose: () => setState(() => _isBackgroundOpen = false),
      child: Column(
        children: [
          SizedBox(
            height: 80,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                 // Upload Button
                 ToolTile(
                  icon: Icons.upload_file, 
                  label: 'Image', 
                  onTap: () => controller.setBackgroundImage(),
                 ),
                 const SizedBox(width: 12),
                 // Colors
                 ...colors.map((color) => GestureDetector(
                    onTap: () => controller.setBackgroundColor(color.toARGB32()),
                    child: Container(
                      width: 50,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24, width: 2),
                      ),
                      child: color == Colors.transparent ? const Icon(Icons.block, size: 20, color: Colors.white) : null,
                    ),
                 )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBgRemovalPanel(BuildContext context, WidgetRef ref, EditorState state) {
    final controller = ref.read(editorControllerProvider.notifier);
    final mode = ref.watch(backgroundRemovalModeProvider);

    return _buildBottomTray(
      title: 'Remove Background',
      onClose: () => setState(() => _isBgRemovalSettingsOpen = false),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildModeOption(
                  icon: Icons.devices,
                  label: "Offline",
                  subtitle: "Free",
                  onTap: () => ref.read(backgroundRemovalModeProvider.notifier).state = BackgroundRemovalMode.local,
                  isActive: mode == BackgroundRemovalMode.local,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildModeOption(
                  icon: Icons.cloud_queue,
                  label: "Cloud",
                  subtitle: "AI Pro",
                  onTap: () => ref.read(backgroundRemovalModeProvider.notifier).state = BackgroundRemovalMode.cloud,
                  isActive: mode == BackgroundRemovalMode.cloud,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Remove Background Now',
            onPressed: () {
              setState(() => _isBgRemovalSettingsOpen = false);
              controller.removeBackground();
            },
          ),
        ],
      ),
    );
  }


  Widget _buildEraserPanel(BuildContext context, WidgetRef ref, EditorState state) {
    final controller = ref.read(editorControllerProvider.notifier);
    
    return _buildBottomTray(
      title: 'Object Remover',
      onClose: () {
        controller.toggleEraser(false);
        setState(() => _isEraserOpen = false);
      },
      child: Column(
        children: [
          SliderRow(
            label: 'Brush Size',
            value: (state.eraserSize - 5) / 45, // Map 5..50 to 0..1
            onChanged: (val) => controller.updateEraserSize(5 + (val * 45)),
            onReset: () => controller.updateEraserSize(25.0),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Remove Object',
            onPressed: state.eraserPoints.isNotEmpty ? () => controller.applyEraser() : null,
          ),
        ],
      ),
    );
  }

  Widget _buildStickerPanel(BuildContext context, WidgetRef ref, EditorState state) {
    final controller = ref.read(editorControllerProvider.notifier);
    final stickers = ['🔥', '✨', '❤️', '😎', '💡', '🚀', '💯', '🌈', '🎉', '🌟', '💎', '🎨'];

    return _buildBottomTray(
      title: 'Stickers',
      onClose: () => setState(() => _isStickerOpen = false),
      child: SizedBox(
        height: 150,
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 6,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          itemCount: stickers.length,
          itemBuilder: (context, index) {
            return GestureDetector(
              onTap: () {
                HapticFeedback.mediumImpact();
                controller.addSticker(stickers[index]);
                setState(() => _isStickerOpen = false);
              },
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.bg0,
                  borderRadius: BorderRadius.circular(AppRadius.r12),
                  border: Border.all(color: AppColors.stroke),
                ),
                alignment: Alignment.center,
                child: Text(stickers[index], style: const TextStyle(fontSize: 28)),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLayerItem(BuildContext context, WidgetRef ref, Layer layer, bool isSelected, double width, double height) {
    final controller = ref.read(editorControllerProvider.notifier);

    return Positioned(
      left: layer.position.dx * width,
      top: layer.position.dy * height,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 1. Content with Padding to ensure hit testing works for controls outside the visual content
            Padding(
              padding: const EdgeInsets.all(50), // Generous padding for controls & rotation overflow
              child: Transform.rotate(
                angle: layer.rotation,
                child: Transform.scale(
                  scale: layer.scale,
                  child: Opacity(
                    opacity: layer.opacity,
                    child: _buildAnimatedLayer(layer),
                  ),
                ),
              ),
            ),

            // 2. Control: Delete Button (Cross)
            if (isSelected)
              Positioned(
                // Positioned relative to the padded container
                // 50px padding means top/right: 0 is 50px away from the content
                top: 0, 
                right: 0,
                child: Transform.rotate(
                  angle: layer.rotation,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      debugPrint('Delete layer button tapped for ID: ${layer.id}');
                      HapticFeedback.heavyImpact();
                      controller.removeLayer(layer.id);
                    },
                    child: Container(
                      width: 60, // Even larger hit area for reliability
                      height: 60,
                      alignment: Alignment.center,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0068FF),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black26, 
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            )
                          ],
                        ),
                        child: const Icon(Icons.close, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedLayer(Layer layer) {
     Widget content = _buildLayerContent(layer);
     
     if (layer.animationType == LayerAnimationType.none) return content;
     
     // Apply Flutter Animate effects
     Animate effects = content.animate(onPlay: (controller) {
       if (layer.isLooping) controller.repeat();
     });
     
     final duration = layer.animationDuration;
     
     switch (layer.animationType) {
       case LayerAnimationType.fade:
         effects = effects.fadeIn(duration: duration);
         break;
       case LayerAnimationType.scale:
         effects = effects.scale(duration: duration);
         break;
       case LayerAnimationType.slide:
         effects = effects.slide(duration: duration, begin: const Offset(-1, 0));
         break;
       case LayerAnimationType.typewriter:
         // Typewriter requires specific handling or a simpler effect for now
         // Using a simple shimmer or fade as fallback + custom if needed
         effects = effects.fadeIn(duration: duration); 
         break;
       case LayerAnimationType.shake:
         effects = effects.shake(duration: duration);
         break;
       case LayerAnimationType.pulse:
         effects = effects.scale(duration: duration, begin: const Offset(1,1), end: const Offset(1.1, 1.1));
         break;
       case LayerAnimationType.shimmer:
         effects = effects.shimmer(duration: duration);
         break;
       default:
         break;
     }
     
     return effects;
  }

  Widget _buildLayerContent(Layer layer) {
    switch (layer.type) {
      case LayerType.text:
        final style =  layer.fontFamily != null 
            ? GoogleFonts.getFont(layer.fontFamily!) 
            : const TextStyle();
            
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: layer.backgroundColor != null 
             ? BoxDecoration(
                 color: Color(layer.backgroundColor!),
                 borderRadius: BorderRadius.circular(8),
               )
             : null,
          child: Text(
            layer.content,
            textScaler: TextScaler.noScaling,
            style: style.copyWith(
              color: Color(layer.color ?? Colors.white.value),
              fontSize: layer.fontSize ?? 24,
              letterSpacing: layer.letterSpacing,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Colors.black.withOpacity(0.5), blurRadius: 4)],
            ),
          ),
        );
      case LayerType.sticker:
        return Text(
          layer.content,
          style: const TextStyle(fontSize: 48),
        );
      case LayerType.image:
        return Image.file(
          File(layer.content),
          width: 150,
          fit: BoxFit.contain,
        );
      case LayerType.audio:
        return const Icon(Icons.audiotrack, size: 48, color: AppColors.accent);
    }
  }

  void _showAddTextDialog(BuildContext context, EditorController controller) {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Text'),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Enter text...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (textController.text.isNotEmpty) {
                controller.addTextLayer(textController.text);
              }
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
  void _showTextEditor(BuildContext context, Layer layer) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TextEditorSheet(
        layer: layer,
        onClose: () => Navigator.pop(context),
      ),
    );
  }

  String? _findLayerAtPosition(Offset localPosition, double parentWidth, double parentHeight) {
      final state = ref.read(editorControllerProvider);
      
      // If a layer is selected, check its "Control Boundary" first (Stickiness)
      if (state.selectedLayerId != null) {
        final selectedLayer = state.layers.cast<Layer?>().firstWhere((l) => l?.id == state.selectedLayerId, orElse: () => null);
        if (selectedLayer != null) {
          final layerCx = selectedLayer.position.dx * parentWidth;
          final layerCy = selectedLayer.position.dy * parentHeight;
          
          // Size estimation (same as below but with extra "control" padding)
          double w = 100.0; double h = 100.0;
          if (selectedLayer.type == LayerType.image) { w = 150.0; h = 150.0; }
          else if (selectedLayer.type == LayerType.text) { w = selectedLayer.content.length * 15.0 + 20; h = 40.0; }
          else if (selectedLayer.type == LayerType.sticker) { w = 60.0; h = 60.0; }

          final double controlPadding = 80.0; // Increased even more for maximum "stickiness"
          final Rect controlRect = Rect.fromCenter(
            center: Offset(layerCx, layerCy),
            width: (w * selectedLayer.scale) + controlPadding,
            height: (h * selectedLayer.scale) + controlPadding,
          );

          if (controlRect.contains(localPosition)) {
            return selectedLayer.id;
          }
        }
      }

      // SOP: Collect all candidates (Standard + Fat Finger)
      List<Map<String, dynamic>> candidates = [];

      for (final layer in state.layers) {
        // Calculate Layer Center in local pixels
        final layerCx = layer.position.dx * parentWidth;
        final layerCy = layer.position.dy * parentHeight;
        
        // Size estimation
        double w = 100.0;
        double h = 100.0;
        if (layer.type == LayerType.image) {
           w = 150.0; h = 150.0;
        } else if (layer.type == LayerType.text) {
           w = layer.content.length * 15.0 + 20; 
           h = 40.0;
        } else if (layer.type == LayerType.sticker) {
           w = 60.0; h = 60.0;
        }
        
        // SOP: "Fat Finger" Offset (Padding)
        // Inflate hit area by 20px
        final double padding = 20.0; 
        final double hitW = (w * layer.scale) + padding;
        final double hitH = (h * layer.scale) + padding;

        final Rect hitRect = Rect.fromCenter(
          center: Offset(layerCx, layerCy), 
          width: hitW, 
          height: hitH
        );
        
        if (hitRect.contains(localPosition)) {
          // Calculate area for precision ranking
          final area = hitW * hitH;
          candidates.add({
            'id': layer.id,
            'area': area,
            'index': state.layers.indexOf(layer), // Tie-breaker: Z-index (topmost first)
          });
        }
      }

      if (candidates.isEmpty) return null;

      // SOP 4: Pick the item with the smallest area (precision)
      // If areas are similar, pick the one on top (higher index).
      candidates.sort((a, b) {
        final double areaA = a['area'];
        final double areaB = b['area'];
        if ((areaA - areaB).abs() < 1000) { // If areas are roughly same, prefer top-most
           return (b['index'] as int).compareTo(a['index'] as int);
        }
        return areaA.compareTo(areaB); // Prefer smaller items (precision click)
      });
      
      return candidates.first['id'] as String;
  }


  Widget _buildTimelineTrack(String label, IconData icon, double totalDuration, double pixelsPerSecond, List<Layer> trackLayers, String? selectedId, EditorController controller) {
    final isLongPressed = _longPressedTrack == label;

    return GestureDetector(
      onLongPressStart: (_) {
        HapticFeedback.mediumImpact();
        setState(() => _longPressedTrack = label);
      },
      onLongPressEnd: (_) {
        setState(() => _longPressedTrack = null);
      },
      child: Container(
        width: totalDuration * pixelsPerSecond,
        height: 60,
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.bg1,
          borderRadius: BorderRadius.circular(AppRadius.r8),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Stack(
          children: [
            // Track Background / Icon
            Positioned(
              left: 12,
              top: 0,
              bottom: 0,
              child: Icon(icon, color: Colors.white.withOpacity(0.05), size: 32),
            ),
            
            // Actual Clips
            ...() {
              final sorted = List<Layer>.from(trackLayers)..sort((a,b) => a.startTime.compareTo(b.startTime));
              final widgets = <Widget>[];
              for (int i = 0; i < sorted.length; i++) {
                final layer = sorted[i];
                widgets.add(_buildClip(layer, pixelsPerSecond, layer.id == selectedId, controller));
                
                if (i < sorted.length - 1) {
                  final nextLayer = sorted[i+1];
                  final gap = nextLayer.startTime - (layer.startTime + layer.clipDuration);
                  if (gap.abs() < 0.1) {
                    widgets.add(_buildTransitionButton(layer, pixelsPerSecond));
                  }
                }
              }
              return widgets;
            }(),
          ],
        ),
      ).animate(target: isLongPressed ? 1 : 0).scale(begin: const Offset(1,1), end: const Offset(1.02, 1.02), duration: 250.ms),
    );
  }


  Widget _buildSpeedPanel(BuildContext context, WidgetRef ref, EditorState state, EditorController controller) {
    final selectedLayer = state.layers.firstWhere((l) => l.id == state.selectedLayerId, orElse: () => state.layers.first);
    
    return _buildBottomTray(
      title: 'Speed',
      onClose: () => setState(() => _isSpeedPanelOpen = false),
      child: Column(
        children: [
          SliderRow(
            label: 'Multiplier',
            value: (selectedLayer.speed - 0.1) / 4.9, // Normalize 0.1-5.0 to 0-1
            onChanged: (val) {
              final actualSpeed = 0.1 + (val * 4.9);
              controller.updateLayerSpeed(selectedLayer.id, actualSpeed);
            },
            onReset: () => controller.updateLayerSpeed(selectedLayer.id, 1.0),
          ),
          Text('${selectedLayer.speed.toStringAsFixed(1)}x', style: AppText.caption),
        ],
      ),
    );
  }

  Widget _buildVolumePanel(BuildContext context, WidgetRef ref, EditorState state, EditorController controller) {
    final selectedLayer = state.layers.firstWhere((l) => l.id == state.selectedLayerId, orElse: () => state.layers.first);

    return _buildBottomTray(
      title: 'Volume',
      onClose: () => setState(() => _isVolumePanelOpen = false),
      child: Column(
        children: [
          SliderRow(
            label: 'Level',
            value: selectedLayer.volume,
            onChanged: (val) => controller.updateLayerVolume(selectedLayer.id, val),
            onReset: () => controller.updateLayerVolume(selectedLayer.id, 1.0),
          ),
          Text('${(selectedLayer.volume * 100).toInt()}%', style: AppText.caption),
        ],
      ),
    );
  }

  Widget _buildAnimationPanel(BuildContext context, WidgetRef ref, EditorState state, EditorController controller) {
    final selectedLayer = state.layers.firstWhere((l) => l.id == state.selectedLayerId, orElse: () => state.layers.first);

    return _buildBottomTray(
      title: 'Animation',
      onClose: () => setState(() => _isAnimationPanelOpen = false),
      child: SizedBox(
        height: 80,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: LayerAnimationType.values.map((type) {
            return ToolTile(
              icon: _getAnimationIcon(type),
              label: type.name.toUpperCase(),
              onTap: () {
                controller.updateLayerAnimation(id: selectedLayer.id, type: type);
              },
              isActive: selectedLayer.animationType == type,
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildClip(Layer layer, double pixelsPerSecond, bool isSelected, EditorController controller) {
    final width = layer.clipDuration * pixelsPerSecond;
    final left = layer.startTime * pixelsPerSecond;

    return Positioned(
      left: left,
      top: 4,
      bottom: 4,
      child: GestureDetector(
        onTap: () => controller.selectLayer(layer.id),
        onHorizontalDragUpdate: (details) {
          final deltaSeconds = details.delta.dx / pixelsPerSecond;
          controller.updateLayerStartTime(layer.id, layer.startTime + deltaSeconds);
        },
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.accent.withOpacity(0.8) : AppColors.bg2,
            borderRadius: BorderRadius.circular(AppRadius.r8),
            border: isSelected ? Border.all(color: Colors.white, width: 2) : Border.all(color: AppColors.stroke),
            boxShadow: isSelected ? [
              BoxShadow(color: AppColors.accent.withOpacity(0.4), blurRadius: 10),
            ] : null,
          ),
          alignment: Alignment.centerLeft,
          child: Stack(
            children: [
              // Audio Waveform
              if (layer.type == LayerType.audio)
                _buildAudioWaveform(width),
              
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 12.0),
                  child: Text(
                    layer.type == LayerType.text ? layer.content : layer.type.name.toUpperCase(),
                    style: AppText.caption.copyWith(
                      color: Colors.white, 
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              // Trim Handles (Visible only if selected)
              if (isSelected) ...[
                // Left Handle
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onHorizontalDragUpdate: (details) {
                      final delta = details.delta.dx / pixelsPerSecond;
                      controller.updateLayerStartTime(layer.id, layer.startTime + delta);
                      controller.updateLayerDuration(layer.id, layer.clipDuration - delta);
                    },
                    child: Container(
                      width: 12,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.horizontal(left: Radius.circular(AppRadius.r8)),
                      ),
                      child: const Center(child: Icon(Icons.drag_indicator, size: 8, color: AppColors.bg0)),
                    ),
                  ),
                ),
                // Right Handle
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onHorizontalDragUpdate: (details) {
                      final delta = details.delta.dx / pixelsPerSecond;
                      controller.updateLayerDuration(layer.id, layer.clipDuration + delta);
                    },
                    child: Container(
                      width: 12,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.horizontal(right: Radius.circular(AppRadius.r8)),
                      ),
                      child: const Center(child: Icon(Icons.drag_indicator, size: 8, color: AppColors.bg0)),
                    ),
                  ),
                ),
              ],
              // Keyframe Diamonds
              if (isSelected)
                ...layer.keyframes.map((k) {
                  return Positioned(
                    left: k.time * pixelsPerSecond,
                    top: 15,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.rectangle,
                      ),
                    ).animate().rotate(begin: 0, end: 0.125), // Diamond shape
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransitionButton(Layer layer, double pixelsPerSecond) {
    final left = (layer.startTime + layer.clipDuration) * pixelsPerSecond - 10;
    return Positioned(
      left: left,
      top: 20,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() {
            _selectedTransitionLayerId = layer.id;
            _isTransitionPanelOpen = true;
          });
        },
        child: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 2)],
          ),
          child: const Icon(Icons.add, size: 14, color: Colors.black),
        ),
      ),
    );
  }

  Widget _buildTransitionPanel(BuildContext context, WidgetRef ref, EditorState state, EditorController controller) {
    if (_selectedTransitionLayerId == null) return const SizedBox();
    final layer = state.layers.firstWhere((l) => l.id == _selectedTransitionLayerId, orElse: () => state.layers.first);

    return _buildBottomTray(
      title: 'Transition',
      onClose: () => setState(() => _isTransitionPanelOpen = false),
      child: SizedBox(
        height: 80,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: TransitionType.values.map((type) {
            return ToolTile(
              icon: _getTransitionIcon(type),
              label: type.name.toUpperCase(),
              onTap: () => controller.updateLayerTransitionOut(layer.id, type),
              isActive: layer.transitionOut == type,
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildModeOption({
    required IconData icon,
    required String label,
    String? subtitle,
    required VoidCallback onTap,
    required bool isActive,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? AppColors.accent.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.r12),
          border: Border.all(color: isActive ? AppColors.accent : AppColors.stroke),
        ),
        child: Row(
          children: [
            Icon(icon, color: isActive ? AppColors.accent : AppColors.textPrimary, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: AppText.body.copyWith(
                    color: isActive ? AppColors.accent : AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  )),
                  if (subtitle != null)
                    Text(subtitle, style: AppText.caption.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            if (isActive)
              const Icon(Icons.check_circle, color: AppColors.accent, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioWaveform(double width) {
    return Positioned.fill(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate((width / 4).toInt(), (index) {
          final height = 10 + (index % 3) * 6.0;
          return Container(
            width: 2,
            height: height,
            decoration: BoxDecoration(
              color: AppColors.accent.withOpacity(0.3),
              borderRadius: BorderRadius.circular(1),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBottomTray({required String title, required VoidCallback onClose, required Widget child}) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: const BoxDecoration(
          color: AppColors.bg1,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r24)),
          border: Border(top: BorderSide(color: AppColors.stroke)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: AppText.h2),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textPrimary),
                  onPressed: onClose,
                ),
              ],
            ),
            const SizedBox(height: 16),
            child,
            const SizedBox(height: 20),
          ],
        ),
      ),
    ).animate().slideY(begin: 1.0, end: 0.0, duration: 250.ms, curve: Curves.easeOut);
  }

  IconData _getAnimationIcon(LayerAnimationType type) {
    switch (type) {
      case LayerAnimationType.none: return Icons.block;
      case LayerAnimationType.fade: return Icons.blur_on;
      case LayerAnimationType.scale: return Icons.zoom_in;
      case LayerAnimationType.slide: return Icons.trending_flat;
      case LayerAnimationType.typewriter: return Icons.keyboard;
      case LayerAnimationType.shake: return Icons.vibration;
      case LayerAnimationType.pulse: return Icons.favorite;
      case LayerAnimationType.shimmer: return Icons.auto_awesome;
    }
  }

  IconData _getTransitionIcon(TransitionType type) {
    switch (type) {
      case TransitionType.none: return Icons.block;
      case TransitionType.fade: return Icons.wb_sunny_outlined;
      case TransitionType.dissolve: return Icons.grain;
      case TransitionType.wipe: return Icons.cleaning_services;
      case TransitionType.slide: return Icons.chevron_right;
    }
  }

  String _formatTime(double seconds) {
    int mins = seconds ~/ 60;
    int secs = (seconds % 60).toInt();
    return "${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";
  }

  Future<void> _onAutoCutPressed() async {
    final picker = ImagePicker();
    // SOP 1: Multi-select gallery picker
    // Limit selection is manual check after pick
    final List<XFile> images = await picker.pickMultiImage();
    
    if (images.length < 2) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Select at least 2 photos for AutoCut")));
       return;
    }
    if (images.length > 10) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Select max 10 photos")));
       return;
    }
    
    if (mounted) {
       Navigator.push(
         context, 
         MaterialPageRoute(builder: (_) => AutoCutPreviewScreen(assetPaths: images.map((e) => e.path).toList()))
       );
    }
  }

  void _showExportSheet(BuildContext context, WidgetRef ref, EditorState state, EditorController controller) {
    String selectedFormat = 'png';
    int selectedQuality = 100;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.bg1,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Export Settings', style: AppText.h2),
              const SizedBox(height: 24),
              Text('Format', style: AppText.body.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                children: ['png', 'jpg', 'webp'].map((format) {
                  final isSelected = selectedFormat == format;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(format.toUpperCase()),
                      selected: isSelected,
                      onSelected: (val) => setModalState(() => selectedFormat = format),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Text('Quality', style: AppText.body.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                children: [80, 100].map((q) {
                  final isSelected = selectedQuality == q;
                  final label = q == 100 ? 'High' : 'Standard';
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: isSelected,
                      onSelected: (val) => setModalState(() => selectedQuality = q),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 40),
              PrimaryButton(
                label: 'Export Now',
                onPressed: () {
                  Navigator.pop(context);
                  controller.exportImage(format: selectedFormat, quality: selectedQuality);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScissorsSelectionOverlay(BuildContext context, WidgetRef ref, EditorState editorState, EditorController controller) {
    return GestureDetector(
      onPanStart: (details) => controller.addScissorsPoint(details.localPosition),
      onPanUpdate: (details) => controller.addScissorsPoint(details.localPosition),
      onPanEnd: (_) => controller.finalizeScissorsSelection(),
      child: Stack(
        children: [
          Container(color: Colors.black26),
          CustomPaint(
            painter: LassoPainter(editorState.scissorsPoints),
            size: Size.infinite,
          ),
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
              ),
              child: Row(
                children: [
                   const Icon(Icons.content_cut, color: Color(0xFF0068FF)),
                   const SizedBox(width: 12),
                   const Expanded(
                     child: Text(
                       "Draw around an object to cut it",
                       style: TextStyle(color: Color(0xFF0D1216), fontSize: 13, fontWeight: FontWeight.bold),
                     ),
                   ),
                   IconButton(
                     icon: const Icon(Icons.close, size: 20),
                     onPressed: () => controller.toggleScissors(),
                   ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0068FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  "Release to Cut",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRelightingOverlay(BuildContext context, WidgetRef ref, EditorState editorState, EditorController controller) {
    return Stack(
      children: [
        if (editorState.lightSourcePosition != null)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: RelightingPainter(
                  lightPos: editorState.lightSourcePosition!,
                ),
                size: Size.infinite,
              ),
            ),
          ),
          
        if (editorState.lightSourcePosition != null)
           Positioned(
             left: editorState.lightSourcePosition!.dx - 25,
             top: editorState.lightSourcePosition!.dy - 25,
             child: GestureDetector(
               onPanUpdate: (details) {
                 controller.updateLightSource(editorState.lightSourcePosition! + details.delta);
               },
               child: Container(
                 width: 50,
                 height: 50,
                 decoration: BoxDecoration(
                   color: const Color(0xFF0068FF).withOpacity(0.3),
                   shape: BoxShape.circle,
                   border: Border.all(color: const Color(0xFF0068FF), width: 2),
                 ),
                 child: const Icon(Icons.wb_sunny, color: Colors.white, size: 30),
               ),
             ),
           ),

        Positioned(
          top: 20,
          left: 20,
          right: 20,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
            ),
            child: Row(
              children: [
                 const Icon(Icons.wb_sunny, color: Color(0xFF0068FF)),
                 const SizedBox(width: 12),
                 const Expanded(
                   child: Text(
                     "Drag the Sun to change lighting",
                     style: TextStyle(color: Color(0xFF0D1216), fontSize: 13, fontWeight: FontWeight.bold),
                   ),
                 ),
                 IconButton(
                   icon: const Icon(Icons.close, size: 20),
                   onPressed: () => controller.toggleRelighting(),
                 ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMagicEraserOverlay(BuildContext context, WidgetRef ref, EditorState editorState, EditorController controller) {
    return GestureDetector(
      onPanStart: (details) => controller.addMagicEraserPoint(details.localPosition),
      onPanUpdate: (details) => controller.addMagicEraserPoint(details.localPosition),
      onPanEnd: (_) => controller.finalizeMagicEraser(),
      child: Stack(
        children: [
          Container(color: Colors.black26),
          
          CustomPaint(
            painter: MagicEraserPainter(editorState.magicEraserPoints),
            size: Size.infinite,
          ),
          
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
              ),
              child: Row(
                children: [
                   const Icon(Icons.auto_fix_high, color: Color(0xFF0068FF)),
                   const SizedBox(width: 12),
                   const Expanded(
                     child: Text(
                       "Circle an object to remove it",
                       style: TextStyle(color: Color(0xFF0D1216), fontSize: 13, fontWeight: FontWeight.bold),
                     ),
                   ),
                   IconButton(
                     icon: const Icon(Icons.close, size: 20),
                     onPressed: () => controller.toggleMagicEraser(),
                   ),
                ],
              ),
            ),
          ),

          if (editorState.isProcessing)
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0068FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    "Generative Fill Active...",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStyleTransferOverlay(BuildContext context, WidgetRef ref, EditorState editorState, EditorController controller) {
    return Stack(
      children: [
        // Style Selection Bar
        Positioned(
          top: 20,
          left: 0,
          right: 0,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildStyleItem(
                  "Original",
                  Colors.grey,
                  editorState.selectedStyleId == null,
                  () => controller.clearStyle(),
                ),
                ...StyleTransferService.presets.map((preset) {
                  return _buildStyleItem(
                    preset.name,
                    preset.previewColor,
                    editorState.selectedStyleId == preset.id,
                    () => controller.applyStyle(preset.id, preset.matrix),
                  );
                }),
              ],
            ),
          ),
        ),

        // Comparison Button
        Positioned(
          bottom: 40,
          left: 0,
          right: 0,
          child: Center(
            child: GestureDetector(
              onPanStart: (_) => setState(() => _isComparing = true),
              onPanEnd: (_) => setState(() => _isComparing = false),
              onLongPressStart: (_) => setState(() => _isComparing = true),
              onLongPressEnd: (_) => setState(() => _isComparing = false),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0068FF),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10)],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.compare, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text(
                      "Hold to Compare",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        
        // Close Button
        Positioned(
          top: 100,
          right: 20,
          child: CircleAvatar(
            backgroundColor: Colors.white,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.black),
              onPressed: () => controller.toggleStyleTransfer(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStyleItem(String name, Color color, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        width: 80,
        child: Column(
          children: [
            Container(
              height: 60,
              width: 60,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
                border: isSelected ? Border.all(color: const Color(0xFF0068FF), width: 3) : null,
                boxShadow: [if (isSelected) BoxShadow(color: const Color(0xFF0068FF).withOpacity(0.4), blurRadius: 8)],
              ),
              child: isSelected ? const Icon(Icons.check, color: Colors.white) : null,
            ),
            const SizedBox(height: 6),
            Text(
              name,
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class CheckerboardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.05);
    const double step = 20;
    for (double i = 0; i < size.width; i += step * 2) {
      for (double j = 0; j < size.height; j += step * 2) {
        canvas.drawRect(Rect.fromLTWH(i, j, step, step), paint);
        canvas.drawRect(Rect.fromLTWH(i + step, j + step, step, step), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MagicEraserPainter extends CustomPainter {
  final List<Offset> points;
  MagicEraserPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = const Color(0xFF0068FF).withOpacity(0.6)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant MagicEraserPainter oldDelegate) => true;
}

class EraserPainter extends CustomPainter {
  final List<Offset?> points;
  final double strokeWidth;
  EraserPainter({required this.points, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.red.withValues(alpha: 0.5)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, paint);
      }
    }
  }

  @override
  bool shouldRepaint(EraserPainter oldDelegate) => true;
}

class LassoPainter extends CustomPainter {
  final List<Offset> points;
  LassoPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant LassoPainter oldDelegate) => true;
}

class RelightingPainter extends CustomPainter {
  final Offset lightPos;
  RelightingPainter({required this.lightPos});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..blendMode = BlendMode.softLight;
    canvas.drawCircle(lightPos, size.width * 0.8, Paint()
      ..shader = RadialGradient(colors: [Colors.white.withOpacity(0.4), Colors.transparent])
      .createShader(Rect.fromCircle(center: lightPos, radius: size.width * 0.8))
      ..blendMode = BlendMode.overlay);
  }

  @override
  bool shouldRepaint(covariant RelightingPainter oldDelegate) => oldDelegate.lightPos != lightPos;
}

