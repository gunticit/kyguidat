import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;

bool _viTimeagoInitialized = false;

void _ensureViTimeago() {
  if (!_viTimeagoInitialized) {
    timeago.setLocaleMessages('vi', timeago.ViMessages());
    _viTimeagoInitialized = true;
  }
}

/// Format currency in VNĐ (e.g., 1.500.000 đ).
String formatCurrency(num? amount, {String suffix = 'đ'}) {
  final value = amount ?? 0;
  final formatter = NumberFormat('#,###', 'vi_VN');
  return '${formatter.format(value.round())} $suffix';
}

/// Format compact Vietnamese real-estate price (e.g., 2,5 tỷ / 850 triệu).
String formatCompactPrice(num? amount) {
  final value = (amount ?? 0).toDouble();
  if (value <= 0) return 'Thỏa thuận';
  if (value >= 1000000000) {
    final billions = value / 1000000000;
    final formatted = billions.truncateToDouble() == billions
        ? billions.toStringAsFixed(0)
        : billions.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    return '${formatted.replaceAll('.', ',')} tỷ';
  }
  if (value >= 1000000) {
    final millions = value / 1000000;
    final formatted = millions.truncateToDouble() == millions
        ? millions.toStringAsFixed(0)
        : millions.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
    return '${formatted.replaceAll('.', ',')} triệu';
  }
  return formatCurrency(value);
}

/// Format area in m².
String formatArea(num? area) {
  if (area == null || area <= 0) return '';
  final formatted = area.truncateToDouble() == area
      ? area.toStringAsFixed(0)
      : area.toStringAsFixed(1);
  return '$formatted m²';
}

/// Format relative time safely in Vietnamese.
String formatTimeAgo(String? dateString) {
  if (dateString == null || dateString.isEmpty) return '';
  final parsed = DateTime.tryParse(dateString);
  if (parsed == null) return '';
  _ensureViTimeago();
  return timeago.format(parsed.toLocal(), locale: 'vi');
}

/// Format date as dd/MM/yyyy safely.
String formatDate(String? dateString) {
  if (dateString == null || dateString.isEmpty) return '';
  final parsed = DateTime.tryParse(dateString);
  if (parsed == null) return dateString;
  return DateFormat('dd/MM/yyyy').format(parsed.toLocal());
}

/// Format date with time as dd/MM/yyyy HH:mm safely.
String formatDateTime(String? dateString) {
  if (dateString == null || dateString.isEmpty) return '';
  final parsed = DateTime.tryParse(dateString);
  if (parsed == null) return dateString;
  return DateFormat('dd/MM/yyyy HH:mm').format(parsed.toLocal());
}

/// Normalize remote image URL; filters invalid blob URLs.
String? normalizeImageUrl(String? rawUrl) {
  if (rawUrl == null) return null;
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty || trimmed.startsWith('blob:')) return null;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  if (trimmed.startsWith('//')) return 'https:$trimmed';
  if (trimmed.startsWith('/')) return 'https://storage.khodat.com$trimmed';
  return 'https://storage.khodat.com/khodat/$trimmed';
}
