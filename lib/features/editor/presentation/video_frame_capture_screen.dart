import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';
import '../application/editor_controller.dart';

class VideoFrameCaptureScreen extends ConsumerStatefulWidget {
  final String videoPath;

  const VideoFrameCaptureScreen({super.key, required this.videoPath});

  @override
  ConsumerState<VideoFrameCaptureScreen> createState() => _VideoFrameCaptureScreenState();
}

class _VideoFrameCaptureScreenState extends ConsumerState<VideoFrameCaptureScreen> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  List<String> _thumbnails = [];
  bool _isLoadingThumbnails = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initVideo();
    _generateThumbnails();
  }

  Future<void> _initVideo() async {
    _controller = VideoPlayerController.file(File(widget.videoPath));
    await _controller.initialize();
    setState(() => _isInitialized = true);
    _controller.addListener(_onVideoUpdate);
  }

  void _onVideoUpdate() {
    if (_controller.value.isPlaying) {
      // Logic to sync scroll controller with playback
      final totalWidth = _thumbnails.length * 80.0; // 80 is thumbnail width
      final progress = _controller.value.position.inMilliseconds / _controller.value.duration.inMilliseconds;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(progress * totalWidth);
      }
    }
  }

  Future<void> _generateThumbnails() async {
    try {
      final String tempDir = (await getTemporaryDirectory()).path;
      final int duration = _controller.value.duration.inSeconds;
      final int frameCount = 20; // Number of thumbnails in filmstrip
      
      List<String> paths = [];
      for (int i = 0; i < frameCount; i++) {
        final int time = (duration * i) ~/ frameCount;
        final String? thumbnailPath = await VideoThumbnail.thumbnailFile(
          video: widget.videoPath,
          thumbnailPath: tempDir,
          imageFormat: ImageFormat.JPEG,
          timeMs: time * 1000,
          quality: 10, // Low quality for filmstrip speed
        );
        if (thumbnailPath != null) paths.add(thumbnailPath);
      }
      
      if (mounted) {
        setState(() {
          _thumbnails = paths;
          _isLoadingThumbnails = false;
        });
      }
    } catch (e) {
      debugPrint("Thumbnail Error: $e");
    }
  }

  Future<void> _captureFrame() async {
    HapticFeedback.mediumImpact();
    
    try {
      final String tempDir = (await getTemporaryDirectory()).path;
      final int currentTimeMs = _controller.value.position.inMilliseconds;

      // High Quality Capture as per SOP
      final String? capturedPath = await VideoThumbnail.thumbnailFile(
        video: widget.videoPath,
        thumbnailPath: tempDir,
        imageFormat: ImageFormat.PNG, // PNG for High Quality Edges
        timeMs: currentTimeMs,
        quality: 100,
      );

      if (capturedPath != null && mounted) {
        // Hand-off to Editor
        // Option 1: Add as image layer
        ref.read(editorControllerProvider.notifier).addImageLayer(capturedPath);
        
        // Option 2: Animate "Snap"
        _showSnapAnimation(capturedPath);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Frame Captured & Added to Canvas!")),
        );
        
        await Future.delayed(const Duration(milliseconds: 500));
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Capture Failed: $e")),
      );
    }
  }

  void _showSnapAnimation(String path) {
    // Placeholder for "Flying Thumbnail" animation
    // In a real app we'd trigger a global animation provider
  }

  @override
  void dispose() {
    _controller.removeListener(_onVideoUpdate);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const CloseButton(color: Colors.white),
        title: const Text("Frame Capture", style: TextStyle(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: _isInitialized ? _captureFrame : null,
            child: const Text(
              "CAPTURE", 
              style: TextStyle(color: Color(0xFF0068FF), fontWeight: FontWeight.bold)
            ),
          )
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _isInitialized 
                  ? AspectRatio(
                      aspectRatio: _controller.value.aspectRatio,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          VideoPlayer(_controller),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _controller.value.isPlaying 
                                    ? _controller.pause() 
                                    : _controller.play();
                              });
                            },
                            child: CircleAvatar(
                              backgroundColor: Colors.black26,
                              child: Icon(
                                _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : const CircularProgressIndicator(color: Color(0xFF0068FF)),
            ),
          ),
          
          // Filmstrip UI
          Container(
            height: 120,
            color: Colors.white10,
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ListView.builder(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        itemCount: _thumbnails.length,
                        itemBuilder: (context, index) {
                          return GestureDetector(
                            onTap: () {
                              final progress = index / _thumbnails.length;
                              final targetTime = (progress * _controller.value.duration.inMilliseconds).toInt();
                              _controller.seekTo(Duration(milliseconds: targetTime));
                            },
                            child: Container(
                              width: 80,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.white24, width: 0.5),
                              ),
                              child: Image.file(
                                File(_thumbnails[index]),
                                fit: BoxFit.cover,
                              ),
                            ),
                          );
                        },
                      ),
                      // Active Frame Border (Canva Teal)
                      Container(
                        width: 84,
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFF0068FF), width: 3),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isInitialized 
                      ? "${_controller.value.position.inMinutes}:${(_controller.value.position.inSeconds % 60).toString().padLeft(2, '0')}"
                      : "0:00",
                  style: const TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
