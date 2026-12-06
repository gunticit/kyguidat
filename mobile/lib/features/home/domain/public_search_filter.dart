/// Immutable search & deep filter state matching all 15+ filters on `khodat.com`.
class PublicSearchFilter {
  final String search;
  final String? province;
  final String? district;
  final String? propertyType;
  final String? houseOnLand;
  final String? floorAreaRange;
  final String? priceRange;
  final String? thoCu;
  final String? roadType;
  final String? frontage;
  final String? areaRange;
  final String? direction;
  final String? soTo;
  final String? soThua;
  final String? phone;
  final String? sort;

  const PublicSearchFilter({
    this.search = '',
    this.province,
    this.district,
    this.propertyType,
    this.houseOnLand,
    this.floorAreaRange,
    this.priceRange,
    this.thoCu,
    this.roadType,
    this.frontage,
    this.areaRange,
    this.direction,
    this.soTo,
    this.soThua,
    this.phone,
    this.sort,
  });

  int get activeFilterCount {
    var count = 0;
    for (final v in [
      province,
      district,
      propertyType,
      houseOnLand,
      floorAreaRange,
      priceRange,
      thoCu,
      roadType,
      frontage,
      areaRange,
      direction,
      soTo,
      soThua,
      phone,
      sort,
    ]) {
      if (v != null && v.trim().isNotEmpty) count++;
    }
    return count;
  }

  bool get isEmpty => search.trim().isEmpty && activeFilterCount == 0;

  Map<String, dynamic> toQueryParameters() {
    final map = <String, dynamic>{};
    void put(String key, String? value) {
      if (value != null && value.trim().isNotEmpty) {
        map[key] = value.trim();
      }
    }

    put('search', search);
    put('province', province);
    put('district', district);
    put('property_type', propertyType);
    put('house_on_land', houseOnLand);
    if (houseOnLand == 'co') put('floor_area_range', floorAreaRange);
    put('price_range', priceRange);
    put('tho_cu', thoCu);
    put('road_type', roadType);
    put('frontage', frontage);
    put('area_range', areaRange);
    put('direction', direction);
    put('so_to', soTo);
    put('so_thua', soThua);
    put('phone', phone);
    put('sort', sort);
    return map;
  }

  PublicSearchFilter copyWith({
    String? search,
    String? province,
    bool clearProvince = false,
    String? district,
    bool clearDistrict = false,
    String? propertyType,
    bool clearPropertyType = false,
    String? houseOnLand,
    bool clearHouseOnLand = false,
    String? floorAreaRange,
    bool clearFloorAreaRange = false,
    String? priceRange,
    bool clearPriceRange = false,
    String? thoCu,
    bool clearThoCu = false,
    String? roadType,
    bool clearRoadType = false,
    String? frontage,
    bool clearFrontage = false,
    String? areaRange,
    bool clearAreaRange = false,
    String? direction,
    bool clearDirection = false,
    String? soTo,
    bool clearSoTo = false,
    String? soThua,
    bool clearSoThua = false,
    String? phone,
    bool clearPhone = false,
    String? sort,
    bool clearSort = false,
  }) {
    return PublicSearchFilter(
      search: search ?? this.search,
      province: clearProvince ? null : (province ?? this.province),
      district: clearDistrict ? null : (district ?? this.district),
      propertyType: clearPropertyType ? null : (propertyType ?? this.propertyType),
      houseOnLand: clearHouseOnLand ? null : (houseOnLand ?? this.houseOnLand),
      floorAreaRange:
          clearFloorAreaRange ? null : (floorAreaRange ?? this.floorAreaRange),
      priceRange: clearPriceRange ? null : (priceRange ?? this.priceRange),
      thoCu: clearThoCu ? null : (thoCu ?? this.thoCu),
      roadType: clearRoadType ? null : (roadType ?? this.roadType),
      frontage: clearFrontage ? null : (frontage ?? this.frontage),
      areaRange: clearAreaRange ? null : (areaRange ?? this.areaRange),
      direction: clearDirection ? null : (direction ?? this.direction),
      soTo: clearSoTo ? null : (soTo ?? this.soTo),
      soThua: clearSoThua ? null : (soThua ?? this.soThua),
      phone: clearPhone ? null : (phone ?? this.phone),
      sort: clearSort ? null : (sort ?? this.sort),
    );
  }
}

/// Administrative Province & its nested Wards from `/api/public/provinces`.
class ProvinceItem {
  final String name;
  final String slug;
  final List<String> wards;

  const ProvinceItem({
    required this.name,
    required this.slug,
    this.wards = const [],
  });

  factory ProvinceItem.fromJson(Map<String, dynamic> json) {
    final rawWards = json['wards'];
    final wards = <String>[];
    if (rawWards is List) {
      for (final w in rawWards) {
        if (w is Map && w['name'] != null) {
          wards.add(w['name'].toString());
        } else if (w is String) {
          wards.add(w);
        }
      }
    }
    return ProvinceItem(
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      wards: wards,
    );
  }
}

/// Featured province item from `/api/public/featured-provinces`.
class FeaturedProvince {
  final String name;
  final int count;
  final String? imageUrl;

  const FeaturedProvince({
    required this.name,
    required this.count,
    this.imageUrl,
  });

  factory FeaturedProvince.fromJson(Map<String, dynamic> json) {
    String? img;
    final images = json['images'];
    if (images is List && images.isNotEmpty) {
      img = images.first?.toString();
    } else if (json['image'] != null) {
      img = json['image'].toString();
    }
    final rawCount = json['count'] ?? json['consignments_count'] ?? 0;
    return FeaturedProvince(
      name: json['name']?.toString() ?? '',
      count: rawCount is num ? rawCount.toInt() : int.tryParse('$rawCount') ?? 0,
      imageUrl: img,
    );
  }
}
