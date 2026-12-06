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

class AdminUserPackagesTab extends ConsumerStatefulWidget {
  const AdminUserPackagesTab({super.key});

  @override
  ConsumerState<AdminUserPackagesTab> createState() => _AdminUserPackagesTabState();
}

class _AdminUserPackagesTabState extends ConsumerState<AdminUserPackagesTab> {
  static const _filters = <(String, String)>[
    ('', 'Tất cả'),
    ('active', 'Hoạt động'),
    ('cancelled', 'Đã hủy'),
    ('expired', 'Hết hạn'),
  ];

  final _searchCtl = TextEditingController();
  List<AdminUserPackageItem> _items = const [];
  String _status = 'active';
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
      final res = await ref.read(adminFinanceRepositoryProvider).getUserPackages(
            status: _status.isEmpty ? null : _status,
            search: _searchCtl.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _items = res.items.map(AdminUserPackageItem.fromJson).toList();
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

  Future<void> _handleCancel(AdminUserPackageItem item) async {
    final res = await showCancelPackageDialog(context, item);
    if (res == null || !mounted) return;
    try {
      await ref.read(adminFinanceRepositoryProvider).cancelUserPackage(
            item.id,
            refundMode: res.refundMode,
            reason: res.reason,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã hủy gói đăng bài của khách hàng.')),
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
              hintText: 'Tìm tên khách, SĐT, gói đăng bài...',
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
                      title: 'Lỗi tải gói khách hàng',
                      subtitle: _error!,
                      buttonLabel: 'Thử lại',
                      onButtonPressed: _load,
                    )
                  : _items.isEmpty
                      ? const StatePlaceholderView(
                          icon: Icons.inventory_2_outlined,
                          title: 'Không có gói đăng bài nào',
                          subtitle: 'Thử thay đổi bộ lọc trạng thái.',
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: _items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final up = _items[i];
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
                                            '${up.userName} • ${up.packageName}',
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                          ),
                                        ),
                                        StatusBadge(status: up.status, compact: true),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${up.userContact} • Đã trả: ${formatCurrency(up.amountPaid)}',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Còn ${up.remainingDays}/${up.totalDays} ngày • Đã đăng ${up.postsUsed} tin (còn: ${up.remainingPostsLabel})',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                    ),
                                    if (up.status == 'cancelled') ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Hoàn ${formatCurrency(up.refundAmount ?? 0)} • ${up.cancelReason ?? ''}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.error),
                                      ),
                                    ],
                                    if (up.status == 'active') ...[
                                      const SizedBox(height: 10),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: OutlinedButton(
                                          onPressed: () => _handleCancel(up),
                                          style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                                          child: const Text('Hủy gói & hoàn tiền'),
                                        ),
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
