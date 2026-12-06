import 'dart:convert';
import '../../../core/utils/formatters.dart';

/// Full Kho Đất real-estate consignment model aligned with backend & Go API.
class Consignment {
  final int id;
  final int? orderNumber;
  final String? code;
  final String? category;
  final String title;
  final String? description;
  final String address;
  final String? province;
  final String? ward;
  final String? googleMapLink;
  final double? latitude;
  final double? longitude;
  final double price;
  final double? minPrice;
  final String sellerPhone;
  final String? consignerName;
  final String? consignerPhone;
  final String status;
  final String? rejectReason;
  final String? featuredImage;
  final List<String> images;
  final List<String> descriptionFiles;
  final List<String> landTypes;
  final List<String> landDirections;
  final String? areaDimensions;
  final String? areaRange;
  final double? residentialArea;
  final String? residentialType;
  final double? frontageActual;
  final String? hasHouse;
  final String? road;
  final String? roadDisplay;
  final double? floorArea;
  final String? sheetNumber;
  final String? parcelNumber;
  final String? seoUrl;
  final String? noteToAdmin;
  final bool autoDeactivated;
  final String? expiresAt;
  final String? publishedAt;
  final String createdAt;

  const Consignment({
    required this.id,
    this.orderNumber,
    this.code,
    this.category,
    required this.title,
    this.description,
    required this.address,
    this.province,
    this.ward,
    this.googleMapLink,
    this.latitude,
    this.longitude,
    required this.price,
    this.minPrice,
    required this.sellerPhone,
    this.consignerName,
    this.consignerPhone,
    required this.status,
    this.rejectReason,
    this.featuredImage,
    this.images = const [],
    this.descriptionFiles = const [],
    this.landTypes = const [],
    this.landDirections = const [],
    this.areaDimensions,
    this.areaRange,
    this.residentialArea,
    this.residentialType,
    this.frontageActual,
    this.hasHouse,
    this.road,
    this.roadDisplay,
    this.floorArea,
    this.sheetNumber,
    this.parcelNumber,
    this.seoUrl,
    this.noteToAdmin,
    this.autoDeactivated = false,
    this.expiresAt,
    this.publishedAt,
    required this.createdAt,
  });

  bool get hasValidCoordinates =>
      latitude != null &&
      longitude != null &&
      latitude!.abs() > 0.001 &&
      longitude!.abs() > 0.001 &&
      latitude! >= -90 &&
      latitude! <= 90 &&
      longitude! >= -180 &&
      longitude! <= 180;

  String get detailSlugOrId =>
      (seoUrl != null && seoUrl!.isNotEmpty) ? seoUrl! : id.toString();

  String get displayCode {
    if (orderNumber != null && orderNumber! > 0) return '#$orderNumber';
    if (code != null && code!.isNotEmpty) return code!;
    return '#$id';
  }

  /// All valid normalized remote URLs (filtering base64/blob).
  List<String> get galleryImages {
    final result = <String>[];
    void addIfValid(String? raw) {
      if (raw == null || raw.startsWith('data:')) return;
      final normalized = normalizeImageUrl(raw);
      if (normalized != null && !result.contains(normalized)) {
        result.add(normalized);
      }
    }

    for (final img in images) {
      addIfValid(img);
    }
    if (result.isEmpty) {
      addIfValid(featuredImage);
    }
    return result;
  }

  String? get displayImage {
    final gallery = galleryImages;
    if (gallery.isNotEmpty) return gallery.first;
    final featured = normalizeImageUrl(featuredImage);
    return (featured != null && !featured.startsWith('data:')) ? featured : null;
  }

  String get locationSummary {
    final parts = <String>[
      if (ward != null && ward!.isNotEmpty) ward!,
      if (province != null && province!.isNotEmpty) province!,
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    return address;
  }

  bool get isExpired {
    if (expiresAt == null || expiresAt!.isEmpty) return false;
    final parsed = DateTime.tryParse(expiresAt!);
    return parsed != null && parsed.isBefore(DateTime.now());
  }

  String get effectiveStatus {
    if ((status == 'approved' || status == 'selling') && isExpired) {
      return 'deactivated';
    }
    return status;
  }

  int? get daysRemaining {
    if (status != 'approved' && status != 'selling') return null;
    DateTime? expireDate =
        expiresAt != null ? DateTime.tryParse(expiresAt!) : null;
    if (expireDate == null && publishedAt != null) {
      final pub = DateTime.tryParse(publishedAt!);
      if (pub != null) expireDate = pub.add(const Duration(days: 30));
    }
    if (expireDate == null) return null;
    return expireDate.difference(DateTime.now()).inDays;
  }

  factory Consignment.fromJson(Map<String, dynamic> json) {
    return Consignment(
      id: _toInt(json['id']),
      orderNumber: _toNullableInt(json['order_number']),
      code: json['code']?.toString(),
      category: json['category'] is Map
          ? json['category']['name']?.toString()
          : json['category']?.toString(),
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      address: json['address']?.toString() ?? '',
      province: json['province']?.toString(),
      ward: json['ward']?.toString(),
      googleMapLink: json['google_map_link']?.toString(),
      latitude: _toNullableDouble(json['latitude'] ?? json['lat']),
      longitude: _toNullableDouble(json['longitude'] ?? json['lng']),
      price: _toNullableDouble(json['price']) ?? 0,
      minPrice: _toNullableDouble(json['min_price']),
      sellerPhone: json['seller_phone']?.toString() ??
          json['consigner_phone']?.toString() ??
          '',
      consignerName: json['consigner_name']?.toString(),
      consignerPhone: json['consigner_phone']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      rejectReason: json['reject_reason']?.toString(),
      featuredImage: (json['featured_image'] ?? json['image'])?.toString(),
      images: _toStringList(json['images']),
      descriptionFiles: _toStringList(json['description_files']),
      landTypes: _toStringList(json['land_types']),
      landDirections: _toStringList(json['land_directions']),
      areaDimensions: json['area_dimensions']?.toString(),
      areaRange: json['area_range']?.toString(),
      residentialArea: _toNullableDouble(json['residential_area']),
      residentialType: json['residential_type']?.toString(),
      frontageActual: _toNullableDouble(json['frontage_actual']),
      hasHouse: json['has_house']?.toString(),
      road: json['road']?.toString(),
      roadDisplay: json['road_display']?.toString(),
      floorArea: _toNullableDouble(json['floor_area']),
      sheetNumber: json['sheet_number']?.toString(),
      parcelNumber: json['parcel_number']?.toString(),
      seoUrl: json['seo_url']?.toString(),
      noteToAdmin: json['note_to_admin']?.toString(),
      autoDeactivated:
          json['auto_deactivated'] == true || json['auto_deactivated'] == 1,
      expiresAt: json['expires_at']?.toString(),
      publishedAt: json['published_at']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
    );
  }

  static int _toInt(dynamic v) => _toNullableInt(v) ?? 0;

  static int? _toNullableInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  static double? _toNullableDouble(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim());
    return null;
  }

  static List<String> _toStringList(dynamic v) {
    if (v is List) {
      return v.where((e) => e != null).map((e) => e.toString()).toList();
    }
    if (v is String && v.trim().startsWith('[')) {
      try {
        final decoded = jsonDecode(v);
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }
    return const [];
  }
}
