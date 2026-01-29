import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../processing/services/autocut_service.dart';

class AutoCutPreviewScreen extends ConsumerStatefulWidget {
  final List<String> assetPaths;

  const AutoCutPreviewScreen({super.key, required this.assetPaths});

  @override
  ConsumerState<AutoCutPreviewScreen> createState() => _AutoCutPreviewScreenState();
}

class _AutoCutPreviewScreenState extends ConsumerState<AutoCutPreviewScreen> {
  List<AutoCutClip>? _script;
  bool _isLoading = true;
  int _currentClipIndex = 0;
  
  @override
  void initState() {
    super.initState();
    _generateAutoCut();
  }

  Future<void> _generateAutoCut() async {
    final service = ref.read(autoCutServiceProvider);
    // Simulate processing time
    await Future.delayed(const Duration(seconds: 1));
    final script = await service.generateScript(widget.assetPaths);
    if (mounted) {
      setState(() {
        _script = script;
        _isLoading = false;
        _startPlayback();
      });
    }
  }

  void _startPlayback() async {
    if (_script == null || _script!.isEmpty) return;
    
    // Very basic slideshow simulation loop
    while (mounted) {
       for (int i = 0; i < _script!.length; i++) {
         if (!mounted) return;
         setState(() => _currentClipIndex = i);
         await Future.delayed(Duration(milliseconds: (_script![i].duration * 1000).toInt()));
       }
    }
  }

  @override
  Widget build(BuildContext context) {
    // SOP 3: Canva-Style Preview Interface
    // White Background
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Color(0xFF0D1216)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "AutoCut Preview", 
          style: TextStyle(color: Color(0xFF0D1216), fontWeight: FontWeight.bold)
        ),
        centerTitle: true,
        actions: [
          TextButton(
             onPressed: () {
               // Export Handler
             },
             child: const Text("Export", style: TextStyle(color: Color(0xFF0068FF), fontWeight: FontWeight.bold))
          )
        ],
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0068FF)))
          : Column(
            children: [
               // Main Preview Area (9:16 approx)
               Expanded(
                 child: Container(
                   margin: const EdgeInsets.all(16),
                   decoration: BoxDecoration(
                     color: Colors.black,
                     borderRadius: BorderRadius.circular(16),
                     boxShadow: [
                       BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))
                     ]
                   ),
                   child: ClipRRect(
                     borderRadius: BorderRadius.circular(16),
                     child: _script == null || _script!.isEmpty 
                         ? const Center(child: Text("No Script Generated", style: TextStyle(color: Colors.white)))
                         : Stack(
                            fit: StackFit.expand,
                            children: [
                               // Display current clip asset
                               Image.file(
                                 File(_script![_currentClipIndex].assetPath),
                                 fit: BoxFit.cover,
                               ),
                               // Simulation of "Transition" or Zoom
                               if (_script![_currentClipIndex].transitionType == 'zoom_in')
                                  const Center(child: Icon(Icons.zoom_in_map, color: Colors.white54, size: 48)),
                                  
                               // Debug overlay
                               Positioned(
                                 bottom: 10, left: 10,
                                 child: Container(
                                   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                   color: Colors.black54,
                                   child: Text(
                                     "Clip ${_currentClipIndex + 1}/${_script!.length} • ${( _script![_currentClipIndex].duration).toStringAsFixed(1)}s",
                                     style: const TextStyle(color: Colors.white, fontSize: 10),
                                   ),
                                 ),
                               ),
                            ],
                         ),
                   ),
                 ),
               ),
               
               // Controls
               Container(
                 padding: const EdgeInsets.all(24),
                 decoration: BoxDecoration(
                   color: Colors.white,
                   border: Border(top: BorderSide(color: Colors.grey.shade200)),
                 ),
                 child: Column(
                   children: [
                     // Intensity Slider
                     Row(
                       children: [
                         const Icon(Icons.speed, color: Colors.grey, size: 20),
                         const SizedBox(width: 12),
                         Expanded(
                           child: Slider(
                             value: 0.5, 
                             onChanged: (v) {},
                             activeColor: const Color(0xFF0068FF), // Purple Track
                             thumbColor: Colors.white, // White Thumb
                             inactiveColor: Colors.grey.shade200,
                           ),
                         ),
                       ],
                     ),
                     const SizedBox(height: 24),
                     // Action Buttons
                     SizedBox(
                       width: double.infinity,
                       height: 50,
                       child: FilledButton.icon(
                         onPressed: () {
                           // Open in Timeline Handler
                         },
                         icon: const Icon(Icons.edit_note),
                         label: const Text("Open in Timeline"),
                         style: FilledButton.styleFrom(
                           backgroundColor: const Color(0xFF0068FF), // Purple
                           foregroundColor: Colors.white,
                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                         ),
                       ),
                     ),
                   ],
                 ),
               ),
            ],
          ),
    );
  }
}
