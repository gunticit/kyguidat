import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../../core/network/paginated_response.dart';

final adminFinanceRepositoryProvider = Provider<AdminFinanceRepository>((ref) {
  return AdminFinanceRepository(ref.read(dioProvider));
});

class AdminFinanceRepository {
  final Dio _dio;
  AdminFinanceRepository(this._dio);

  Future<PaginatedResponse<Map<String, dynamic>>> getPayments({
    String? status,
    String? method,
    String? search,
    int page = 1,
  }) async {
    final res = await _dio.get('/admin/payments', queryParameters: {
      if (status != null && status.isNotEmpty) 'status': status,
      if (method != null && method.isNotEmpty) 'method': method,
      if (search != null && search.isNotEmpty) 'search': search,
      'page': page,
    });
    return PaginatedResponse.fromJson(res.data, (m) => m);
  }

  Future<void> approvePayment(int id, {String? note}) async {
    await _dio.post('/admin/payments/$id/approve', data: {
      if (note != null && note.isNotEmpty) 'note': note,
    });
  }

  Future<void> rejectPayment(int id, {required String note}) async {
    await _dio.post('/admin/payments/$id/reject', data: {'note': note});
  }

  Future<PaginatedResponse<Map<String, dynamic>>> getCustomers({
    String? search,
    int page = 1,
  }) async {
    final res = await _dio.get('/admin/customers', queryParameters: {
      if (search != null && search.isNotEmpty) 'search': search,
      'page': page,
    });
    return PaginatedResponse.fromJson(res.data, (m) => m);
  }

  Future<Map<String, dynamic>> getCustomerDetail(int id) async {
    final res = await _dio.get('/admin/customers/$id');
    return extractJsonMap(res.data);
  }

  Future<void> topupCustomer(
    int customerId, {
    required int amount,
    required String note,
  }) async {
    await _dio.post('/admin/customers/$customerId/topup', data: {
      'amount': amount,
      'note': note,
    });
  }

  Future<PaginatedResponse<Map<String, dynamic>>> getTransactions({
    String? type,
    String? search,
    int page = 1,
  }) async {
    final res = await _dio.get('/admin/transactions', queryParameters: {
      if (type != null && type.isNotEmpty) 'type': type,
      if (search != null && search.isNotEmpty) 'search': search,
      'page': page,
    });
    return PaginatedResponse.fromJson(res.data, (m) => m);
  }

  Future<PaginatedResponse<Map<String, dynamic>>> getUserPackages({
    String? status,
    String? search,
    int page = 1,
  }) async {
    final res = await _dio.get('/admin/user-packages', queryParameters: {
      if (status != null && status.isNotEmpty) 'status': status,
      if (search != null && search.isNotEmpty) 'search': search,
      'page': page,
    });
    return PaginatedResponse.fromJson(res.data, (m) => m);
  }

  Future<void> cancelUserPackage(
    int id, {
    required String refundMode,
    required String reason,
  }) async {
    await _dio.post('/admin/user-packages/$id/cancel', data: {
      'refund_mode': refundMode,
      'reason': reason,
    });
  }
}
