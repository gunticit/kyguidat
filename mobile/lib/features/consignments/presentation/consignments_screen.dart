import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/consignment_repository.dart';
import '../domain/consignment.dart';
import 'widgets/my_consignment_card.dart';

/// Authenticated user's consignments tab with debounce search, status filters, and infinite scroll.
class ConsignmentsScreen extends ConsumerStatefulWidget {
  const ConsignmentsScreen({super.key});

  @override
  ConsumerState<ConsignmentsScreen> createState() => _ConsignmentsScreenState();
}

class _ConsignmentsScreenState extends ConsumerState<ConsignmentsScreen> {
  static const _statusOptions = <(String, String)>[
    ('', 'Tất cả'),
    ('pending', 'Chờ duyệt'),
    ('approved', 'Đã duyệt'),
    ('deactivated', 'Đã tắt'),
    ('rejected', 'Từ chối'),
    ('cancelled', 'Đã hủy'),
  ];

  final _searchCtl = TextEditingController();
  final _scrollCtl = ScrollController();
  Timer? _debounce;
  CancelToken? _cancelToken;
  int _requestVersion = 0;

  List<Consignment> _consignments = const [];
  int _page = 1;
  bool _hasMore = false;
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  String _statusFilter = '';

  @override
  void initState() {
    super.initState();
    _scrollCtl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authProvider).isAuthenticated) {
        _loadData();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _cancelToken?.cancel();
    _searchCtl.dispose();
    _scrollCtl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore || _loading) return;
    if (_scrollCtl.position.pixels >=
        _scrollCtl.position.maxScrollExtent - 280) {
      _loadMore();
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _loadData);
  }

  Future<void> _loadData() async {
    if (!ref.read(authProvider).isAuthenticated) return;
    _cancelToken?.cancel('Superseded');
    final token = CancelToken();
    _cancelToken = token;
    final version = ++_requestVersion;

    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });
    try {
      final repo = ref.read(consignmentRepositoryProvider);
      final result = await repo.getMyList(
        status: _statusFilter.isEmpty ? null : _statusFilter,
        search: _searchCtl.text,
        page: 1,
        cancelToken: token,
      );
      if (!mounted || version != _requestVersion) return;
      setState(() {
        _consignments = result.items;
        _hasMore = result.hasMore;
        _loading = false;
      });
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) return;
      if (!mounted || version != _requestVersion) return;
      setState(() {
        _error = parseApiError(e);
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    final nextPage = _page + 1;
    try {
      final result = await ref.read(consignmentRepositoryProvider).getMyList(
            status: _statusFilter.isEmpty ? null : _statusFilter,
            search: _searchCtl.text,
            page: nextPage,
          );
      if (!mounted) return;
      setState(() {
        _page = nextPage;
        _consignments = [..._consignments, ...result.items];
        _hasMore = result.hasMore;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _openCreate() async {
    final created = await context.push<Consignment>('/consignments/new');
    if (created != null && mounted) _loadData();
  }

  Future<void> _openDetail(Consignment item) async {
    final changed = await context.push<bool>(
      '/my-consignments/${item.id}',
      extra: item,
    );
    if (changed == true && mounted) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.isAuthenticated != true && next.isAuthenticated) {
        _loadData();
      }
    });

    if (!authState.isAuthenticated) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Tin của tôi')),
        body: StatePlaceholderView(
          icon: Icons.real_estate_agent_outlined,
          title: 'Quản lý tin ký gửi của bạn',
          subtitle:
              'Đăng nhập để tạo bài ký gửi, theo dõi kiểm duyệt và cập nhật giá bán bất cứ lúc nào.',
          buttonLabel: 'Đăng nhập ngay',
          onButtonPressed: () => context.push('/login?from=/consignments'),
          secondaryLabel: 'Tạo tài khoản mới',
          onSecondaryPressed: () => context.push('/register?from=/consignments'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Tin của tôi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: _openCreate,
            tooltip: 'Đăng tin mới',
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
            tooltip: 'Làm mới',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchCtl,
              builder: (_, value, __) => TextField(
                controller: _searchCtl,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _loadData(),
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Tìm theo tiêu đề hoặc mã tin...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: value.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtl.clear();
                            _loadData();
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _statusOptions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final (value, label) = _statusOptions[index];
                final selected = _statusFilter == value;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: selected ? AppColors.primary : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
                  onSelected: (_) {
                    setState(() => _statusFilter = value);
                    _loadData();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: 4,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, __) => const ShimmerBox(
                      width: double.infinity,
                      height: 112,
                      radius: AppRadius.lg,
                    ),
                  )
                : _error != null
                    ? StatePlaceholderView(
                        icon: Icons.error_outline_rounded,
                        title: 'Không thể tải danh sách tin',
                        subtitle: _error!,
                        buttonLabel: 'Thử lại',
                        onButtonPressed: _loadData,
                      )
                    : _consignments.isEmpty
                        ? StatePlaceholderView(
                            icon: Icons.inbox_outlined,
                            title: 'Chưa có tin ký gửi nào',
                            subtitle:
                                'Bắt đầu đăng tin ký gửi đầu tiên của bạn ngay hôm nay.',
                            buttonLabel: 'Đăng tin ngay',
                            onButtonPressed: _openCreate,
                          )
                        : RefreshIndicator(
                            onRefresh: _loadData,
                            color: AppColors.primary,
                            child: ListView.separated(
                              controller: _scrollCtl,
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                              itemCount:
                                  _consignments.length + (_loadingMore ? 1 : 0),
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, i) {
                                if (i >= _consignments.length) {
                                  return const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }
                                final item = _consignments[i];
                                return MyConsignmentCard(
                                  consignment: item,
                                  onTap: () => _openDetail(item),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
