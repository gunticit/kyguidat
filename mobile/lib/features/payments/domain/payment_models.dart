/// Domain models and VietQR helpers for Wallet Deposits (Sepay & Manual Bank Transfer).
class BankTransferInfo {
  final String bankName;
  final String accountNumber;
  final String accountName;
  final String? branch;
  final String transferContent;
  final int amount;

  const BankTransferInfo({
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
    this.branch,
    required this.transferContent,
    required this.amount,
  });

  factory BankTransferInfo.fromJson(
    Map<String, dynamic> json, {
    String? overrideContent,
    int? overrideAmount,
  }) {
    final amountRaw = overrideAmount ?? json['amount'];
    return BankTransferInfo(
      bankName: json['bank_name']?.toString() ?? '',
      accountNumber: json['account_number']?.toString() ?? '',
      accountName: json['account_name']?.toString() ?? '',
      branch: json['branch']?.toString(),
      transferContent:
          overrideContent ?? json['transfer_content']?.toString() ?? '',
      amount: _toInt(amountRaw),
    );
  }

  /// Resolves Vietnamese bank short code supported by img.vietqr.io.
  static String resolveVietQrBankCode(String rawBankName) {
    final normalized = rawBankName.trim().toLowerCase().replaceAll(' ', '');
    const map = <String, String>{
      'vietcombank': 'VCB',
      'vcb': 'VCB',
      'mbbank': 'MB',
      'mb': 'MB',
      'quandoi': 'MB',
      'techcombank': 'TCB',
      'tcb': 'TCB',
      'acb': 'ACB',
      'bidv': 'BIDV',
      'vietinbank': 'ICB',
      'icb': 'ICB',
      'vpbank': 'VPB',
      'vpb': 'VPB',
      'tpbank': 'TPB',
      'tpb': 'TPB',
      'sacombank': 'STB',
      'stb': 'STB',
      'agribank': 'VBA',
      'vba': 'VBA',
      'ocb': 'OCB',
      'msb': 'MSB',
      'shb': 'SHB',
      'hdbank': 'HDB',
      'vib': 'VIB',
    };
    for (final entry in map.entries) {
      if (normalized.contains(entry.key)) return entry.value;
    }
    return Uri.encodeComponent(rawBankName.trim());
  }

  /// Sepay auto-credit transfer syntax matching `SepayController.php`.
  static String buildSepayContent(String phone, int amount) {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return 'KHODAT $cleanPhone $amount';
  }

  /// Generates a safe HTTPS VietQR image URL (`compact2` template).
  String? buildVietQrUrl() {
    if (bankName.trim().isEmpty || accountNumber.trim().isEmpty) return null;
    final bankCode = resolveVietQrBankCode(bankName);
    final acc = accountNumber.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    if (acc.isEmpty) return null;
    return Uri.https(
      'img.vietqr.io',
      '/image/$bankCode-$acc-compact2.png',
      {
        if (amount > 0) 'amount': amount.toString(),
        if (transferContent.isNotEmpty) 'addInfo': transferContent,
        if (accountName.isNotEmpty) 'accountName': accountName,
      },
    ).toString();
  }

  static int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.round();
    return double.tryParse(v.toString())?.round() ?? 0;
  }
}

class PaymentRecord {
  final int id;
  final String transactionId;
  final String method;
  final double amount;
  final double netAmount;
  final String status;
  final String createdAt;
  final String? paidAt;

  const PaymentRecord({
    required this.id,
    required this.transactionId,
    required this.method,
    required this.amount,
    required this.netAmount,
    required this.status,
    required this.createdAt,
    this.paidAt,
  });

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    return PaymentRecord(
      id: BankTransferInfo._toInt(json['id']),
      transactionId: json['transaction_id']?.toString() ?? '#${json['id'] ?? ''}',
      method: json['method']?.toString() ?? 'bank_transfer',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      netAmount: double.tryParse(
            (json['net_amount'] ?? json['amount'])?.toString() ?? '0',
          ) ??
          0,
      status: json['status']?.toString() ?? 'pending',
      createdAt: json['created_at']?.toString() ?? '',
      paidAt: json['paid_at']?.toString(),
    );
  }

  String get methodLabel => switch (method) {
        'sepay' => 'VietQR tự động (Sepay)',
        'bank_transfer' => 'Chuyển khoản ngân hàng',
        'admin_manual' => 'Admin cộng tiền',
        'vnpay' => 'VNPay',
        'momo' => 'MoMo',
        _ => method.toUpperCase(),
      };
}

class WalletTransactionRecord {
  final int id;
  final String type;
  final double amount;
  final double balanceBefore;
  final double balanceAfter;
  final String? description;
  final String? note;
  final String? adminName;
  final String createdAt;

  const WalletTransactionRecord({
    required this.id,
    required this.type,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    this.description,
    this.note,
    this.adminName,
    required this.createdAt,
  });

  factory WalletTransactionRecord.fromJson(Map<String, dynamic> json) {
    final admin = json['admin'];
    return WalletTransactionRecord(
      id: BankTransferInfo._toInt(json['id']),
      type: json['type']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      balanceBefore:
          double.tryParse(json['balance_before']?.toString() ?? '0') ?? 0,
      balanceAfter:
          double.tryParse(json['balance_after']?.toString() ?? '0') ?? 0,
      description: json['description']?.toString(),
      note: json['note']?.toString(),
      adminName: admin is Map ? admin['name']?.toString() : null,
      createdAt: json['created_at']?.toString() ?? '',
    );
  }

  String get typeLabel => switch (type) {
        'deposit' => 'Nạp tiền',
        'admin_topup' => 'Admin cộng tiền',
        'purchase' => 'Mua gói đăng bài',
        'refund' => 'Hoàn tiền hủy gói',
        'withdraw' => 'Rút tiền',
        _ => type.toUpperCase(),
      };
}
