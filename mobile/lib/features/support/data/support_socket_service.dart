import 'package:socket_io_client/socket_io_client.dart' as io;
import '../../../core/config/api_config.dart';
import '../domain/support_models.dart';

/// Lifecycle-safe Socket.IO client for `socket.khodat.com` realtime support rooms.
class SupportSocketService {
  io.Socket? _socket;
  int? _activeTicketId;
  bool _disposed = false;

  void Function(bool connected)? onConnectionChanged;
  void Function(SupportMessageModel message)? onNewMessage;
  void Function(bool isTyping, String senderName)? onTypingChanged;
  void Function(String newStatus)? onTicketStatusChanged;
  void Function(int count)? onOnlineAdminsChanged;

  void connectAndJoin({
    required int userId,
    required String userName,
    required int ticketId,
    String? authToken,
  }) {
    if (_disposed) return;
    _activeTicketId = ticketId;

    final socket = io.io(
      ApiConfig.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(5)
          .setReconnectionDelay(2000)
          .build(),
    );

    socket.onConnect((_) {
      if (_disposed) return;
      onConnectionChanged?.call(true);
      socket.emit('authenticate', {
        'userId': userId,
        'role': 'user',
        'name': userName,
        if (authToken != null && authToken.isNotEmpty) 'token': authToken,
      });
      socket.emit('join_ticket', {'ticketId': ticketId});
      socket.emit('get_online_admins');
    });

    socket.onDisconnect((_) {
      if (!_disposed) onConnectionChanged?.call(false);
    });

    socket.onConnectError((_) {
      if (!_disposed) onConnectionChanged?.call(false);
    });

    socket.on('new_message', (raw) {
      if (_disposed || raw is! Map) return;
      final map = Map<String, dynamic>.from(raw);
      final incomingTicketId = int.tryParse(map['ticketId']?.toString() ?? '');
      if (incomingTicketId != null && incomingTicketId != ticketId) return;
      onNewMessage?.call(SupportMessageModel.fromJson(map));
    });

    socket.on('user_typing', (raw) {
      if (_disposed || raw is! Map) return;
      final map = Map<String, dynamic>.from(raw);
      final isTyping = map['isTyping'] == true;
      final name = map['userName']?.toString() ?? 'CSKH Khodat.com';
      onTypingChanged?.call(isTyping, name);
    });

    socket.on('ticket_status_changed', (raw) {
      if (_disposed || raw is! Map) return;
      final status = raw['status']?.toString();
      if (status != null && status.isNotEmpty) {
        onTicketStatusChanged?.call(status);
      }
    });

    socket.on('online_admins_count', (raw) {
      if (_disposed || raw is! Map) return;
      final count = int.tryParse(raw['count']?.toString() ?? '0') ?? 0;
      onOnlineAdminsChanged?.call(count);
    });

    _socket = socket;
    socket.connect();
  }

  void emitMessage({
    required int ticketId,
    required String message,
    required String tempId,
  }) {
    final socket = _socket;
    if (_disposed || socket == null || !socket.connected) return;
    socket.emit('send_message', {
      'ticketId': ticketId,
      'message': message,
      'attachments': const <String>[],
      'tempId': tempId,
    });
  }

  void emitTyping({required int ticketId, required bool isTyping}) {
    final socket = _socket;
    if (_disposed || socket == null || !socket.connected) return;
    socket.emit('typing', {
      'ticketId': ticketId,
      'isTyping': isTyping,
    });
  }

  void emitTicketClosed({required int ticketId, required String updatedBy}) {
    final socket = _socket;
    if (_disposed || socket == null || !socket.connected) return;
    socket.emit('ticket_updated', {
      'ticketId': ticketId,
      'status': 'closed',
      'updatedBy': updatedBy,
    });
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final socket = _socket;
    if (socket != null) {
      if (_activeTicketId != null && socket.connected) {
        socket.emit('leave_ticket', {'ticketId': _activeTicketId});
      }
      socket.clearListeners();
      socket.disconnect();
      socket.dispose();
    }
    _socket = null;
  }
}
