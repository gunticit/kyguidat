/// Vietnamese display label maps & dropdown options matching `khodat.com`.
class PropertyLabels {
  PropertyLabels._();

  static const List<(String, String)> propertyTypes = [
    ('dat_nen', 'Đất nền'),
    ('dat_tai_dinh_cu', 'Đất tái định cư'),
    ('dat_sao', 'Đất sào'),
    ('dat_ray', 'Đất rẫy'),
    ('bat_dong_san_nghi_duong', 'BĐS nghỉ dưỡng'),
    ('dat_phan_lo_du_an', 'Đất phân lô dự án'),
    ('chung_cu', 'Chung cư'),
    ('dang_su_dung_kinh_doanh', 'Kinh doanh'),
    ('khac', 'Khác'),
  ];

  static const List<(String, String)> priceRanges = [
    ('0-500', 'Dưới 500 triệu'),
    ('500-1000', '500 triệu - 1 tỷ'),
    ('1000-2000', '1 - 2 tỷ'),
    ('2000-5000', '2 - 5 tỷ'),
    ('5000+', 'Trên 5 tỷ'),
  ];

  static const List<(String, String)> houseOnLandOptions = [
    ('co', 'Có nhà'),
    ('khong', 'Chưa có nhà'),
  ];

  static const List<(String, String)> floorAreaRanges = [
    ('0-50', 'Dưới 50 m²'),
    ('50-100', '50 - 100 m²'),
    ('100-200', '100 - 200 m²'),
    ('200-500', '200 - 500 m²'),
    ('500+', 'Trên 500 m²'),
  ];

  static const List<(String, String)> thoCuOptions = [
    ('full', '100% thổ cư'),
    ('partial', 'Một phần thổ cư'),
    ('none', 'Chưa có thổ cư'),
  ];

  static const List<(String, String)> roadTypeOptions = [
    ('co', 'Có đường thể hiện'),
    ('khong', 'Không có đường'),
  ];

  static const List<(String, String)> frontageRanges = [
    ('0-5', 'Dưới 5m'),
    ('5-10', '5 - 10m'),
    ('10-20', '10 - 20m'),
    ('20-50', '20m - 50m'),
    ('50+', 'Trên 50m'),
  ];

  static const List<(String, String)> areaRanges = [
    ('duoi_100', 'Dưới 100 m²'),
    ('100_200', '100 - 200 m²'),
    ('200_500', '200 - 500 m²'),
    ('500_1000', '500 - 1.000 m²'),
    ('1000_10000', '1.000 m² - 01 héc ta'),
    ('10000_50000', '01 héc ta - dưới 5 héc ta'),
    ('tren_50000', 'Từ 5 héc ta trở lên'),
  ];

  static const List<(String, String)> directions = [
    ('dong', 'Đông'),
    ('tay', 'Tây'),
    ('nam', 'Nam'),
    ('bac', 'Bắc'),
    ('dong_nam', 'Đông Nam'),
    ('dong_bac', 'Đông Bắc'),
    ('tay_nam', 'Tây Nam'),
    ('tay_bac', 'Tây Bắc'),
  ];

  static const List<(String, String)> sortOptions = [
    ('newest', 'Mới nhất'),
    ('oldest', 'Cũ nhất'),
    ('price_asc', 'Giá thấp đến cao'),
    ('price_desc', 'Giá cao đến thấp'),
    ('area_asc', 'Diện tích nhỏ đến lớn'),
    ('area_desc', 'Diện tích lớn đến nhỏ'),
  ];

  static String landTypeLabel(String key) {
    final normalized = key.replaceAll('-', '_');
    for (final (k, label) in propertyTypes) {
      if (k == normalized) return label;
    }
    return switch (normalized) {
      'dat_nong_nghiep' => 'Đất nông nghiệp',
      'dat_cong_nghiep' => 'Đất công nghiệp',
      'dat_thu_cu' || 'dat_tho_cu' => 'Đất thổ cư',
      'dat_rung' => 'Đất rừng',
      _ => key,
    };
  }

  static String directionLabel(String key) {
    final normalized = key.replaceAll('-', '_');
    for (final (k, label) in directions) {
      if (k == normalized) return label;
    }
    return key;
  }

  static String thoCuLabel(String? key) {
    for (final (k, label) in thoCuOptions) {
      if (k == key) return label;
    }
    return key ?? '';
  }

  static String priceRangeLabel(String key) =>
      _lookup(priceRanges, key);

  static String areaRangeLabel(String key) {
    if (key == 'tren_1000') return 'Trên 1.000 m²';
    return _lookup(areaRanges, key);
  }

  static String frontageLabel(String key) {
    if (key == '20+') return 'Trên 20m';
    return _lookup(frontageRanges, key);
  }

  static String sortLabel(String key) =>
      _lookup(sortOptions, key);

  static String _lookup(List<(String, String)> items, String key) {
    for (final (k, label) in items) {
      if (k == key) return label;
    }
    return key;
  }

  /// Strips HTML tags & decodes common entities cleanly for mobile text display.
  static String stripHtml(String? html) {
    if (html == null || html.trim().isEmpty) return '';
    return html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
