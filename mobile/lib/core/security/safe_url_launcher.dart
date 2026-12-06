import 'package:url_launcher/url_launcher.dart';

/// Parses and validates external HTTP/HTTPS URLs safely (blocks javascript:, file:, intent:).
Uri? parseSafeWebUri(String? rawUrl) {
  if (rawUrl == null) return null;
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.hasScheme || !uri.hasAuthority) return null;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'https' && scheme != 'http') return null;
  return uri;
}

/// Parses and sanitizes phone numbers into a safe `tel:` URI.
Uri? parseSafeTelUri(String? rawPhone) {
  if (rawPhone == null) return null;
  final cleaned = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (cleaned.length < 7) return null;
  return Uri(scheme: 'tel', path: cleaned);
}

/// Parses and validates an email address into a safe `mailto:` URI.
Uri? parseSafeMailtoUri(
  String? email, {
  String? subject,
  String? body,
}) {
  if (email == null) return null;
  final trimmed = email.trim();
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) return null;
  final query = <String, String>{
    if (subject != null && subject.trim().isNotEmpty) 'subject': subject.trim(),
    if (body != null && body.trim().isNotEmpty) 'body': body.trim(),
  };
  return Uri(
    scheme: 'mailto',
    path: trimmed,
    queryParameters: query.isEmpty ? null : query,
  );
}

/// Safely opens the default email composer with a validated `mailto:` URI.
Future<bool> safeLaunchEmail(
  String? email, {
  String? subject,
  String? body,
}) async {
  final uri = parseSafeMailtoUri(email, subject: subject, body: body);
  if (uri == null) return false;
  try {
    if (await canLaunchUrl(uri)) {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  } catch (_) {}
  return false;
}

/// Safely launches an external HTTP/HTTPS URL without throwing FormatException.
Future<bool> safeLaunchExternalUrl(String? rawUrl) async {
  final uri = parseSafeWebUri(rawUrl);
  if (uri == null) return false;
  try {
    if (await canLaunchUrl(uri)) {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  } catch (_) {}
  return false;
}

/// Safely launches the system dialer for a phone number.
Future<bool> safeLaunchPhone(String? rawPhone) async {
  final uri = parseSafeTelUri(rawPhone);
  if (uri == null) return false;
  try {
    if (await canLaunchUrl(uri)) {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  } catch (_) {}
  return false;
}

/// Safely opens Zalo chat for a Vietnamese phone number.
Future<bool> safeLaunchZalo(String? rawPhone) async {
  if (rawPhone == null) return false;
  final digits = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length < 8) return false;
  return safeLaunchExternalUrl('https://zalo.me/$digits');
}
