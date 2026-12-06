import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../../core/network/paginated_response.dart';

final supportRepositoryProvider = Provider<SupportRepository>((ref) {
  return SupportRepository(ref.read(dioProvider));
});

class SupportRepository {
  final Dio _dio;

  SupportRepository(this._dio);

  Future<PaginatedResponse<Map<String, dynamic>>> getList({
    String? status,
    String? category,
    int page = 1,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      '/supports',
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (category != null && category.isNotEmpty) 'category': category,
        'page': page,
      },
      cancelToken: cancelToken,
    );
    return PaginatedResponse.fromJson(response.data, (m) => m);
  }

  Future<Map<String, dynamic>> getById(int id) async {
    final response = await _dio.get('/supports/$id');
    return extractJsonMap(response.data);
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> payload) async {
    final response = await _dio.post('/supports', data: payload);
    return extractJsonMap(response.data);
  }

  Future<Map<String, dynamic>> addMessage(
    int id,
    Map<String, dynamic> payload,
  ) async {
    final response =
        await _dio.post('/supports/$id/messages', data: payload);
    return extractJsonMap(response.data);
  }

  Future<List<Map<String, dynamic>>> getMessages(int id) async {
    final response = await _dio.get('/supports/$id/messages');
    return extractJsonList(response.data);
  }

  Future<void> close(int id) => _dio.post('/supports/$id/close');
}
