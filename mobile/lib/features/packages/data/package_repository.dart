import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';

final packageRepositoryProvider = Provider<PackageRepository>((ref) {
  return PackageRepository(ref.read(dioProvider));
});

/// Handles posting packages listing, active package status, and wallet purchase.
class PackageRepository {
  final Dio _dio;

  PackageRepository(this._dio);

  Future<List<Map<String, dynamic>>> getAvailablePackages() async {
    final response = await _dio.get('/posting-packages');
    return extractJsonList(response.data);
  }

  Future<Map<String, dynamic>> getCurrentPackage() async {
    final response = await _dio.get('/my-packages/current');
    return extractJsonMap(response.data, unwrapData: false);
  }

  Future<Map<String, dynamic>> getMyPackages() async {
    final response = await _dio.get('/my-packages');
    return extractJsonMap(response.data);
  }

  Future<Map<String, dynamic>> purchaseWithWallet(int packageId) async {
    final response = await _dio.post(
      '/posting-packages/purchase',
      data: {'package_id': packageId},
    );
    return extractJsonMap(response.data, unwrapData: false);
  }
}
