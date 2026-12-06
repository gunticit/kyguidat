import 'package:dio/dio.dart';

/// Extracts user-friendly Vietnamese error messages from Dio / Laravel responses.
String parseApiError(dynamic error) {
  if (error is FormatException) {
    return error.message;
  }

  if (error is DioException) {
    if (error.type == DioExceptionType.cancel) {
      return '';
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'Kết nối quá thời gian, vui lòng thử lại.';
    }
    if (error.type == DioExceptionType.connectionError) {
      return 'Không có kết nối mạng. Vui lòng kiểm tra Wi-Fi hoặc 4G/5G.';
    }

    final statusCode = error.response?.statusCode;
    final data = error.response?.data;

    if (statusCode == 422 && data is Map<String, dynamic>) {
      final errors = data['errors'];
      if (errors is Map<String, dynamic>) {
        final messages = <String>[];
        errors.forEach((_, value) {
          if (value is List && value.isNotEmpty) {
            messages.add(value.first.toString());
          }
        });
        if (messages.isNotEmpty) return messages.join('\n');
      }
      if (data['message'] != null) return data['message'].toString();
      return 'Thông tin nhập vào chưa hợp lệ.';
    }

    if (data is Map<String, dynamic> && data['message'] != null) {
      return data['message'].toString();
    }

    if (statusCode == 401) {
      return 'Phiên đăng nhập hết hạn hoặc thông tin chưa đúng.';
    }
    if (statusCode == 403) return 'Bạn chưa có quyền thực hiện thao tác này.';
    if (statusCode == 404) return 'Không tìm thấy dữ liệu yêu cầu.';
    if (statusCode == 429) {
      return 'Bạn thao tác quá nhanh, vui lòng thử lại sau ít phút.';
    }
    if (statusCode != null && statusCode >= 500) {
      return 'Hệ thống đang bận, vui lòng thử lại sau.';
    }
  }
  return 'Đã xảy ra lỗi, vui lòng thử lại.';
}
