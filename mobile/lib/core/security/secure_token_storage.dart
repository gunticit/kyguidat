import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Encrypted token storage backed by Android Keystore (AES) and iOS Keychain.
/// Migrates any legacy plaintext SharedPreferences token automatically and removes it.
class SecureTokenStorage {
  SecureTokenStorage._();

  static const _tokenKey = 'khodat_auth_token';
  static const _legacyPrefsKey = 'auth_token';

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  // In-memory cache avoids repeated platform channel I/O on every Dio request.
  static String? _cachedToken;
  static bool _initialized = false;

  static Future<String?> getToken() async {
    if (_initialized) return _cachedToken;

    try {
      final secureToken = await _storage.read(key: _tokenKey);
      if (secureToken != null && secureToken.isNotEmpty) {
        _cachedToken = secureToken;
        _initialized = true;
        return _cachedToken;
      }

      // One-time migration from legacy plaintext SharedPreferences key.
      final prefs = await SharedPreferences.getInstance();
      final legacy = prefs.getString(_legacyPrefsKey);
      if (legacy != null && legacy.isNotEmpty) {
        await saveToken(legacy);
        await prefs.remove(_legacyPrefsKey);
        return legacy;
      }
    } catch (_) {
      // Fallback for unsigned macOS debug builds without Keychain entitlement.
      if (kDebugMode && defaultTargetPlatform == TargetPlatform.macOS) {
        final prefs = await SharedPreferences.getInstance();
        _cachedToken = prefs.getString(_legacyPrefsKey);
      }
    }

    _initialized = true;
    return _cachedToken;
  }

  static Future<void> saveToken(String token) async {
    _cachedToken = token;
    _initialized = true;
    try {
      await _storage.write(key: _tokenKey, value: token);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyPrefsKey);
    } catch (_) {
      if (kDebugMode && defaultTargetPlatform == TargetPlatform.macOS) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_legacyPrefsKey, token);
      }
    }
  }

  static Future<void> removeToken() async {
    _cachedToken = null;
    _initialized = true;
    try {
      await _storage.delete(key: _tokenKey);
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyPrefsKey);
    } catch (_) {}
  }
}
