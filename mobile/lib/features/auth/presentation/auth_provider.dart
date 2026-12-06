import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error.dart';
import '../../../core/network/dio_client.dart';
import '../data/auth_repository.dart';
import '../domain/user.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final User? user;
  final String? error;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.error,
  });

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    bool clearUser = false,
    String? error,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      error: error,
    );
  }

  bool get isAuthenticated => status == AuthStatus.authenticated && user != null;
  bool get isLoading => status == AuthStatus.loading;
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthState()) {
    checkAuth();
  }

  Future<void> checkAuth() async {
    final token = await AuthInterceptor.getToken();
    if (token == null || token.isEmpty) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    try {
      final user = await _repository.me();
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } catch (_) {
      await AuthInterceptor.removeToken();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> refreshUser() async {
    if (!state.isAuthenticated) return;
    try {
      final user = await _repository.me();
      state = state.copyWith(status: AuthStatus.authenticated, user: user);
    } catch (_) {}
  }

  void handleSessionExpired() {
    if (state.status != AuthStatus.unauthenticated) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(status: AuthStatus.loading, error: null);
    try {
      final responseData = await _repository.login(email: email, password: password);
      await _persistAuthPayload(responseData);
      return true;
    } catch (e) {
      state = state.copyWith(status: AuthStatus.error, error: parseApiError(e));
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    String? phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, error: null);
    try {
      final responseData = await _repository.register(
        name: name,
        email: email,
        phone: phone,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      await _persistAuthPayload(responseData);
      return true;
    } catch (e) {
      state = state.copyWith(status: AuthStatus.error, error: parseApiError(e));
      return false;
    }
  }

  Future<void> _persistAuthPayload(Map<String, dynamic> responseData) async {
    final data = responseData['data'] is Map<String, dynamic>
        ? responseData['data'] as Map<String, dynamic>
        : responseData;
    final token =
        data['token'] ?? responseData['token'] ?? responseData['access_token'];
    if (token != null) {
      await AuthInterceptor.saveToken(token.toString());
    }
    final userData = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : data;
    final user = User.fromJson(userData);
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }

  Future<void> logout() async {
    await _repository.logout();
    await AuthInterceptor.removeToken();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Future<String?> updateProfile({
    required String name,
    String? phone,
    String? avatar,
  }) async {
    try {
      final updated = await _repository.updateProfile(
        name: name,
        phone: phone,
        avatar: avatar,
      );
      state = state.copyWith(user: updated);
      return null;
    } catch (e) {
      return parseApiError(e);
    }
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      return null;
    } catch (e) {
      return parseApiError(e);
    }
  }

  Future<String?> deleteAccount({String? password, String? confirm}) async {
    try {
      await _repository.deleteAccount(password: password, confirm: confirm);
      await AuthInterceptor.removeToken();
      state = const AuthState(status: AuthStatus.unauthenticated);
      return null;
    } catch (e) {
      return parseApiError(e);
    }
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(error: null);
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final notifier = AuthNotifier(ref.read(authRepositoryProvider));
  ref.listen<int>(unauthorizedEventProvider, (_, __) {
    notifier.handleSessionExpired();
  });
  return notifier;
});
