/// User posting quota returned by `GET /api/posting-quota`.
class PostingQuota {
  final int freePostsRemaining;
  final int packagePostsRemaining;
  final int totalRemaining;
  final bool canPost;
  final bool isUnlimited;
  final String? activePackageName;
  final String? activePackageExpiresAt;
  final int? activePackageRemainingDays;
  final int totalConsignments;

  const PostingQuota({
    this.freePostsRemaining = 0,
    this.packagePostsRemaining = 0,
    this.totalRemaining = 0,
    this.canPost = false,
    this.isUnlimited = false,
    this.activePackageName,
    this.activePackageExpiresAt,
    this.activePackageRemainingDays,
    this.totalConsignments = 0,
  });

  factory PostingQuota.fromJson(Map<String, dynamic> json) {
    final pkg = json['active_package'] is Map
        ? Map<String, dynamic>.from(json['active_package'] as Map)
        : null;
    final postLimit = _toInt(pkg?['post_limit']);
    final isUnlimited = pkg != null && postLimit == -1;

    return PostingQuota(
      freePostsRemaining: _toInt(json['free_posts_remaining']),
      packagePostsRemaining: _toInt(json['package_posts_remaining']),
      totalRemaining: _toInt(json['total_remaining']),
      canPost: json['can_post'] == true || json['can_post'] == 1,
      isUnlimited: isUnlimited,
      activePackageName: pkg?['name']?.toString(),
      activePackageExpiresAt: pkg?['expires_at']?.toString(),
      activePackageRemainingDays: pkg?['remaining_days'] != null
          ? _toInt(pkg?['remaining_days'])
          : null,
      totalConsignments: _toInt(json['total_consignments']),
    );
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }
}
