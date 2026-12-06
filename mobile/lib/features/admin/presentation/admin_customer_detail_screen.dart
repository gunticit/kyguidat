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

class AdminCustomerDetailScreen extends ConsumerStatefulWidget {
  final int customerId;
  const AdminCustomerDetailScreen({super.key, required this.customerId});

  @override
  ConsumerState<AdminCustomerDetailScreen> createState() =>
      _AdminCustomerDetailScreenState();
}

class _AdminCustomerDetailScreenState
    extends ConsumerState<AdminCustomerDetailScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await ref
          .read(adminFinanceRepositoryProvider)
          .getCustomerDetail(widget.customerId);
      if (!mounted) return;
      setState(() {
        _data = d;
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

  Future<void> _topup() async {
    final customer = _data?['customer'] as Map<String, dynamic>? ?? {};
    final wallet = _data?['wallet'] as Map<String, dynamic>? ?? {};
    final balance = double.tryParse(wallet['balance']?.toString() ?? '0') ?? 0;
    final res = await showAdminTopupDialog(
      context,
      customerName: customer['name']?.toString() ?? 'Khách hàng',
      currentBalance: balance,
    );
    if (res == null || !mounted) return;
    try {
      await ref.read(adminFinanceRepositoryProvider).topupCustomer(
            widget.customerId,
            amount: res.amount,
            note: res.note,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã cộng tiền vào ví khách hàng.')),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(parseApiError(e)), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _cancelPackage(AdminUserPackageItem pkg) async {
    final res = await showCancelPackageDialog(context, pkg);
    if (res == null || !mounted) return;
    try {
      await ref.read(adminFinanceRepositoryProvider).cancelUserPackage(
            pkg.id,
            refundMode: res.refundMode,
            reason: res.reason,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã hủy gói đăng bài của khách.')),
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
    final customer = _data?['customer'] as Map<String, dynamic>? ?? {};
    final wallet = _data?['wallet'] as Map<String, dynamic>? ?? {};
    final balance = double.tryParse(wallet['balance']?.toString() ?? '0') ?? 0;
    final packages = (_data?['user_packages'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AdminUserPackageItem.fromJson)
        .toList();
    final txs = (_data?['wallet_transactions'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AdminWalletTxItem.fromJson)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Chi tiết khách hàng')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? StatePlaceholderView(
                  icon: Icons.error_outline,
                  title: 'Không thể tải chi tiết',
                  subtitle: _error!,
                  buttonLabel: 'Thử lại',
                  onButtonPressed: _load,
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      KhodatCard(
                        padding: const EdgeInsets.all(16),
                        color: AppColors.primaryDark,
                        elevated: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer['name']?.toString() ?? '',
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${customer['phone'] ?? '-'} • ${customer['email'] ?? ''}',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Số dư ví', style: TextStyle(color: Colors.white70, fontSize: 12)),
                                    Text(formatCurrency(balance),
                                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                                  ],
                                ),
                                FilledButton.icon(
                                  onPressed: _topup,
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Cộng tiền'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text('Gói đăng bài (${packages.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 8),
                      if (packages.isEmpty)
                        const Text('Chưa đăng ký gói nào', style: TextStyle(color: AppColors.textMuted))
                      else
                        ...packages.map((up) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: KhodatCard(
                                padding: const EdgeInsets.all(12),
                                elevated: false,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(up.packageName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                        StatusBadge(status: up.status, compact: true),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Đã trả: ${formatCurrency(up.amountPaid)} • Còn ${up.remainingDays}/${up.totalDays} ngày',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                    if (up.status == 'active') ...[
                                      const SizedBox(height: 8),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: OutlinedButton(
                                          onPressed: () => _cancelPackage(up),
                                          style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                                          child: const Text('Hủy gói & hoàn tiền'),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            )),
                      const SizedBox(height: 16),
                      Text('Biến động ví (${txs.length})',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 8),
                      if (txs.isEmpty)
                        const Text('Chưa có biến động ví', style: TextStyle(color: AppColors.textMuted))
                      else
                        ...txs.map((tx) {
                          final pos = tx.amount >= 0;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: KhodatCard(
                              padding: const EdgeInsets.all(12),
                              elevated: false,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(tx.typeLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                      Text(
                                        '${pos ? '+' : ''}${formatCurrency(tx.amount)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: pos ? AppColors.primary : AppColors.error,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (tx.description != null)
                                    Text(tx.description!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  if (tx.note != null && tx.note!.isNotEmpty)
                                    Text('Ghi chú: ${tx.note}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Số dư: ${formatCurrency(tx.balanceBefore)} → ${formatCurrency(tx.balanceAfter)} • ${tx.adminName}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}
