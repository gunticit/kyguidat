import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/api_config.dart';
import '../../../core/network/api_error.dart';
import '../../../core/security/safe_url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/support_repository.dart';
import '../domain/support_models.dart';

/// Authenticated Support Center listing tickets with infinite scroll and quick hotline/AI shortcuts.
class SupportTicketsScreen extends ConsumerStatefulWidget {
  const SupportTicketsScreen({super.key});

  @override
  ConsumerState<SupportTicketsScreen> createState() =>
      _SupportTicketsScreenState();
}

class _SupportTicketsScreenState extends ConsumerState<SupportTicketsScreen> {
  static const _statusFilters = <(String, String)>[
    ('', 'Tất cả'),
    ('open', 'Đang mở'),
    ('in_progress', 'Đang xử lý'),
    ('waiting_reply', 'Chờ phản hồi'),
    ('closed', 'Đã đóng'),
  ];

  final _scrollCtl = ScrollController();
  CancelToken? _cancelToken;
  List<SupportTicketModel> _tickets = const [];
  String _statusFilter = '';
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollCtl.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _scrollCtl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore || _loading) return;
    if (_scrollCtl.position.pixels >=
        _scrollCtl.position.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  Future<void> _load() async {
    if (!ref.read(authProvider).isAuthenticated) {
      setState(() => _loading = false);
      return;
    }
    _cancelToken?.cancel();
    final token = CancelToken();
    _cancelToken = token;

    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });
    try {
      final res = await ref.read(supportRepositoryProvider).getList(
            status: _statusFilter.isEmpty ? null : _statusFilter,
            page: 1,
            cancelToken: token,
          );
      if (!mounted) return;
      setState(() {
        _tickets = res.items.map(SupportTicketModel.fromJson).toList();
        _hasMore = res.hasMore;
        _loading = false;
      });
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) return;
      if (!mounted) return;
      setState(() {
        _error = parseApiError(e);
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    final next = _page + 1;
    try {
      final res = await ref.read(supportRepositoryProvider).getList(
            status: _statusFilter.isEmpty ? null : _statusFilter,
            page: next,
          );
      if (!mounted) return;
      setState(() {
        _page = next;
        _tickets = [..._tickets, ...res.items.map(SupportTicketModel.fromJson)];
        _hasMore = res.hasMore;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _openCreate() async {
    final createdId = await context.push<int>('/support/new');
    if (createdId != null && mounted) {
      await _load();
      if (mounted) context.push('/support/$createdId');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAuth = ref.watch(authProvider).isAuthenticated;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Trung tâm hỗ trợ'),
        actions: [
          if (isAuth)
            IconButton(
              icon: const Icon(Icons.add_comment_outlined),
              tooltip: 'Tạo yêu cầu hỗ trợ',
              onPressed: _openCreate,
            ),
        ],
      ),
      floatingActionButton: isAuth
          ? FloatingActionButton.extended(
              onPressed: _openCreate,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Gửi yêu cầu'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: _QuickSupportAction(
                    icon: Icons.home_outlined,
                    color: AppColors.primary,
                    label: 'Trang chủ',
                    subtitle: 'Quay về trang chính',
                    onTap: () => context.go('/explore'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickSupportAction(
                    icon: Icons.phone_in_talk_outlined,
                    color: AppColors.info,
                    label: 'Hotline ${ApiConfig.supportHotline}',
                    subtitle: 'Gọi trực tiếp CSKH',
                    onTap: () => safeLaunchPhone(ApiConfig.supportHotline),
                  ),
                ),
              ],
            ),
          ),
          if (!isAuth)
            Expanded(
              child: StatePlaceholderView(
                icon: Icons.support_agent_outlined,
                title: 'Đăng nhập để gửi phiếu hỗ trợ',
                subtitle:
                    'Nhắn tin trực tiếp với đội ngũ quản trị ${ApiConfig.appName} theo thời gian thực.',
                buttonLabel: 'Đăng nhập ngay',
                onButtonPressed: () => context.push('/login?from=/support'),
              ),
            )
          else ...[
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _statusFilters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final (value, label) = _statusFilters[i];
                  final selected = _statusFilter == value;
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.textSecondary,
                    ),
                    onSelected: (_) {
                      setState(() => _statusFilter = value);
                      _load();
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _loading
                  ? ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: 4,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, __) => const ShimmerBox(
                        width: double.infinity,
                        height: 92,
                        radius: AppRadius.md,
                      ),
                    )
                  : _error != null
                      ? StatePlaceholderView(
                          icon: Icons.error_outline_rounded,
                          title: 'Không tải được yêu cầu hỗ trợ',
                          subtitle: _error!,
                          buttonLabel: 'Thử lại',
                          onButtonPressed: _load,
                        )
                      : _tickets.isEmpty
                          ? StatePlaceholderView(
                              icon: Icons.forum_outlined,
                              title: 'Chưa có yêu cầu hỗ trợ nào',
                              subtitle:
                                  'Cần hỗ trợ nạp ví, duyệt tin hay tài khoản? Tạo yêu cầu để chat trực tiếp với admin.',
                              buttonLabel: 'Tạo yêu cầu mới',
                              onButtonPressed: _openCreate,
                            )
                          : RefreshIndicator(
                              onRefresh: _load,
                              color: AppColors.primary,
                              child: ListView.separated(
                                controller: _scrollCtl,
                                padding:
                                    const EdgeInsets.fromLTRB(16, 4, 16, 84),
                                itemCount:
                                    _tickets.length + (_loadingMore ? 1 : 0),
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) {
                                  if (i >= _tickets.length) {
                                    return const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }
                                  final t = _tickets[i];
                                  return KhodatCard(
                                    onTap: () async {
                                      await context.push('/support/${t.id}');
                                      if (mounted) _load();
                                    },
                                    padding: const EdgeInsets.all(14),
                                    elevated: false,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              t.ticketNumber,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primaryDark,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '• ${t.categoryLabel}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                            const Spacer(),
                                            StatusBadge(
                                              status: t.status,
                                              compact: true,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          t.subject,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          '${formatDateTime(t.createdAt)} • Ưu tiên: ${t.priorityLabel}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickSupportAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickSupportAction({
    required this.icon,
    required this.color,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return KhodatCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      elevated: false,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: AppRadius.smAll,
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
