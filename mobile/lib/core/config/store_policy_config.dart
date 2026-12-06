import 'package:flutter/foundation.dart';

/// Controls store-policy payment behavior across Apple App Store (3.1.1 / 3.1.3b) and Google Play.
///
/// Override at build time with:
/// - `--dart-define=STORE_SAFE_PAYMENTS=true`  (Multiplatform reader mode: hides external checkout)
/// - `--dart-define=STORE_SAFE_PAYMENTS=false` (Enables VietQR / bank transfer wallet checkout)
class StorePolicyConfig {
  StorePolicyConfig._();

  static const String _envOverride = String.fromEnvironment(
    'STORE_SAFE_PAYMENTS',
    defaultValue: '',
  );

  /// Pure resolver for unit testing across platforms and build flags.
  static bool resolveStoreSafePayments({
    required TargetPlatform platform,
    required bool isWeb,
    String overrideFlag = '',
  }) {
    final normalized = overrideFlag.trim().toLowerCase();
    if (normalized == 'true' || normalized == '1') return true;
    if (normalized == 'false' || normalized == '0') return false;
    // Default to Apple Guideline 3.1.1 / 3.1.3(b) compliant multiplatform mode on iOS.
    return !isWeb && platform == TargetPlatform.iOS;
  }

  /// True when in-app external checkout (VietQR / Bank Transfer) should be hidden for store compliance.
  static bool get isStoreSafePaymentsMode => resolveStoreSafePayments(
        platform: defaultTargetPlatform,
        isWeb: kIsWeb,
        overrideFlag: _envOverride,
      );

  static bool get allowExternalDepositAndPurchase => !isStoreSafePaymentsMode;
}
