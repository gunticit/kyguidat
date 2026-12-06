/// Helpers for parsing and reading Vietnamese real-estate prices in words.
double? parsePriceDigits(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return double.tryParse(digits);
}

/// Formats raw numeric digits with dot thousands separators (e.g. 2.500.000.000).
String formatDigitsWithDots(String raw) {
  final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return '';
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    if (i > 0 && remaining % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return buf.toString();
}

/// Converts a VND integer amount into natural Vietnamese words (e.g. "Hai tỷ năm trăm triệu đồng").
String priceToVietnameseWords(num? amount) {
  if (amount == null || amount <= 0) return '';
  final value = amount.round();
  if (value == 0) return 'Không đồng';
  if (value >= 1000000000000000) return 'Số tiền quá lớn';

  const units = ['', 'nghìn', 'triệu', 'tỷ', 'nghìn tỷ'];
  final groups = <int>[];
  var remaining = value;
  while (remaining > 0) {
    groups.add(remaining % 1000);
    remaining ~/= 1000;
  }

  final parts = <String>[];
  for (var i = groups.length - 1; i >= 0; i--) {
    final group = groups[i];
    if (group == 0) continue;
    final isHighest = i == groups.length - 1;
    final text = _readThreeDigits(group, readZeroHundred: !isHighest);
    final unit = i < units.length ? units[i] : '';
    parts.add(unit.isEmpty ? text : '$text $unit');
  }

  if (parts.isEmpty) return '';
  final joined = parts.join(' ').trim();
  final capitalized = joined[0].toUpperCase() + joined.substring(1);
  return '$capitalized đồng';
}

String _readThreeDigits(int n, {required bool readZeroHundred}) {
  const digits = [
    'không',
    'một',
    'hai',
    'ba',
    'bốn',
    'năm',
    'sáu',
    'bảy',
    'tám',
    'chín',
  ];

  final hundred = n ~/ 100;
  final ten = (n % 100) ~/ 10;
  final one = n % 10;
  final buf = <String>[];

  if (hundred > 0 || readZeroHundred) {
    buf.add('${digits[hundred]} trăm');
  }

  if (ten == 0) {
    if (one > 0) {
      if (hundred > 0 || readZeroHundred) buf.add('lẻ');
      buf.add(digits[one]);
    }
  } else if (ten == 1) {
    buf.add('mười');
    if (one == 5) {
      buf.add('lăm');
    } else if (one > 0) {
      buf.add(digits[one]);
    }
  } else {
    buf.add('${digits[ten]} mươi');
    if (one == 1) {
      buf.add('mốt');
    } else if (one == 4) {
      buf.add('tư');
    } else if (one == 5) {
      buf.add('lăm');
    } else if (one > 0) {
      buf.add(digits[one]);
    }
  }

  return buf.join(' ');
}
