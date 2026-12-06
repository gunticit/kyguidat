import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../../core/network/paginated_response.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository(ref.read(dioProvider));
});

class PaymentRepository {
  final Dio _dio;

  PaymentRepository(this._dio);

  Future<PaginatedResponse<Map<String, dynamic>>> getList({
    String? status,
    String? method,
    int page = 1,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      '/payments',
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (method != null && method.isNotEmpty) 'method': method,
        'page': page,
      },
      cancelToken: cancelToken,
    );
    return PaginatedResponse.fromJson(response.data, (m) => m);
  }

  Future<Map<String, dynamic>> createBankTransfer(
    int amount, {
    String? method,
  }) async {
    final response = await _dio.post('/payments/bank-transfer/create', data: {
      'amount': amount,
      if (method != null) 'method': method,
    });
    return extractJsonMap(response.data);
  }

  Future<Map<String, dynamic>> getBankInfo() async {
    final response = await _dio.get('/payments/bank-info');
    return extractJsonMap(response.data);
  }

  Future<PaginatedResponse<Map<String, dynamic>>> getWalletTransactions({
    String? type,
    int page = 1,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get(
      '/wallet/transactions',
      queryParameters: {
        if (type != null && type.isNotEmpty) 'type': type,
        'page': page,
      },
      cancelToken: cancelToken,
    );
    return PaginatedResponse.fromJson(response.data, (m) => m);
  }
}
