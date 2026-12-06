import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/support_repository.dart';
import '../data/support_socket_service.dart';
import '../domain/support_models.dart';

/// Realtime Support Ticket Chat combining Laravel REST persistence + Socket.IO live updates.
class SupportChatScreen extends ConsumerStatefulWidget {
  final int ticketId;

  const SupportChatScreen({super.key, required this.ticketId});

  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends ConsumerState<SupportChatScreen> {
  final _msgCtl = TextEditingController();
  final _scrollCtl = ScrollController();
  final _socket = SupportSocketService();

  Timer? _typingSendTimer;
  Timer? _typingClearTimer;

  SupportTicketModel? _ticket;
  List<SupportMessageModel> _messages = const [];
  bool _loading = true;
  bool _sending = false;
  bool _socketConnected = false;
  String? _typingName;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAndConnect();
  }

  @override
  void dispose() {
    _typingSendTimer?.cancel();
    _typingClearTimer?.cancel();
    _socket.dispose();
    _msgCtl.dispose();
    _scrollCtl.dispose();
    super.dispose();
  }

  Future<void> _loadAndConnect() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw =
          await ref.read(supportRepositoryProvider).getById(widget.ticketId);
      if (!mounted) return;
      final ticket = SupportTicketModel.fromJson(raw);
      setState(() {
        _ticket = ticket;
        _messages = ticket.messages;
        _loading = false;
      });
      _scrollToBottom();
      await _initSocket();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = parseApiError(e);
        _loading = false;
      });
    }
  }

  Future<void> _initSocket() async {
    final user = ref.read(authProvider).user;
    if (user == null) return;
    final token = await AuthInterceptor.getToken();
    if (!mounted) return;

    _socket.onConnectionChanged = (connected) {
      if (mounted) setState(() => _socketConnected = connected);
    };
    _socket.onNewMessage = (incoming) {
      if (!mounted) return;
      final exists = _messages.any(
        (m) =>
            (incoming.id != null && m.id == incoming.id) ||
            (incoming.tempId != null && m.tempId == incoming.tempId),
      );
      if (exists) return;
      setState(() {
        _messages = [..._messages, incoming];
        _typingName = null;
      });
      _scrollToBottom();
    };
    _socket.onTypingChanged = (isTyping, name) {
      if (!mounted) return;
      _typingClearTimer?.cancel();
      setState(() => _typingName = isTyping ? name : null);
      if (isTyping) {
        _typingClearTimer = Timer(const Duration(seconds: 4), () {
          if (mounted) setState(() => _typingName = null);
        });
      }
    };
    _socket.onTicketStatusChanged = (newStatus) {
      if (!mounted || _ticket == null) return;
      setState(() {
        _ticket = SupportTicketModel(
          id: _ticket!.id,
          ticketNumber: _ticket!.ticketNumber,
          subject: _ticket!.subject,
          category: _ticket!.category,
          priority: _ticket!.priority,
          status: newStatus,
          createdAt: _ticket!.createdAt,
          closedAt: _ticket!.closedAt,
          messages: _messages,
        );
      });
    };

    _socket.connectAndJoin(
      userId: user.id,
      userName: user.name,
      ticketId: widget.ticketId,
      authToken: token,
    );
  }

  void _onTypingChanged(String text) {
    _typingSendTimer?.cancel();
    if (text.trim().isEmpty) {
      _socket.emitTyping(ticketId: widget.ticketId, isTyping: false);
      return;
    }
    _socket.emitTyping(ticketId: widget.ticketId, isTyping: true);
    _typingSendTimer = Timer(const Duration(seconds: 2), () {
      _socket.emitTyping(ticketId: widget.ticketId, isTyping: false);
    });
  }

  Future<void> _sendMessage() async {
    final text = _msgCtl.text.trim();
    if (text.isEmpty || _sending || _ticket?.isClosed == true) return;

    final tempId = 'tmp_${DateTime.now().microsecondsSinceEpoch}';
    final user = ref.read(authProvider).user;
    final optimistic = SupportMessageModel(
      tempId: tempId,
      userId: user?.id,
      senderName: user?.name ?? 'Bạn',
      message: text,
      isAdmin: false,
      createdAt: DateTime.now().toIso8601String(),
    );

    _msgCtl.clear();
    _socket.emitTyping(ticketId: widget.ticketId, isTyping: false);
    setState(() {
      _sending = true;
      _messages = [..._messages, optimistic];
    });
    _scrollToBottom();

    try {
      final savedRaw = await ref
          .read(supportRepositoryProvider)
          .addMessage(widget.ticketId, {'message': text});
      _socket.emitMessage(
        ticketId: widget.ticketId,
        message: text,
        tempId: tempId,
      );
      if (!mounted) return;
      final saved = SupportMessageModel.fromJson(savedRaw);
      setState(() {
        _messages = _messages
            .map((m) => m.tempId == tempId ? saved : m)
            .toList();
        _sending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages = _messages.where((m) => m.tempId != tempId).toList();
        _sending = false;
      });
      _msgCtl.text = text;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(parseApiError(e)),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _closeTicket() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đóng yêu cầu hỗ trợ?'),
        content: const Text(
          'Sau khi đóng, bạn sẽ không thể gửi thêm tin nhắn trong phiếu hỗ trợ này.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Đóng yêu cầu'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await ref.read(supportRepositoryProvider).close(widget.ticketId);
      final userName = ref.read(authProvider).user?.name ?? 'User';
      _socket.emitTicketClosed(ticketId: widget.ticketId, updatedBy: userName);
      if (!mounted) return;
      _loadAndConnect();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(parseApiError(e)),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtl.hasClients) {
        _scrollCtl.animateTo(
          _scrollCtl.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ticket = _ticket;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ticket?.ticketNumber ?? 'Hỗ trợ #${widget.ticketId}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _socketConnected
                        ? AppColors.primary
                        : AppColors.textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  _socketConnected ? 'Kết nối trực tuyến' : 'Chế độ đồng bộ',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (ticket != null && !ticket.isClosed)
            TextButton(
              onPressed: _closeTicket,
              child: const Text(
                'Đóng phiếu',
                style: TextStyle(color: AppColors.error, fontSize: 13),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || ticket == null
              ? StatePlaceholderView(
                  icon: Icons.error_outline_rounded,
                  title: 'Không tải được cuộc trò chuyện',
                  subtitle: _error ?? 'Không tìm thấy yêu cầu hỗ trợ.',
                  buttonLabel: 'Thử lại',
                  onButtonPressed: _loadAndConnect,
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        border: Border(
                          bottom: BorderSide(color: AppColors.border),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              ticket.subject,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusBadge(status: ticket.status, compact: true),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollCtl,
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        itemCount: _messages.length,
                        itemBuilder: (_, i) =>
                            _ChatBubble(message: _messages[i]),
                      ),
                    ),
                    if (_typingName != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '$_typingName đang nhập...',
                            style: const TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    if (ticket.isClosed)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        color: AppColors.surfaceMuted,
                        child: const Text(
                          'Yêu cầu hỗ trợ này đã được đóng.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      )
                    else
                      SafeArea(
                        top: false,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            border: Border(
                              top: BorderSide(color: AppColors.border),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _msgCtl,
                                  minLines: 1,
                                  maxLines: 4,
                                  onChanged: _onTypingChanged,
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (_) => _sendMessage(),
                                  decoration: const InputDecoration(
                                    hintText: 'Nhập tin nhắn gửi CSKH...',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                onPressed: _sending ? null : _sendMessage,
                                style: IconButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                ),
                                icon: _sending
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.send_rounded, size: 20),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final SupportMessageModel message;
  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isMine = !message.isAdmin;
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMine ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.md),
            topRight: const Radius.circular(AppRadius.md),
            bottomLeft: Radius.circular(isMine ? AppRadius.md : 4),
            bottomRight: Radius.circular(isMine ? 4 : AppRadius.md),
          ),
          border: isMine ? null : Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMine) ...[
              Text(
                message.senderName,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 3),
            ],
            Text(
              message.message,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: isMine ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formatTimeAgo(message.createdAt),
              style: TextStyle(
                fontSize: 10,
                color: isMine ? Colors.white70 : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
