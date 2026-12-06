import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/khodat_cached_image.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/chatbot_repository.dart';

/// AI Property Assistant screen (`POST /api/public/chatbot`) with native in-app property cards.
class AiChatbotScreen extends ConsumerStatefulWidget {
  const AiChatbotScreen({super.key});

  @override
  ConsumerState<AiChatbotScreen> createState() => _AiChatbotScreenState();
}

class _AiChatbotScreenState extends ConsumerState<AiChatbotScreen> {
  static const _suggestions = <String>[
    'Đất nền Đồng Nai dưới 2 tỷ',
    'Đất sào nghỉ dưỡng Lâm Đồng',
    'Cách ký gửi đất trên Kho Đất?',
    'Đất mặt tiền kinh doanh dưới 5 tỷ',
  ];

  final _inputCtl = TextEditingController();
  final _scrollCtl = ScrollController();
  late final String _guestId;
  CancelToken? _cancelToken;

  final List<_BotChatEntry> _entries = [
    const _BotChatEntry(
      isUser: false,
      text:
          'Xin chào anh/chị! Em là trợ lý AI của Kho Đất. Anh/chị đang tìm đất khu vực nào, tầm giá bao nhiêu hoặc cần tư vấn ký gửi cứ nhắn em nhé!',
    ),
  ];
  bool _thinking = false;

  @override
  void initState() {
    super.initState();
    final userId = ref.read(authProvider).user?.id;
    _guestId = userId != null
        ? 'app_user_$userId'
        : 'app_guest_${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _inputCtl.dispose();
    _scrollCtl.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _inputCtl.text).trim();
    if (text.isEmpty || _thinking) return;

    _inputCtl.clear();
    _cancelToken?.cancel();
    final token = CancelToken();
    _cancelToken = token;

    setState(() {
      _entries.add(_BotChatEntry(isUser: true, text: text));
      _thinking = true;
    });
    _scrollToBottom();

    try {
      final reply = await ref.read(chatbotRepositoryProvider).ask(
            text: text,
            guestId: _guestId,
            cancelToken: token,
          );
      if (!mounted) return;
      setState(() {
        _entries.add(
          _BotChatEntry(
            isUser: false,
            text: reply.reply,
            properties: reply.consignments,
          ),
        );
        _thinking = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) return;
      if (!mounted) return;
      setState(() {
        _entries.add(
          _BotChatEntry(
            isUser: false,
            text:
                'Xin lỗi anh/chị, hệ thống AI đang tạm bận (${parseApiError(e)}). Anh/chị thử hỏi lại sau giây lát nhé!',
          ),
        );
        _thinking = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtl.hasClients) {
        _scrollCtl.animateTo(
          _scrollCtl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 20),
            SizedBox(width: 8),
            Text('Trợ lý AI Tìm Đất'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtl,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              itemCount: _entries.length + (_thinking ? 1 : 0),
              itemBuilder: (_, i) {
                if (i >= _entries.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'AI đang tìm bất động sản phù hợp...',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final entry = _entries[i];
                return Column(
                  crossAxisAlignment: entry.isUser
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.84,
                      ),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: entry.isUser
                            ? AppColors.primary
                            : AppColors.surface,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(AppRadius.md),
                          topRight: const Radius.circular(AppRadius.md),
                          bottomLeft: Radius.circular(
                            entry.isUser ? AppRadius.md : 4,
                          ),
                          bottomRight: Radius.circular(
                            entry.isUser ? 4 : AppRadius.md,
                          ),
                        ),
                        border: entry.isUser
                            ? null
                            : Border.all(color: AppColors.border),
                      ),
                      child: SelectableText(
                        entry.text,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: entry.isUser
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (entry.properties.isNotEmpty) ...[
                      ...entry.properties.map(
                        (prop) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _RecommendedPropertyCard(
                            property: prop,
                            onTap: () {
                              final slug = prop.detailSlugOrId;
                              if (slug != null && slug.isNotEmpty) {
                                context.push(
                                  '/property/${Uri.encodeComponent(slug)}',
                                );
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          if (_entries.length <= 2)
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _suggestions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ActionChip(
                  label: Text(
                    _suggestions[i],
                    style: const TextStyle(fontSize: 12),
                  ),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  onPressed: _thinking ? null : () => _send(_suggestions[i]),
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtl,
                      minLines: 1,
                      maxLines: 3,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Hỏi AI: VD "Đất vườn Đồng Nai dưới 2 tỷ"...',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _thinking ? null : () => _send(),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send_rounded, size: 20),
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

class _BotChatEntry {
  final bool isUser;
  final String text;
  final List<ChatbotPropertyCardData> properties;

  const _BotChatEntry({
    required this.isUser,
    required this.text,
    this.properties = const [],
  });
}

class _RecommendedPropertyCard extends StatelessWidget {
  final ChatbotPropertyCardData property;
  final VoidCallback onTap;

  const _RecommendedPropertyCard({
    required this.property,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return KhodatCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      elevated: false,
      borderColor: AppColors.primary.withValues(alpha: 0.3),
      child: Row(
        children: [
          KhodatCachedImage(
            imageUrl: property.featuredImage,
            width: 76,
            height: 76,
            borderRadius: AppRadius.smAll,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  property.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${property.priceDisplay}${property.area.isNotEmpty ? ' • ${property.area}' : ''}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppColors.primary,
                  ),
                ),
                if (property.address.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    property.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
