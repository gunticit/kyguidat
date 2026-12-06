class AdminPaymentItem {
  final int id;
  final String transactionId;
  final String method;
  final double amount;
  final String status;
  final String? adminNote;
  final String? processedByName;
  final String userName;
  final String userPhoneOrEmail;
  final String createdAt;

  const AdminPaymentItem({
    required this.id,
    required this.transactionId,
    required this.method,
    required this.amount,
    required this.status,
    this.adminNote,
    this.processedByName,
    required this.userName,
    required this.userPhoneOrEmail,
    required this.createdAt,
  });

  factory AdminPaymentItem.fromJson(Map<String, dynamic> j) {
    final u = j['user'] is Map ? j['user'] as Map : null;
    final pb = j['processed_by'] is Map ? j['processed_by'] as Map : null;
    return AdminPaymentItem(
      id: _toInt(j['id']),
      transactionId: j['transaction_id']?.toString() ?? '#${j['id']}',
      method: j['method']?.toString() ?? 'bank_transfer',
      amount: _toDouble(j['amount']),
      status: j['status']?.toString() ?? 'pending',
      adminNote: j['admin_note']?.toString(),
      processedByName: pb?['name']?.toString(),
      userName: u?['name']?.toString() ?? 'Khách hàng',
      userPhoneOrEmail:
          (u?['phone']?.toString().isNotEmpty == true ? u!['phone'] : u?['email'])
                  ?.toString() ??
              '',
      createdAt: j['created_at']?.toString() ?? '',
    );
  }

  String get methodLabel => switch (method) {
        'bank_transfer' => 'Chuyển khoản thủ công',
        'sepay' => 'VietQR (Sepay)',
        'admin_manual' => 'Admin cộng tay',
        'vnpay' => 'VNPay',
        'momo' => 'MoMo',
        _ => method.toUpperCase(),
      };
}

class AdminWalletTxItem {
  final int id;
  final String type;
  final double amount;
  final double balanceBefore;
  final double balanceAfter;
  final String? description;
  final String? note;
  final String userName;
  final String userContact;
  final String adminName;
  final String createdAt;

  const AdminWalletTxItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    this.description,
    this.note,
    required this.userName,
    required this.userContact,
    required this.adminName,
    required this.createdAt,
  });

  factory AdminWalletTxItem.fromJson(Map<String, dynamic> j) {
    final w = j['wallet'] is Map ? j['wallet'] as Map : null;
    final u = w != null && w['user'] is Map ? w['user'] as Map : null;
    final a = j['admin'] is Map ? j['admin'] as Map : null;
    return AdminWalletTxItem(
      id: _toInt(j['id']),
      type: j['type']?.toString() ?? '',
      amount: _toDouble(j['amount']),
      balanceBefore: _toDouble(j['balance_before']),
      balanceAfter: _toDouble(j['balance_after']),
      description: j['description']?.toString(),
      note: j['note']?.toString(),
      userName: u?['name']?.toString() ?? 'Khách hàng',
      userContact:
          (u?['phone']?.toString().isNotEmpty == true ? u!['phone'] : u?['email'])
                  ?.toString() ??
              '',
      adminName: a?['name']?.toString() ?? 'Hệ thống',
      createdAt: j['created_at']?.toString() ?? '',
    );
  }

  String get typeLabel => switch (type) {
        'deposit' => 'Nạp tiền',
        'admin_topup' => 'Admin cộng tay',
        'purchase' => 'Mua gói',
        'refund' => 'Hoàn tiền',
        'withdraw' => 'Rút tiền',
        _ => type.toUpperCase(),
      };
}

class AdminCustomerSummary {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final double walletBalance;
  final String? activePackageName;
  final int consignmentsCount;

  const AdminCustomerSummary({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.walletBalance,
    this.activePackageName,
    required this.consignmentsCount,
  });

  factory AdminCustomerSummary.fromJson(Map<String, dynamic> j) {
    final w = j['wallet'] is Map ? j['wallet'] as Map : null;
    final ups = j['user_packages'] is List ? j['user_packages'] as List : const [];
    String? pkgName;
    if (ups.isNotEmpty && ups.first is Map) {
      final first = ups.first as Map;
      final pp = first['posting_package'];
      if (pp is Map) pkgName = pp['name']?.toString();
    }
    return AdminCustomerSummary(
      id: _toInt(j['id']),
      name: j['name']?.toString() ?? '',
      email: j['email']?.toString() ?? '',
      phone: j['phone']?.toString(),
      walletBalance: _toDouble(w?['balance']),
      activePackageName: pkgName,
      consignmentsCount: _toInt(j['consignments_count']),
    );
  }
}

class AdminUserPackageItem {
  final int id;
  final String userName;
  final String userContact;
  final String packageName;
  final double amountPaid;
  final String startedAt;
  final String expiresAt;
  final int totalDays;
  final int remainingDays;
  final int postsUsed;
  final String remainingPostsLabel;
  final String status;
  final double proratedRefundPreview;
  final String? cancelReason;
  final String? refundMode;
  final double? refundAmount;
  final String? cancelledByName;

  const AdminUserPackageItem({
    required this.id,
    required this.userName,
    required this.userContact,
    required this.packageName,
    required this.amountPaid,
    required this.startedAt,
    required this.expiresAt,
    required this.totalDays,
    required this.remainingDays,
    required this.postsUsed,
    required this.remainingPostsLabel,
    required this.status,
    required this.proratedRefundPreview,
    this.cancelReason,
    this.refundMode,
    this.refundAmount,
    this.cancelledByName,
  });

  factory AdminUserPackageItem.fromJson(Map<String, dynamic> j) {
    final u = j['user'] is Map ? j['user'] as Map : null;
    final pp = j['posting_package'] is Map ? j['posting_package'] as Map : null;
    final cb = j['cancelled_by'] is Map ? j['cancelled_by'] as Map : null;
    return AdminUserPackageItem(
      id: _toInt(j['id']),
      userName: u?['name']?.toString() ?? 'Khách hàng',
      userContact:
          (u?['phone']?.toString().isNotEmpty == true ? u!['phone'] : u?['email'])
                  ?.toString() ??
              '',
      packageName: pp?['name']?.toString() ?? 'Gói đăng bài',
      amountPaid: _toDouble(j['amount_paid']),
      startedAt: j['started_at']?.toString() ?? '',
      expiresAt: j['expires_at']?.toString() ?? '',
      totalDays: _toInt(j['total_days']),
      remainingDays: _toInt(j['remaining_days']),
      postsUsed: _toInt(j['posts_used']),
      remainingPostsLabel: j['remaining_posts']?.toString() ?? '0',
      status: j['status']?.toString() ?? 'active',
      proratedRefundPreview: _toDouble(j['prorated_refund_preview']),
      cancelReason: j['cancel_reason']?.toString(),
      refundMode: j['refund_mode']?.toString(),
      refundAmount:
          j['refund_amount'] != null ? _toDouble(j['refund_amount']) : null,
      cancelledByName: cb?['name']?.toString(),
    );
  }
}

int _toInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.round();
  return double.tryParse(v?.toString() ?? '')?.round() ?? 0;
}

double _toDouble(dynamic v) {
  if (v is double) return v;
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '') ?? 0;
}
