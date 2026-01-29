import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pixel_guard_editor/features/processing/services/ai_expand_service.dart';

class AiExpandScreen extends ConsumerStatefulWidget {
  final String imagePath;

  const AiExpandScreen({super.key, required this.imagePath});

  @override
  ConsumerState<AiExpandScreen> createState() => _AiExpandScreenState();
}

class _AiExpandScreenState extends ConsumerState<AiExpandScreen> {
  double _selectedRatio = 9 / 16;
  bool _isProcessing = false;
  List<String>? _results;
  int _selectedResultIndex = 0;

  void _generateExpansion() async {
    setState(() {
      _isProcessing = true;
      _results = null;
    });

    final results = await ref.read(aiExpandServiceProvider).expandImage(
      originalPath: widget.imagePath, 
      targetAspectRatio: _selectedRatio
    );

    if (mounted) {
      setState(() {
        _isProcessing = false;
        _results = results;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Canva Base
      appBar: AppBar(
        title: const Text('AI Expand', style: TextStyle(color: Color(0xFF0D1216))),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Color(0xFF0D1216)),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: FilledButton(
              onPressed: _results != null ? () {
                 // Return the selected result
                 Navigator.pop(context, _results![_selectedResultIndex]);
              } : null,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0068FF), // Purple
              ),
              child: const Text('Apply'),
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
                aspectRatio: _selectedRatio,
                child: Container(
                  margin: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20)
                    ]
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                       // Result Layer (if ready)
                       if (_results != null)
                          Image.file(File(_results![_selectedResultIndex]), fit: BoxFit.cover),
                          
                       // Original Layer (Centered) - Show during config or overlay
                       // In real outpainting, the original is part of the result. 
                       // For this UI demo, if no result, we center the original image
                       if (_results == null)
                         Center(
                           child: Image.file(File(widget.imagePath), fit: BoxFit.contain),
                         ),

                       // Scanning Laser Effect (SOP 4)
                       if (_isProcessing)
                         const Positioned.fill(
                           child: _ScanningLaser(),
                         ),
                    ],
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
                if (_results == null && !_isProcessing) ...[
                  const Text("Target Ratio", style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildRatioButton("9:16", 9/16),
                      _buildRatioButton("16:9", 16/9),
                      _buildRatioButton("1:1", 1.0),
                      _buildRatioButton("4:5", 4/5),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: _generateExpansion,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text("Generate Expansion"),
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0068FF)),
                    ),
                  ),
                ] else if (_results != null) ...[
                   const Text("Variations", style: TextStyle(fontWeight: FontWeight.bold)),
                   const SizedBox(height: 12),
                   SizedBox(
                     height: 80,
                     child: ListView.separated(
                       scrollDirection: Axis.horizontal,
                       itemCount: _results!.length,
                       separatorBuilder: (_,__) => const SizedBox(width: 12),
                       itemBuilder: (context, index) {
                         final isSelected = index == _selectedResultIndex;
                         return GestureDetector(
                           onTap: () => setState(() => _selectedResultIndex = index),
                           child: Container(
                             width: 60,
                             decoration: BoxDecoration(
                               border: Border.all(
                                 color: isSelected ? const Color(0xFF0068FF) : Colors.transparent,
                                 width: 2
                               ),
                               borderRadius: BorderRadius.circular(8),
                             ),
                             child: ClipRRect(
                               borderRadius: BorderRadius.circular(6),
                               child: Image.file(File(_results![index]), fit: BoxFit.cover),
                             ),
                           ),
                         );
                       },
                     ),
                   ),
                ] else if (_isProcessing) ...[
                   const Center(child: Text("AI is dreaming extensions...", style: TextStyle(color: Colors.grey))),
                   const SizedBox(height: 20),
                ]
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildRatioButton(String label, double ratio) {
    final isSelected = (ratio - _selectedRatio).abs() < 0.01;
    return GestureDetector(
      onTap: () => setState(() => _selectedRatio = ratio),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0068FF).withOpacity(0.1) : Colors.transparent,
          border: Border.all(color: isSelected ? const Color(0xFF0068FF) : Colors.grey.shade300),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? const Color(0xFF0068FF) : Colors.black54,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ScanningLaser extends StatefulWidget {
  const _ScanningLaser();
  @override
  State<_ScanningLaser> createState() => _ScanningLaserState();
}

class _ScanningLaserState extends State<_ScanningLaser> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(0, -1.0 + (2.0 * _controller.value) - 0.2),
              end: Alignment(0, -1.0 + (2.0 * _controller.value) + 0.2),
              colors: [
                Colors.transparent,
                const Color(0xFF0068FF).withOpacity(0.5), // Teal scanning line
                Colors.transparent
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }
}
