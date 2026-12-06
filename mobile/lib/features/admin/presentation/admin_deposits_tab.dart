import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../data/admin_finance_repository.dart';
import '../domain/admin_finance_models.dart';
import 'widgets/admin_action_dialogs.dart';

class AdminDepositsTab extends ConsumerStatefulWidget {
  const AdminDepositsTab({super.key});

  @override
  ConsumerState<AdminDepositsTab> createState() => _AdminDepositsTabState();
}

class _AdminDepositsTabState extends ConsumerState<AdminDepositsTab> {
  static const _filters = <(String, String)>[
    ('', 'Tất cả'),
    ('pending', 'Chờ duyệt'),
    ('completed', 'Thành công'),
    ('failed', 'Từ chối'),
  ];

  final _searchCtl = TextEditingController();
  List<AdminPaymentItem> _items = const [];
  String _status = 'pending';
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
      final res = await ref.read(adminFinanceRepositoryProvider).getPayments(
            status: _status.isEmpty ? null : _status,
            search: _searchCtl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _items = res.items.map(AdminPaymentItem.fromJson).toList();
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

  Future<void> _handleApprove(AdminPaymentItem item) async {
    final note = await showAdminNoteDialog(
      context,
      title: 'Duyệt nạp tiền',
      subtitle: '${item.userName} • ${formatCurrency(item.amount)} (${item.transactionId})',
      confirmLabel: 'Xác nhận duyệt',
      requiredNote: false,
    );
    if (note == null || !mounted) return;
    try {
      await ref.read(adminFinanceRepositoryProvider).approvePayment(item.id, note: note);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã duyệt và cộng tiền vào ví khách.')),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(parseApiError(e)), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _handleReject(AdminPaymentItem item) async {
    final note = await showAdminNoteDialog(
      context,
      title: 'Từ chối yêu cầu nạp tiền',
      subtitle: '${item.userName} • ${formatCurrency(item.amount)}',
      confirmLabel: 'Từ chối',
      requiredNote: true,
      confirmColor: AppColors.error,
    );
    if (note == null || !mounted) return;
    try {
      await ref.read(adminFinanceRepositoryProvider).rejectPayment(item.id, note: note);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã từ chối yêu cầu nạp tiền.')),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(parseApiError(e)), backgroundColor: AppColors.error),
      );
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
              hintText: 'Tìm mã GD, tên, SĐT khách hàng...',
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
              final active = _status == val;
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
                  setState(() => _status = val);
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
                      title: 'Lỗi tải danh sách nạp tiền',
                      subtitle: _error!,
                      buttonLabel: 'Thử lại',
                      onButtonPressed: _load,
                    )
                  : _items.isEmpty
                      ? const StatePlaceholderView(
                          icon: Icons.payments_outlined,
                          title: 'Không có yêu cầu nạp tiền',
                          subtitle: 'Thử đổi bộ lọc trạng thái hoặc từ khóa tìm kiếm.',
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final p = _items[i];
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
                                            p.userName,
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                          ),
                                        ),
                                        StatusBadge(status: p.status, compact: true),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${p.userPhoneOrEmail} • ${p.methodLabel}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '+${formatCurrency(p.amount)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        Text(
                                          p.transactionId,
                                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                        ),
                                      ],
                                    ),
                                    if (p.adminNote != null && p.adminNote!.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text('Ghi chú: ${p.adminNote}',
                                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                    ],
                                    const SizedBox(height: 4),
                                    Text(formatDateTime(p.createdAt),
                                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                    if (p.status == 'pending') ...[
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: () => _handleReject(p),
                                              style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                                              child: const Text('Từ chối'),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: FilledButton(
                                              onPressed: () => _handleApprove(p),
                                              child: const Text('Duyệt nạp'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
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
