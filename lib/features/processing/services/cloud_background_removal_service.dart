import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'background_removal_service.dart';

class CloudBackgroundRemovalService implements BackgroundRemovalService {
  final Dio _dio;
  
  // Example Proxy URL (should be configured in constants or provided by user)
  static const String _proxyUrl = 'https://your-api-proxy.com/remove-background'; 

  CloudBackgroundRemovalService(this._dio);

  @override
  Future<String> removeBackground(String imagePath) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final targetPath = '${tempDir.path}/bg_removed_cloud_${const Uuid().v4()}.png';

      // 1. Prepare Multipart Request
      final formData = FormData.fromMap({
        'image': await MultipartFile.fromFile(imagePath),
      });

      // 2. Send request to proxy
      final response = await _dio.post(
        _proxyUrl,
        data: formData,
        options: Options(
          responseType: ResponseType.bytes,
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode == 200) {
        // 3. Save resulting PNG bytes
        await File(targetPath).writeAsBytes(response.data as List<int>);
        return targetPath;
      } else {
        throw Exception('Cloud API failed with status: ${response.statusCode}');
      }
    } catch (e) {
      if (e is DioException) {
        throw Exception('Cloud Connection Error: ${e.message}');
      }
      rethrow;
    }
  }
}
