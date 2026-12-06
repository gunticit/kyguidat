import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../data/admin_finance_repository.dart';
import '../domain/admin_finance_models.dart';
import 'admin_customer_detail_screen.dart';
import 'widgets/admin_action_dialogs.dart';

class AdminCustomersTab extends ConsumerStatefulWidget {
  const AdminCustomersTab({super.key});

  @override
  ConsumerState<AdminCustomersTab> createState() => _AdminCustomersTabState();
}

class _AdminCustomersTabState extends ConsumerState<AdminCustomersTab> {
  final _searchCtl = TextEditingController();
  List<AdminCustomerSummary> _items = const [];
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
      final res = await ref.read(adminFinanceRepositoryProvider).getCustomers(
            search: _searchCtl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _items = res.items.map(AdminCustomerSummary.fromJson).toList();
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

  Future<void> _handleTopup(AdminCustomerSummary c) async {
    final res = await showAdminTopupDialog(
      context,
      customerName: c.name,
      currentBalance: c.walletBalance,
    );
    if (res == null || !mounted) return;
    try {
      await ref.read(adminFinanceRepositoryProvider).topupCustomer(
            c.id,
            amount: res.amount,
            note: res.note,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã cộng ${formatCurrency(res.amount)} cho ${c.name}.')),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(parseApiError(e)), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _openDetail(AdminCustomerSummary c) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminCustomerDetailScreen(customerId: c.id),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: TextField(
            controller: _searchCtl,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _load(),
            decoration: InputDecoration(
              hintText: 'Tìm tên, email, SĐT khách hàng...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? StatePlaceholderView(
                      icon: Icons.error_outline,
                      title: 'Lỗi tải khách hàng',
                      subtitle: _error!,
                      buttonLabel: 'Thử lại',
                      onButtonPressed: _load,
                    )
                  : _items.isEmpty
                      ? const StatePlaceholderView(
                          icon: Icons.people_outline,
                          title: 'Không tìm thấy khách hàng',
                          subtitle: 'Thử tìm với từ khóa khác.',
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final c = _items[i];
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
                                            c.name,
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                                          ),
                                        ),
                                        Text(
                                          formatCurrency(c.walletBalance),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${c.phone ?? '-'} • ${c.email}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Gói: ${c.activePackageName ?? 'Chưa có'} • Ký gửi: ${c.consignmentsCount}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () => _openDetail(c),
                                            child: const Text('Chi tiết & Gói'),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: FilledButton.icon(
                                            onPressed: () => _handleTopup(c),
                                            icon: const Icon(Icons.add, size: 18),
                                            label: const Text('Cộng tiền'),
                                          ),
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
    );
  }
}
