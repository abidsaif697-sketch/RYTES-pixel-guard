import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'services/image_processing_service.dart';
import 'services/background_removal_service.dart';
import 'services/local_background_removal_service.dart';
import 'services/cloud_background_removal_service.dart';
import 'services/export_service.dart';
import 'services/lut_service.dart';

enum BackgroundRemovalMode { local, cloud }

final backgroundRemovalModeProvider = StateProvider<BackgroundRemovalMode>((ref) {
  return BackgroundRemovalMode.local; // Default to local
});

final imageProcessingServiceProvider = Provider<ImageProcessingService>((ref) {
  return const ImageProcessingService();
});

final backgroundRemovalServiceProvider = Provider<BackgroundRemovalService>((ref) {
  final mode = ref.watch(backgroundRemovalModeProvider);
  if (mode == BackgroundRemovalMode.cloud) {
    return CloudBackgroundRemovalService(ref.read(dioProvider));
  }
  return LocalBackgroundRemovalService();
});

final dioProvider = Provider<Dio>((ref) {
  return Dio();
});

final exportServiceProvider = Provider<ExportService>((ref) {
  return ExportService();
});

final lutServiceProvider = Provider<LutService>((ref) {
  return LutService();
});
