import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../application/editor_controller.dart';
import '../../domain/layer.dart';

class TextEditorSheet extends ConsumerStatefulWidget {
  final Layer layer;
  final VoidCallback onClose;

  const TextEditorSheet({super.key, required this.layer, required this.onClose});

  @override
  ConsumerState<TextEditorSheet> createState() => _TextEditorSheetState();
}

class _TextEditorSheetState extends ConsumerState<TextEditorSheet> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _textController = TextEditingController(text: widget.layer.content);
    _textController.addListener(() {
      if (_textController.text != widget.layer.content) {
        ref.read(editorControllerProvider.notifier).updateLayerText(widget.layer.id, _textController.text);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 350,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.9),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: [
           BoxShadow(color: Colors.black54, blurRadius: 10, spreadRadius: 2),
        ],
      ),
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildKeyboardTab(),
                _buildStyleTab(),
                _buildFontTab(),
                _buildAnimationTab(),
              ],
            ),
          ),
          _buildTabBar(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: widget.onClose, 
            icon: const Icon(Icons.close, color: Colors.white),
          ),
          const Text('Edit Text', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          Row(
            children: [
              IconButton(
                onPressed: () {
                  ref.read(editorControllerProvider.notifier).removeLayer(widget.layer.id);
                  widget.onClose();
                },
                icon: const Icon(Icons.delete, color: Colors.redAccent),
              ),
              IconButton(
                onPressed: widget.onClose, // Assume confirm is just closing for now as updates are live
                icon: const Icon(Icons.check, color: Colors.blueAccent),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildTabBar() {
    return TabBar(
      controller: _tabController,
      indicatorColor: Colors.blueAccent,
      tabs: const [
        Tab(icon: Icon(Icons.keyboard), text: 'Text'),
        Tab(icon: Icon(Icons.palette), text: 'Style'),
        Tab(icon: Icon(Icons.text_fields), text: 'Font'),
        Tab(icon: Icon(Icons.auto_awesome), text: 'Anim'),
      ],
    );
  }

  Widget _buildKeyboardTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          TextField(
            controller: _textController,
            style: TextStyle(color: Colors.white, fontSize: 18),
            decoration: InputDecoration(
              hintText: 'Enter text...',
              hintStyle: TextStyle(color: Colors.white54),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              fillColor: Colors.white10,
              filled: true,
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Widget _buildStyleTab() {
     final controller = ref.read(editorControllerProvider.notifier);
     
     return ListView(
       padding: const EdgeInsets.all(16),
       children: [
         const Text('Color', style: TextStyle(color: Colors.white70)),
         const SizedBox(height: 8),
         _buildColorPicker(isBackground: false),
         const SizedBox(height: 16),
         
         const Text('Background', style: TextStyle(color: Colors.white70)),
         const SizedBox(height: 8),
         _buildColorPicker(isBackground: true),
         const SizedBox(height: 16),
         
         const Text('Size', style: TextStyle(color: Colors.white70)),
         Slider(
           value: widget.layer.fontSize ?? 24.0,
           min: 10, max: 100,
           activeColor: Colors.blueAccent,
           onChanged: (val) {
             controller.updateLayerStyle(widget.layer.id, fontSize: val);
           },
         ),
       ],
     );
  }
  
  Widget _buildColorPicker({required bool isBackground}) {
     final controller = ref.read(editorControllerProvider.notifier);
     final colors = [
       Colors.white, Colors.black, Colors.red, Colors.pink, Colors.purple, 
       Colors.deepPurple, Colors.indigo, Colors.blue, Colors.lightBlue, 
       Colors.cyan, Colors.teal, Colors.green, Colors.lightGreen, 
       Colors.lime, Colors.yellow, Colors.amber, Colors.orange, 
       Colors.deepOrange, Colors.brown, Colors.grey, Colors.blueGrey
     ];

     return SizedBox(
       height: 50,
       child: ListView.builder(
         scrollDirection: Axis.horizontal,
         itemCount: colors.length + 1, // +1 for transparent/none
         itemBuilder: (context, index) {
            if (index == 0) {
               return GestureDetector(
                 onTap: () {
                    if (isBackground) {
                      controller.updateLayerStyle(widget.layer.id, backgroundColor: null);
                    } else {
                       // Text needs color, maybe reset to white? or keep as is?
                       // Actually transparent text is invisible so maybe Black or White
                       controller.updateLayerStyle(widget.layer.id, color: Colors.white.value);
                    }
                 },
                 child: Container(
                   width: 40, height: 40,
                   margin: const EdgeInsets.only(right: 8),
                   decoration: BoxDecoration(
                     border: Border.all(color: Colors.white24),
                     shape: BoxShape.circle,
                   ),
                   child: const Icon(Icons.block, size: 16, color: Colors.white),
                 ),
               );
            }
            
            final color = colors[index - 1];
            return GestureDetector(
              onTap: () {
                 if (isBackground) {
                    controller.updateLayerStyle(widget.layer.id, backgroundColor: color.value); 
                 } else {
                    controller.updateLayerStyle(widget.layer.id, color: color.value);
                 }
              },
              child: Container(
                width: 40, height: 40,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24),
                ),
              ),
            );
         },
       ),
     );
  }

  Widget _buildFontTab() {
     final controller = ref.read(editorControllerProvider.notifier);
     final fonts = [
       'Bebas Neue', // The Classic
       'Itim', 'Pacifico', // Vlog/Playful
       'Roboto Mono', 'Space Grotesk', // Tech/Clean
       'Montserrat', 'Poppins', // Aesthetic/Minimal
       'Dancing Script', 'Gochi Hand', // Handwritten
       'CapCutSignature', // Custom
     ];

     return Column(
       children: [
         const Padding(
           padding: EdgeInsets.symmetric(vertical: 8.0),
           child: Text(
             "Downloadable Fonts (Powered by Google)",
             style: TextStyle(color: Colors.white54, fontSize: 11),
           ),
         ),
         Expanded(
           child: ListView.builder(
             padding: const EdgeInsets.symmetric(horizontal: 16),
             itemCount: fonts.length,
             itemBuilder: (context, index) {
               final font = fonts[index];
               final isSelected = widget.layer.fontFamily == font;
               
               // Technical Polish: Use a FutureBuilder or similar to check if font is loaded?
               // Actually, GoogleFonts handles this, but we can show a subtle indicator if needed.
               
               return GestureDetector(
                 onTap: () {
                    HapticFeedback.lightImpact();
                    controller.updateLayerStyle(widget.layer.id, fontFamily: font);
                 },
                 child: Container(
                   margin: const EdgeInsets.only(bottom: 8),
                   padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                   decoration: BoxDecoration(
                     color: isSelected ? const Color(0xFF0068FF).withOpacity(0.2) : Colors.white10,
                     borderRadius: BorderRadius.circular(12),
                     border: isSelected ? Border.all(color: const Color(0xFF0068FF), width: 2) : null,
                   ),
                   child: Row(
                     children: [
                       Expanded(
                         child: Text(
                           font,
                           style: GoogleFonts.getFont(font, 
                             color: Colors.white, 
                             fontSize: 18,
                             // Technical Polish: Handle subset for language support
                           ),
                         ),
                       ),
                       if (isSelected) 
                         const Icon(Icons.check_circle, color: Color(0xFF0068FF)),
                     ],
                   ),
                 ),
               );
             },
           ),
         ),
       ],
     );
  }

  Widget _buildAnimationTab() {
    // Basic Animation Toggle
    final controller = ref.read(editorControllerProvider.notifier);
    
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
         ListTile(
           title: const Text('Bounce', style: TextStyle(color: Colors.white)),
           trailing: Switch(
             value: widget.layer.isLooping ?? false,
             onChanged: (val) {
                controller.updateLayerAnimation(widget.layer.id, isLooping: val);
             },
             activeColor: Colors.blueAccent,
           ),
         ),
      ],
    );
  }
}
