import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../data/admin_finance_repository.dart';
import '../domain/admin_finance_models.dart';

class AdminLedgerTab extends ConsumerStatefulWidget {
  const AdminLedgerTab({super.key});

  @override
  ConsumerState<AdminLedgerTab> createState() => _AdminLedgerTabState();
}

class _AdminLedgerTabState extends ConsumerState<AdminLedgerTab> {
  static const _filters = <(String, String)>[
    ('', 'Tất cả'),
    ('deposit', 'Nạp tiền'),
    ('admin_topup', 'Admin cộng'),
    ('purchase', 'Mua gói'),
    ('refund', 'Hoàn tiền'),
  ];

  final _searchCtl = TextEditingController();
  List<AdminWalletTxItem> _items = const [];
  String _type = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref.read(adminFinanceRepositoryProvider).getTransactions(
            type: _type.isEmpty ? null : _type,
            search: _searchCtl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _items = res.items.map(AdminWalletTxItem.fromJson).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = parseApiError(e);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: TextField(
            controller: _searchCtl,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Tìm khách hàng, mô tả, ghi chú...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
            ),
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            scrollDirection: Axis.horizontal,
            itemBuilder: (_, i) {
              final (val, label) = _filters[i];
              final active = _type == val;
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
                  setState(() => _type = val);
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
                      title: 'Lỗi tải lịch sử ví',
                      subtitle: _error!,
                      buttonLabel: 'Thử lại',
                      onButtonPressed: _load,
                    )
                  : _items.isEmpty
                      ? const StatePlaceholderView(
                          icon: Icons.receipt_long_outlined,
                          title: 'Chưa có biến động ví',
                          subtitle: 'Các giao dịch ví toàn hệ thống sẽ xuất hiện tại đây.',
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final tx = _items[i];
                              final pos = tx.amount >= 0;
                              return KhodatCard(
                                padding: const EdgeInsets.all(14),
                                elevated: false,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${tx.userName} • ${tx.typeLabel}',
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                          ),
                                        ),
                                        Text(
                                          '${pos ? '+' : ''}${formatCurrency(tx.amount)}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                            color: pos ? AppColors.primary : AppColors.error,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (tx.description != null) ...[
                                      const SizedBox(height: 4),
                                      Text(tx.description!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    ],
                                    if (tx.note != null && tx.note!.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text('Ghi chú: ${tx.note}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                    ],
                                    const SizedBox(height: 6),
                                    Text(
                                      'Số dư: ${formatCurrency(tx.balanceBefore)} → ${formatCurrency(tx.balanceAfter)} • ${tx.adminName}',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                    ),
                                    Text(formatDateTime(tx.createdAt),
                                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}
