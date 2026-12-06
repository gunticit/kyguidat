import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../../core/network/paginated_response.dart';
import '../../home/domain/public_search_filter.dart';
import '../domain/consignment.dart';

final consignmentRepositoryProvider = Provider<ConsignmentRepository>((ref) {
  return ConsignmentRepository(
    backendDio: ref.read(dioProvider),
    publicDio: ref.read(publicDioProvider),
  );
});

/// Handles Public Sàn đất queries and Authenticated User consignment operations.
class ConsignmentRepository {
  final Dio _backendDio;
  final Dio _publicDio;

  ConsignmentRepository({
    required Dio backendDio,
    required Dio publicDio,
  })  : _backendDio = backendDio,
        _publicDio = publicDio;

  // ─── Public Sàn Đất APIs (verified 200 OK on backend.khodat.com/api/public/*) ───

  Future<PaginatedResponse<Consignment>> getPublicList({
    PublicSearchFilter filter = const PublicSearchFilter(),
    int page = 1,
    int limit = 15,
    CancelToken? cancelToken,
  }) async {
    final params = <String, dynamic>{
      ...filter.toQueryParameters(),
      'page': page,
      'per_page': limit,
      'limit': limit,
    };
    final response = await _publicDio.get(
      '/public/consignments',
      queryParameters: params,
      cancelToken: cancelToken,
    );
    return PaginatedResponse.fromJson(response.data, Consignment.fromJson);
  }

  /// Fetches matching listings with valid coordinates for map markers in parallel.
  Future<List<Consignment>> getPublicMapMarkers({
    PublicSearchFilter filter = const PublicSearchFilter(),
    int limit = 100,
    CancelToken? cancelToken,
  }) async {
    final first = await getPublicList(
      filter: filter,
      page: 1,
      limit: limit,
      cancelToken: cancelToken,
    );
    final all = <Consignment>[...first.items];
    final maxPages = first.lastPage.clamp(1, 3);
    if (maxPages > 1) {
      final extraPages = await Future.wait([
        for (var p = 2; p <= maxPages; p++)
          getPublicList(
            filter: filter,
            page: p,
            limit: limit,
            cancelToken: cancelToken,
          ),
      ]);
      for (final pageRes in extraPages) {
        all.addAll(pageRes.items);
      }
    }
    return all.where((e) => e.hasValidCoordinates).toList();
  }

  Future<Consignment> getPublicDetail(String slugOrId) async {
    final isNumeric = int.tryParse(slugOrId) != null;
    final path = isNumeric
        ? '/public/consignments/$slugOrId'
        : '/public/consignments/by-slug/$slugOrId';
    final response = await _publicDio.get(path);
    return Consignment.fromJson(extractJsonMap(response.data));
  }

  Future<List<ProvinceItem>> getProvinces() async {
    final response = await _publicDio.get('/public/provinces');
    return extractJsonList(response.data)
        .map(ProvinceItem.fromJson)
        .where((p) => p.name.isNotEmpty)
        .toList();
  }

  Future<List<FeaturedProvince>> getFeaturedProvinces() async {
    final response = await _publicDio.get('/public/featured-provinces');
    return extractJsonList(response.data)
        .map(FeaturedProvince.fromJson)
        .where((p) => p.name.isNotEmpty)
        .toList();
  }

  // ─── Authenticated User Consignment APIs ───

  Future<PaginatedResponse<Consignment>> getMyList({
    String? status,
    String? search,
    int page = 1,
    int perPage = 15,
    CancelToken? cancelToken,
  }) async {
    final response = await _backendDio.get(
      '/my-consignments',
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        'page': page,
        'per_page': perPage,
      },
      cancelToken: cancelToken,
    );
    return PaginatedResponse.fromJson(response.data, Consignment.fromJson);
  }

  Future<Consignment> getMyById(int id) async {
    final response = await _backendDio.get('/consignments/$id');
    return Consignment.fromJson(extractJsonMap(response.data));
  }

  Future<Consignment> create(Map<String, dynamic> payload) async {
    final response = await _backendDio.post('/consignments', data: payload);
    return Consignment.fromJson(extractJsonMap(response.data));
  }

  Future<Consignment> update(int id, Map<String, dynamic> payload) async {
    final response = await _backendDio.put('/consignments/$id', data: payload);
    return Consignment.fromJson(extractJsonMap(response.data));
  }

  Future<Consignment> updatePrice(int id, double price) async {
    final response =
        await _backendDio.put('/consignments/$id/price', data: {'price': price});
    return Consignment.fromJson(extractJsonMap(response.data));
  }

  Future<void> delete(int id) => _backendDio.delete('/consignments/$id');

  Future<void> cancel(int id) => _backendDio.post('/consignments/$id/cancel');

  Future<Consignment> reactivate(int id) async {
    final response = await _backendDio.post('/consignments/$id/reactivate');
    return Consignment.fromJson(extractJsonMap(response.data));
  }

  Future<List<Map<String, dynamic>>> getHistory(int id) async {
    final response = await _backendDio.get('/consignments/$id/history');
    return extractJsonList(response.data);
  }

  Future<Map<String, dynamic>> getPostingQuota() async {
    final response = await _backendDio.get('/posting-quota');
    return extractJsonMap(response.data);
  }

  Future<Map<String, dynamic>> parseQuickPost(String text) async {
    final response = await _backendDio.post(
      '/consignments/parse-quick-post',
      data: {'text': text},
      options: Options(receiveTimeout: const Duration(seconds: 65)),
    );
    return extractJsonMap(response.data);
  }
}
