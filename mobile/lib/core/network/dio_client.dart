import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import '../config/api_config.dart';
import '../security/secure_token_storage.dart';

/// Incremented whenever an authenticated API call returns HTTP 401.
final unauthorizedEventProvider = StateProvider<int>((ref) => 0);

/// Main Dio client pointing to Laravel Backend (`backend.khodat.com/api`).
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: ApiConfig.backendBaseUrl,
    connectTimeout: ApiConfig.connectTimeout,
    receiveTimeout: ApiConfig.receiveTimeout,
    headers: const {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'Cache-Control': 'no-cache',
    },
  ));

  dio.interceptors.add(
    AuthInterceptor(
      onUnauthorized: () {
        ref.read(unauthorizedEventProvider.notifier).state++;
      },
    ),
  );

  if (kDebugMode) {
    // Never log requestBody or headers so passwords/Bearer tokens stay out of logs.
    dio.interceptors.add(PrettyDioLogger(
      requestHeader: false,
      requestBody: false,
      responseBody: false,
      compact: true,
    ));
  }

  return dio;
});

/// Public Dio client pointing to verified `/public/*` endpoints.
final publicDioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: ApiConfig.publicApiBaseUrl,
    connectTimeout: ApiConfig.connectTimeout,
    receiveTimeout: ApiConfig.receiveTimeout,
    headers: const {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));

  if (kDebugMode) {
    dio.interceptors.add(PrettyDioLogger(
      requestHeader: false,
      requestBody: false,
      responseBody: false,
      compact: true,
    ));
  }

  return dio;
});

/// Attaches encrypted Sanctum Bearer token and handles token expiration cleanly.
class AuthInterceptor extends Interceptor {
  final VoidCallback? onUnauthorized;

  AuthInterceptor({this.onUnauthorized});

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await getToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final path = err.requestOptions.path;
    final isAuthEndpoint =
        path.contains('/auth/login') || path.contains('/auth/register');

    if (err.response?.statusCode == 401 && !isAuthEndpoint) {
      await removeToken();
      onUnauthorized?.call();
    }
    handler.next(err);
  }

  static Future<void> saveToken(String token) =>
      SecureTokenStorage.saveToken(token);

  static Future<void> removeToken() => SecureTokenStorage.removeToken();

  static Future<String?> getToken() => SecureTokenStorage.getToken();
}
