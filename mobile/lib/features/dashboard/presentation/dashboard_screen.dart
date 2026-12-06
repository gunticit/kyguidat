import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/store_policy_config.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/dashboard_repository.dart';
import 'widgets/wallet_hero_card.dart';

/// Wallet & Overview tab (Ví & Gói) — displays real wallet balance, KPIs, and activity feed.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  DashboardOverview _overview = const DashboardOverview();
  List<Map<String, dynamic>> _activities = const [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authProvider).isAuthenticated) {
        _loadData();
      }
    });
  }

  Future<void> _loadData() async {
    if (!ref.read(authProvider).isAuthenticated) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(dashboardRepositoryProvider);
      final results = await Future.wait([
        repo.getOverview(),
        repo.getRecentActivities(limit: 8),
      ]);
      if (!mounted) return;
      setState(() {
        _overview = results[0] as DashboardOverview;
        _activities = results[1] as List<Map<String, dynamic>>;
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

  Future<void> _openRouteAndRefresh(String path) async {
    await context.push(path);
    if (mounted) {
      await Future.wait([
        ref.read(authProvider.notifier).refreshUser(),
        _loadData(),
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.isAuthenticated != true && next.isAuthenticated) {
        _loadData();
      }
    });

    final storeSafe = StorePolicyConfig.isStoreSafePaymentsMode;

    if (!authState.isAuthenticated) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Ví & Gói đăng bài')),
        body: StatePlaceholderView(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Quản lý ví & gói đăng tin',
          subtitle: storeSafe
              ? 'Đăng nhập để xem số dư tài khoản, lịch sử giao dịch và hạn mức gói đăng tin của bạn.'
              : 'Đăng nhập để xem số dư ví, nạp tiền VietQR tự động (Sepay) và quản lý gói đăng bài.',
          buttonLabel: 'Đăng nhập ngay',
          onButtonPressed: () => context.push('/login?from=/wallet'),
          secondaryLabel: 'Tạo tài khoản mới',
          onSecondaryPressed: () => context.push('/register?from=/wallet'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Ví & Tổng quan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.primary,
        child: _loading
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: const [
                  ShimmerBox(width: double.infinity, height: 170, radius: 20),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: ShimmerBox(width: double.infinity, height: 112, radius: 16)),
                      SizedBox(width: 12),
                      Expanded(child: ShimmerBox(width: double.infinity, height: 112, radius: 16)),
                      SizedBox(width: 12),
                      Expanded(child: ShimmerBox(width: double.infinity, height: 112, radius: 16)),
                    ],
                  ),
                ],
              )
            : _error != null
                ? ListView(
                    children: [
                      const SizedBox(height: 60),
                      StatePlaceholderView(
                        icon: Icons.error_outline_rounded,
                        title: 'Không thể tải dữ liệu ví',
                        subtitle: _error!,
                        buttonLabel: 'Thử lại',
                        onButtonPressed: _loadData,
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    children: [
                      WalletHeroCard(
                        overview: _overview,
                        storeSafeMode: storeSafe,
                        onDepositTap: () =>
                            _openRouteAndRefresh('/wallet/deposit'),
                        onPackagesTap: () => _openRouteAndRefresh('/packages'),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: StatMetricTile(
                              icon: Icons.real_estate_agent_outlined,
                              color: AppColors.primary,
                              softBg: AppColors.primarySoft,
                              value: '${_overview.totalConsignments}',
                              label: 'Tin đăng',
                              subtitle: '${_overview.sellingConsignments} đang bán',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: StatMetricTile(
                              icon: Icons.payments_outlined,
                              color: AppColors.info,
                              softBg: AppColors.infoSoft,
                              value: _overview.totalDeposited > 0
                                  ? formatCompactPrice(_overview.totalDeposited)
                                  : '0 đ',
                              label: 'Đã nạp',
                              subtitle: '${_overview.pendingPayments} chờ xử lý',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _openRouteAndRefresh('/support'),
                              child: StatMetricTile(
                                icon: Icons.support_agent_outlined,
                                color: AppColors.warning,
                                softBg: AppColors.warningSoft,
                                value: '${_overview.openTickets}',
                                label: 'Hỗ trợ',
                                subtitle: 'yêu cầu mở',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => _openRouteAndRefresh('/wallet/ledger'),
                          icon: const Icon(Icons.receipt_long_outlined, size: 18),
                          label: const Text('Xem biến động số dư ví'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const SectionHeader(title: 'Hoạt động gần đây'),
                      const SizedBox(height: AppSpacing.sm),
                      if (_activities.isEmpty)
                        const KhodatCard(
                          padding: EdgeInsets.all(28),
                          elevated: false,
                          child: Center(
                            child: Text(
                              'Chưa có hoạt động nào gần đây',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ),
                        )
                      else
                        ..._activities.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: RecentActivityTile(activity: item),
                          ),
                        ),
                    ],
                  ),
      ),
    );
  }
}
