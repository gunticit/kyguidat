/// Domain models for Posting Packages (`GET /posting-packages`, `/my-packages/current`, `/my-packages`).
class PostingPackageModel {
  final int id;
  final String name;
  final String slug;
  final String? description;
  final int durationMonths;
  final double price;
  final double? originalPrice;
  final int discountPercentage;
  final int postLimit;
  final int featuredPosts;
  final bool prioritySupport;
  final List<String> features;
  final bool isPopular;

  const PostingPackageModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    required this.durationMonths,
    required this.price,
    this.originalPrice,
    this.discountPercentage = 0,
    this.postLimit = -1,
    this.featuredPosts = 0,
    this.prioritySupport = false,
    this.features = const [],
    this.isPopular = false,
  });

  bool get isUnlimited => postLimit < 0;

  factory PostingPackageModel.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    final features = rawFeatures is List
        ? rawFeatures.where((e) => e != null).map((e) => e.toString()).toList()
        : const <String>[];
    return PostingPackageModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      description: json['description']?.toString(),
      durationMonths: _toInt(json['duration_months'], fallback: 1),
      price: _toDouble(json['price']),
      originalPrice: json['original_price'] != null
          ? _toDouble(json['original_price'])
          : null,
      discountPercentage: _toInt(json['discount_percentage']),
      postLimit: _toInt(json['post_limit'], fallback: -1),
      featuredPosts: _toInt(json['featured_posts']),
      prioritySupport:
          json['priority_support'] == true || json['priority_support'] == 1,
      features: features,
      isPopular: json['is_popular'] == true || json['is_popular'] == 1,
    );
  }

  static int _toInt(dynamic v, {int fallback = 0}) {
    if (v == null) return fallback;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  static double _toDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }
}

class CurrentPackageSummary {
  final String? packageName;
  final int? durationMonths;
  final String? startedAt;
  final String? expiresAt;
  final int? remainingDays;
  final dynamic remainingPosts;
  final bool hasActivePackage;
  final int freePostsRemaining;
  final bool canPost;

  const CurrentPackageSummary({
    this.packageName,
    this.durationMonths,
    this.startedAt,
    this.expiresAt,
    this.remainingDays,
    this.remainingPosts,
    this.hasActivePackage = false,
    this.freePostsRemaining = 0,
    this.canPost = false,
  });

  factory CurrentPackageSummary.fromJson(Map<String, dynamic> root) {
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : null;
    return CurrentPackageSummary(
      packageName: data?['package_name']?.toString(),
      durationMonths: data?['duration_months'] != null
          ? PostingPackageModel._toInt(data?['duration_months'])
          : null,
      startedAt: data?['started_at']?.toString(),
      expiresAt: data?['expires_at']?.toString(),
      remainingDays: data?['remaining_days'] != null
          ? PostingPackageModel._toInt(data?['remaining_days'])
          : null,
      remainingPosts: data?['remaining_posts'],
      hasActivePackage: data != null,
      freePostsRemaining:
          PostingPackageModel._toInt(root['free_posts_remaining']),
      canPost: root['can_post'] == true || root['can_post'] == 1,
    );
  }
}

class UserPackageHistoryItem {
  final int id;
  final String packageName;
  final int durationMonths;
  final double amountPaid;
  final String startedAt;
  final String expiresAt;
  final int remainingDays;
  final String status;
  final bool isActive;

  const UserPackageHistoryItem({
    required this.id,
    required this.packageName,
    required this.durationMonths,
    required this.amountPaid,
    required this.startedAt,
    required this.expiresAt,
    required this.remainingDays,
    required this.status,
    required this.isActive,
  });

  factory UserPackageHistoryItem.fromJson(Map<String, dynamic> json) {
    return UserPackageHistoryItem(
      id: PostingPackageModel._toInt(json['id']),
      packageName: json['package_name']?.toString() ?? 'Gói đăng bài',
      durationMonths: PostingPackageModel._toInt(json['duration_months']),
      amountPaid: PostingPackageModel._toDouble(json['amount_paid']),
      startedAt: json['started_at']?.toString() ?? '',
      expiresAt: json['expires_at']?.toString() ?? '',
      remainingDays: PostingPackageModel._toInt(json['remaining_days']),
      status: json['status']?.toString() ?? 'active',
      isActive: json['is_active'] == true || json['is_active'] == 1,
    );
  }
}
