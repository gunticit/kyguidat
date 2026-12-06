import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../data/payment_repository.dart';
import '../domain/payment_models.dart';

class WalletLedgerScreen extends ConsumerStatefulWidget {
  const WalletLedgerScreen({super.key});

  @override
  ConsumerState<WalletLedgerScreen> createState() => _WalletLedgerScreenState();
}

class _WalletLedgerScreenState extends ConsumerState<WalletLedgerScreen> {
  static const _filters = <(String, String)>[
    ('', 'Tất cả'),
    ('deposit', 'Nạp tiền'),
    ('admin_topup', 'Admin cộng'),
    ('purchase', 'Mua gói'),
    ('refund', 'Hoàn tiền'),
  ];

  final _scrollCtl = ScrollController();
  CancelToken? _cancel;
  List<WalletTransactionRecord> _items = const [];
  String _typeFilter = '';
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
    _cancel?.cancel();
    _scrollCtl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore || _loading) return;
    if (_scrollCtl.position.pixels >= _scrollCtl.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _load() async {
    _cancel?.cancel();
    final token = CancelToken();
    _cancel = token;
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
    });
    try {
      final res = await ref.read(paymentRepositoryProvider).getWalletTransactions(
            type: _typeFilter.isEmpty ? null : _typeFilter,
            page: 1,
            cancelToken: token,
          );
      if (!mounted) return;
      setState(() {
        _items = res.items.map(WalletTransactionRecord.fromJson).toList();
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
      final res = await ref.read(paymentRepositoryProvider).getWalletTransactions(
            type: _typeFilter.isEmpty ? null : _typeFilter,
            page: next,
          );
      if (!mounted) return;
      setState(() {
        _page = next;
        _items = [..._items, ...res.items.map(WalletTransactionRecord.fromJson)];
        _hasMore = res.hasMore;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Biến động số dư ví')),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemBuilder: (_, i) {
                final (val, label) = _filters[i];
                final active = _typeFilter == val;
                return ChoiceChip(
                  label: Text(label),
                  selected: active,
                  showCheckmark: false,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : AppColors.textPrimary,
                  ),
                  onSelected: (_) {
                    setState(() => _typeFilter = val);
                    _load();
                  },
                );
              },
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemCount: _filters.length,
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? StatePlaceholderView(
                        icon: Icons.error_outline,
                        title: 'Không thể tải lịch sử ví',
                        subtitle: _error!,
                        buttonLabel: 'Thử lại',
                        onButtonPressed: _load,
                      )
                    : _items.isEmpty
                        ? const StatePlaceholderView(
                            icon: Icons.receipt_long_outlined,
                            title: 'Chưa có biến động số dư',
                            subtitle: 'Mọi khoản nạp, mua gói và hoàn tiền sẽ hiển thị minh bạch tại đây.',
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              controller: _scrollCtl,
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: _items.length + (_loadingMore ? 1 : 0),
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (_, i) {
                                if (i >= _items.length) {
                                  return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()));
                                }
                                final tx = _items[i];
                                final positive = tx.amount >= 0;
                                return KhodatCard(
                                  padding: const EdgeInsets.all(14),
                                  elevated: false,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(tx.typeLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                          Text(
                                            '${positive ? '+' : ''}${formatCurrency(tx.amount)}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 14,
                                              color: positive ? AppColors.primary : AppColors.error,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (tx.description != null && tx.description!.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(tx.description!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                      ],
                                      if (tx.note != null && tx.note!.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text('Ghi chú: ${tx.note}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                      ],
                                      const SizedBox(height: 6),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Số dư: ${formatCurrency(tx.balanceBefore)} → ${formatCurrency(tx.balanceAfter)}',
                                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                          ),
                                          Text(
                                            formatDateTime(tx.createdAt),
                                            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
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
