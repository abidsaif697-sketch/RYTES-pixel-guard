import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pixel_guard_editor/features/collage/application/collage_controller.dart';
import 'package:pixel_guard_editor/features/collage/services/collage_service.dart';

class CollageEditorScreen extends ConsumerStatefulWidget {
  const CollageEditorScreen({super.key});

  @override
  ConsumerState<CollageEditorScreen> createState() => _CollageEditorScreenState();
}

class _CollageEditorScreenState extends ConsumerState<CollageEditorScreen> {
  final GlobalKey _collageKey = GlobalKey();
  bool _isExporting = false;

  Future<void> _exportCollage() async {
    setState(() => _isExporting = true);
    
    try {
      // SOP: Wait for frame to ensure all images are decoded
      await Future.delayed(const Duration(milliseconds: 200));

      final boundary = _collageKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception("Could not find RepaintBoundary");

      // High Quality Export (PixelRatio 3.0)
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      
      if (byteData == null) throw Exception("Could not convert image to bytes");

      final Uint8List pngBytes = byteData.buffer.asUint8List();

      final directory = await getTemporaryDirectory();
      final String path = '${directory.path}/collage_${DateTime.now().millisecondsSinceEpoch}.png';
      final File imgFile = File(path);
      await imgFile.writeAsBytes(pngBytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Collage Exported to: $path'),
            backgroundColor: const Color(0xFF0068FF), // Canva Teal
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export Failed: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(collageControllerProvider);
    final controller = ref.read(collageControllerProvider.notifier);

    return Scaffold(
      backgroundColor: Colors.white, // Canva Base
      appBar: AppBar(
        title: const Text('Collage Maker', style: TextStyle(color: Color(0xFF0D1216))),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Color(0xFF0D1216)),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: _isExporting 
              ? const Center(child: Padding(
                padding: EdgeInsets.all(8.0),
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0068FF))),
              ))
              : FilledButton(
                onPressed: _exportCollage,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0068FF), // Purple
                ),
                child: const Text('Export'),
              ),
          )
        ],
      ),
      body: Column(
        children: [
          // Canvas
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1.0, // Default Square for now
                child: Container(
                  margin: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20)
                    ]
                  ),
                  child: RepaintBoundary(
                    key: _collageKey,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final height = constraints.maxHeight;

                        return Stack(
                          children: state.cells.map((cell) {
                            // Calculate absolute rect
                            final rect = Rect.fromLTWH(
                              cell.normalizedBounds.left * width,
                              cell.normalizedBounds.top * height,
                              cell.normalizedBounds.width * width,
                              cell.normalizedBounds.height * height,
                            );

                            // Apply Padding
                            final paddedRect = rect.deflate(state.padding); // Simple deflation

                            return Positioned.fromRect(
                              rect: paddedRect,
                              child: GestureDetector(
                                onTap: () async {
                                  final picker = ImagePicker();
                                  final image = await picker.pickImage(source: ImageSource.gallery);
                                  if (image != null) {
                                    controller.updateCellImage(cell.id, image.path);
                                  }
                                },
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(state.cornerRadius),
                                  child: Container(
                                    color: Colors.grey.shade100,
                                    child: cell.imagePath == null
                                        ? const Center(child: Icon(Icons.add_photo_alternate, color: Colors.grey))
                                        : Image.file(
                                            File(cell.imagePath!),
                                            fit: BoxFit.cover,
                                          ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          // Controls
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Layouts", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 60,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _buildTemplateButton(context, controller, CollageTemplateType.grid2x2, Icons.grid_view, state.activeTemplate),
                      _buildTemplateButton(context, controller, CollageTemplateType.splitVertical, Icons.vertical_split, state.activeTemplate),
                      _buildTemplateButton(context, controller, CollageTemplateType.splitHorizontal, Icons.horizontal_split, state.activeTemplate),
                      _buildTemplateButton(context, controller, CollageTemplateType.threeBand, Icons.view_column, state.activeTemplate),
                      _buildTemplateButton(context, controller, CollageTemplateType.mix1plus2, Icons.dashboard, state.activeTemplate),
                    ],
                  ),
                ),
                const Divider(height: 30),
                Row(
                  children: [
                    const Icon(Icons.space_bar, size: 20),
                    Expanded(
                      child: Slider(
                        value: state.padding,
                        min: 0, max: 20,
                        activeColor: const Color(0xFF0068FF),
                        onChanged: (v) => controller.updatePadding(v),
                      ),
                    ),
                    const SizedBox(width: 16),
                    const Icon(Icons.rounded_corner, size: 20),
                    Expanded(
                      child: Slider(
                        value: state.cornerRadius,
                        min: 0, max: 50,
                        activeColor: const Color(0xFF0068FF), // Teal for border/radius
                        onChanged: (v) => controller.updateCornerRadius(v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTemplateButton(BuildContext context, CollageController controller, CollageTemplateType type, IconData icon, CollageTemplateType active) {
    final isActive = type == active;
    return GestureDetector(
      onTap: () => controller.applyTemplate(type),
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF0068FF).withOpacity(0.1) : Colors.transparent,
          border: Border.all(color: isActive ? const Color(0xFF0068FF) : Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: isActive ? const Color(0xFF0068FF) : Colors.black54),
      ),
    );
  }
}
