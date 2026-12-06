import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'dio_client.dart';
import 'json_helpers.dart';

final uploadRepositoryProvider = Provider<UploadRepository>((ref) {
  return UploadRepository(ref.read(dioProvider));
});

/// Handles WebP-optimized image uploads safely across mobile, desktop, and web.
class UploadRepository {
  static const int maxImageBytes = 10 * 1024 * 1024; // 10 MB per image
  static const int maxBatchCount = 20;
  static const Set<String> _allowedExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'bmp',
  };

  final Dio _dio;

  UploadRepository(this._dio);

  /// Validates extension and byte size before transferring to the server.
  static String? validateImageMeta({
    required String filename,
    required int byteLength,
  }) {
    if (byteLength <= 0) {
      return 'File ảnh "$filename" bị rỗng.';
    }
    if (byteLength > maxImageBytes) {
      return 'Ảnh "$filename" vượt quá giới hạn 10 MB.';
    }
    final dotIndex = filename.lastIndexOf('.');
    if (dotIndex != -1 && dotIndex < filename.length - 1) {
      final ext = filename.substring(dotIndex + 1).toLowerCase();
      if (!_allowedExtensions.contains(ext)) {
        return 'Định dạng ".$ext" không được hỗ trợ (chỉ nhận JPG, PNG, WebP, GIF, BMP).';
      }
    }
    return null;
  }

  /// Uploads a single image via `/upload/image-optimized` and returns its URL.
  Future<String> uploadOptimizedImage(
    XFile file, {
    String directory = 'consignments',
    CancelToken? cancelToken,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final bytes = await file.readAsBytes();
    final safeName = _sanitizeFilename(file.name);
    final validationError = validateImageMeta(
      filename: safeName,
      byteLength: bytes.length,
    );
    if (validationError != null) {
      throw FormatException(validationError);
    }

    final formData = FormData.fromMap({
      'image': MultipartFile.fromBytes(bytes, filename: safeName),
      'directory': directory,
    });

    final response = await _dio.post(
      '/upload/image-optimized',
      data: formData,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      options: Options(
        receiveTimeout: const Duration(seconds: 60),
        sendTimeout: const Duration(seconds: 60),
      ),
    );

    final data = extractJsonMap(response.data);
    final url = data['url']?.toString();
    if (url == null || url.isEmpty) {
      throw const FormatException('Không nhận được đường dẫn ảnh sau khi tải lên.');
    }
    return url;
  }

  /// Uploads up to 20 images via `/upload/images-optimized` and returns their URLs.
  Future<List<String>> uploadOptimizedImages(
    List<XFile> files, {
    String directory = 'consignments',
    CancelToken? cancelToken,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    if (files.isEmpty) return const [];
    if (files.length > maxBatchCount) {
      throw const FormatException('Chỉ được tải lên tối đa 20 hình ảnh.');
    }

    final multipartFiles = <MultipartFile>[];
    for (final file in files) {
      final bytes = await file.readAsBytes();
      final safeName = _sanitizeFilename(file.name);
      final validationError = validateImageMeta(
        filename: safeName,
        byteLength: bytes.length,
      );
      if (validationError != null) {
        throw FormatException(validationError);
      }
      multipartFiles.add(MultipartFile.fromBytes(bytes, filename: safeName));
    }

    final formData = FormData.fromMap({
      'images[]': multipartFiles,
      'directory': directory,
    });

    final response = await _dio.post(
      '/upload/images-optimized',
      data: formData,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      options: Options(
        receiveTimeout: const Duration(seconds: 90),
        sendTimeout: const Duration(seconds: 90),
      ),
    );

    final items = extractJsonList(response.data);
    final urls = items
        .map((item) => item['url']?.toString() ?? '')
        .where((url) => url.isNotEmpty)
        .toList();
    if (urls.isEmpty) {
      throw const FormatException('Tải ảnh lên thất bại, vui lòng thử lại.');
    }
    return urls;
  }

  static String _sanitizeFilename(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    if (cleaned.isEmpty) return 'image.jpg';
    if (!cleaned.contains('.')) return '$cleaned.jpg';
    return cleaned;
  }
}
