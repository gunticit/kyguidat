/// Centralized API & brand configuration for Kho Đất mobile app.
/// Supports overriding URLs via `--dart-define` for local/staging testing.
class ApiConfig {
  ApiConfig._();

  static const String appName = 'Khodat.com';
  static const String appSlogan = 'Siêu cò môi giới bất động sản';
  static const String appVersion = '1.0.0';

  /// Feature flag to temporarily hide AI Quick Post (can be re-enabled later).
  static const bool enableAiQuickPost = false;

  /// Public website base URL (Sàn đất)
  static const String webBaseUrl = String.fromEnvironment(
    'WEB_BASE_URL',
    defaultValue: 'https://khodat.com',
  );

  /// Laravel Backend API — auth, user profile, consignments CRUD, AI quick post,
  /// payments, posting packages, support tickets, image upload.
  static const String backendBaseUrl = String.fromEnvironment(
    'BACKEND_API_URL',
    defaultValue: 'https://backend.khodat.com/api',
  );

  /// Public API base URL — uses verified `/public/*` routes on `backend.khodat.com/api`
  /// (avoids 401 on `api.khodat.com/api/consignments`).
  static const String publicApiBaseUrl = String.fromEnvironment(
    'PUBLIC_API_URL',
    defaultValue: 'https://backend.khodat.com/api',
  );

  /// Socket.IO realtime support chat server
  static const String socketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: 'https://socket.khodat.com',
  );

  // Legal & Contact links matching khodat.com routes
  static const String privacyPolicyUrl = '$webBaseUrl/chinh-sach-bao-mat';
  static const String termsOfServiceUrl = '$webBaseUrl/dieu-khoan-su-dung';
  static const String deleteAccountInfoUrl = '$webBaseUrl/xoa-tai-khoan';
  static const String supportHotline = '0704183239';
  static const String supportEmail = 'adkhodat@gmail.com';
  static const String companyAddress =
      '226 Ung Văn Khiêm, P. Thạnh Mỹ Tây, TP.HCM';

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 25);
}
