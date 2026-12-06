/// Domain models for Support Tickets & Realtime Messages.
class SupportTicketModel {
  final int id;
  final String ticketNumber;
  final String subject;
  final String category;
  final String priority;
  final String status;
  final String createdAt;
  final String? closedAt;
  final List<SupportMessageModel> messages;

  const SupportTicketModel({
    required this.id,
    required this.ticketNumber,
    required this.subject,
    required this.category,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.closedAt,
    this.messages = const [],
  });

  bool get isClosed => status == 'closed';

  String get categoryLabel => switch (category) {
        'payment' => 'Thanh toán / Ví',
        'consignment' => 'Tin ký gửi',
        'account' => 'Tài khoản',
        'other' => 'Khác',
        _ => 'Hỗ trợ chung',
      };

  String get priorityLabel => switch (priority) {
        'low' => 'Thấp',
        'high' => 'Cao',
        'urgent' => 'Khẩn cấp',
        _ => 'Trung bình',
      };

  factory SupportTicketModel.fromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'];
    final messages = rawMsgs is List
        ? rawMsgs
            .whereType<Map>()
            .map((e) => SupportMessageModel.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : const <SupportMessageModel>[];

    return SupportTicketModel(
      id: _toInt(json['id']),
      ticketNumber:
          json['ticket_number']?.toString() ?? '#${json['id'] ?? ''}',
      subject: json['subject']?.toString() ?? 'Yêu cầu hỗ trợ',
      category: json['category']?.toString() ?? 'general',
      priority: json['priority']?.toString() ?? 'medium',
      status: json['status']?.toString() ?? 'open',
      createdAt: json['created_at']?.toString() ?? '',
      closedAt: json['closed_at']?.toString(),
      messages: messages,
    );
  }

  static int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }
}

class SupportMessageModel {
  final int? id;
  final String? tempId;
  final int? userId;
  final String senderName;
  final String message;
  final bool isAdmin;
  final List<String> attachments;
  final String createdAt;

  const SupportMessageModel({
    this.id,
    this.tempId,
    this.userId,
    required this.senderName,
    required this.message,
    required this.isAdmin,
    this.attachments = const [],
    required this.createdAt,
  });

  factory SupportMessageModel.fromJson(Map<String, dynamic> json) {
    final userObj = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : null;
    final isAdmin = json['is_admin'] == true ||
        json['is_admin'] == 1 ||
        json['isAdmin'] == true ||
        json['role']?.toString() == 'admin';
    final rawAttachments = json['attachments'];
    final attachments = rawAttachments is List
        ? rawAttachments
            .where((e) => e != null && e.toString().isNotEmpty)
            .map((e) => e.toString())
            .toList()
        : const <String>[];

    return SupportMessageModel(
      id: json['id'] != null ? SupportTicketModel._toInt(json['id']) : null,
      tempId: json['tempId']?.toString(),
      userId: json['user_id'] != null
          ? SupportTicketModel._toInt(json['user_id'])
          : (json['userId'] != null
              ? SupportTicketModel._toInt(json['userId'])
              : null),
      senderName: userObj?['name']?.toString() ??
          json['userName']?.toString() ??
          (isAdmin ? 'CSKH Khodat.com' : 'Bạn'),
      message: json['message']?.toString() ?? '',
      isAdmin: isAdmin,
      attachments: attachments,
      createdAt: (json['created_at'] ?? json['timestamp'])?.toString() ??
          DateTime.now().toIso8601String(),
    );
  }
}
