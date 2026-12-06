/// Authenticated Kho Đất user domain model.
class User {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String? avatar;
  final String? role;
  final List<String> roles;
  final double walletBalance;
  final int freePostsRemaining;
  final String? emailVerifiedAt;
  final String createdAt;

  const User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatar,
    this.role,
    this.roles = const [],
    this.walletBalance = 0,
    this.freePostsRemaining = 0,
    this.emailVerifiedAt,
    required this.createdAt,
  });

  bool get isEmailVerified =>
      emailVerifiedAt != null && emailVerifiedAt!.isNotEmpty;

  bool get isAdmin => roles.any((r) => r.toLowerCase() == 'admin');

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'K';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return trimmed[0].toUpperCase();
  }

  factory User.fromJson(Map<String, dynamic> json) {
    final wallet = json['wallet'];
    final rawBalance =
        wallet is Map<String, dynamic> ? wallet['balance'] : json['wallet_balance'];

    final rawRoles = json['roles'];
    final parsedRoles = <String>[];
    if (rawRoles is List) {
      for (final r in rawRoles) {
        if (r is String) {
          parsedRoles.add(r);
        } else if (r is Map<String, dynamic> && r['name'] != null) {
          parsedRoles.add(r['name'].toString());
        }
      }
    }

    return User(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      avatar: json['avatar']?.toString(),
      role: json['role']?.toString() ??
          (parsedRoles.isNotEmpty ? parsedRoles.first : null),
      roles: parsedRoles,
      walletBalance: _toDouble(rawBalance),
      freePostsRemaining: _toInt(json['free_posts_remaining']),
      emailVerifiedAt: json['email_verified_at']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'avatar': avatar,
        'role': role,
        'roles': roles,
        'wallet_balance': walletBalance,
        'free_posts_remaining': freePostsRemaining,
        'email_verified_at': emailVerifiedAt,
        'created_at': createdAt,
      };

  User copyWith({
    String? name,
    String? phone,
    String? avatar,
    double? walletBalance,
    int? freePostsRemaining,
  }) {
    return User(
      id: id,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      avatar: avatar ?? this.avatar,
      role: role,
      roles: roles,
      walletBalance: walletBalance ?? this.walletBalance,
      freePostsRemaining: freePostsRemaining ?? this.freePostsRemaining,
      emailVerifiedAt: emailVerifiedAt,
      createdAt: createdAt,
    );
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  static double _toDouble(dynamic v) {
    if (v is double) return v;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0;
    return 0;
  }
}
