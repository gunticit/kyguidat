import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/api_config.dart';
import '../../../core/config/store_policy_config.dart';
import '../../../core/network/api_error.dart';
import '../../../core/security/safe_url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/khodat_button.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/presentation/auth_provider.dart';
import '../data/package_repository.dart';
import '../domain/posting_package_models.dart';

/// Posting Packages screen: active subscription banner, plans catalog, wallet purchase, and history.
class PackagesScreen extends ConsumerStatefulWidget {
  const PackagesScreen({super.key});

  @override
  ConsumerState<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends ConsumerState<PackagesScreen> {
  List<PostingPackageModel> _packages = const [];
  CurrentPackageSummary _current = const CurrentPackageSummary();
  List<UserPackageHistoryItem> _history = const [];
  bool _loading = true;
  int? _purchasingId;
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
    final repo = ref.read(packageRepositoryProvider);
    final isAuth = ref.read(authProvider).isAuthenticated;

    try {
      final availableFuture = repo.getAvailablePackages();
      final currentFuture = isAuth
          ? repo.getCurrentPackage().catchError((_) => <String, dynamic>{})
          : Future.value(<String, dynamic>{});
      final myFuture = isAuth
          ? repo.getMyPackages().catchError((_) => <String, dynamic>{})
          : Future.value(<String, dynamic>{});

      final results =
          await Future.wait([availableFuture, currentFuture, myFuture]);
      if (!mounted) return;

      final availableRaw = results[0] as List<Map<String, dynamic>>;
      final currentRaw = results[1] as Map<String, dynamic>;
      final myRaw = results[2] as Map<String, dynamic>;
      final myListRaw = myRaw['packages'] is List
          ? (myRaw['packages'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const <Map<String, dynamic>>[];

      setState(() {
        _packages = availableRaw.map(PostingPackageModel.fromJson).toList();
        _current = CurrentPackageSummary.fromJson(currentRaw);
        _history = myListRaw.map(UserPackageHistoryItem.fromJson).toList();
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

  Future<void> _onBuyTap(PostingPackageModel pkg) async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) {
      context.push('/login?from=/packages');
      return;
    }

    final balance = auth.user?.walletBalance ?? 0;
    if (balance < pkg.price) {
      final deficit = pkg.price - balance;
      final goDeposit = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Số dư ví chưa đủ'),
          content: Text(
            'Gói "${pkg.name}" có giá ${formatCurrency(pkg.price)}. '
            'Số dư hiện tại của bạn là ${formatCurrency(balance)} '
            '(thiếu ${formatCurrency(deficit)}).',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Để sau'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Nạp tiền ngay'),
            ),
          ],
        ),
      );
      if (goDeposit == true && mounted) {
        await context.push('/wallet/deposit');
        if (mounted) {
          await ref.read(authProvider.notifier).refreshUser();
          _load();
        }
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          _current.hasActivePackage
              ? 'Xác nhận gia hạn cộng dồn'
              : 'Xác nhận mua gói',
        ),
        content: Text(
          'Mua "${pkg.name}" (${pkg.durationMonths} tháng) với giá '
          '${formatCurrency(pkg.price)} từ số dư ví?\n\n'
          '${_current.hasActivePackage ? 'Thời hạn mới sẽ được cộng dồn trực tiếp vào gói đang hoạt động.' : 'Gói sẽ kích hoạt ngay lập tức sau khi thanh toán.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Thanh toán bằng ví'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _purchasingId = pkg.id);
    try {
      await ref.read(packageRepositoryProvider).purchaseWithWallet(pkg.id);
      await ref.read(authProvider.notifier).refreshUser();
      if (!mounted) return;
      setState(() => _purchasingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã kích hoạt ${pkg.name} thành công!'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      setState(() => _purchasingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(parseApiError(e)),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final balance = auth.user?.walletBalance ?? 0;
    final storeSafe = StorePolicyConfig.isStoreSafePaymentsMode;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(storeSafe ? 'Thông tin gói & Hạn mức' : 'Gói đăng bài'),
        actions: [
          if (auth.isAuthenticated && !storeSafe)
            TextButton.icon(
              onPressed: () async {
                await context.push('/wallet/deposit');
                if (mounted) {
                  await ref.read(authProvider.notifier).refreshUser();
                  _load();
                }
              },
              icon: const Icon(Icons.add_card_rounded, size: 18),
              label: const Text('Nạp ví'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            ref.read(authProvider.notifier).refreshUser(),
            _load(),
          ]);
        },
        color: AppColors.primary,
        child: _loading
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: const [
                  ShimmerBox(width: double.infinity, height: 120, radius: 16),
                  SizedBox(height: 14),
                  ShimmerBox(width: double.infinity, height: 220, radius: 16),
                  SizedBox(height: 14),
                  ShimmerBox(width: double.infinity, height: 220, radius: 16),
                ],
              )
            : _error != null
                ? ListView(
                    children: [
                      const SizedBox(height: 60),
                      StatePlaceholderView(
                        icon: Icons.error_outline_rounded,
                        title: 'Không tải được danh sách gói',
                        subtitle: _error!,
                        buttonLabel: 'Thử lại',
                        onButtonPressed: _load,
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                    children: [
                      if (auth.isAuthenticated) ...[
                        _CurrentSubscriptionCard(
                          summary: _current,
                          walletBalance: balance,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      Text(
                        storeSafe
                            ? 'Quyền lợi các hạng gói thành viên'
                            : 'Chọn gói phù hợp nhu cầu đăng tin',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        storeSafe
                            ? 'Gói thành viên đã kích hoạt trên tài khoản Khodat.com được đồng bộ tự động vào ứng dụng. Cần hỗ trợ vui lòng gọi ${ApiConfig.supportHotline}.'
                            : 'Mua thêm khi đang còn gói sẽ tự động cộng dồn thời hạn sử dụng.',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (storeSafe) ...[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: () =>
                              safeLaunchPhone(ApiConfig.supportHotline),
                          icon: const Icon(Icons.phone_outlined, size: 17),
                          label: const Text(
                            'Liên hệ CSKH ${ApiConfig.supportHotline}',
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      if (_packages.isEmpty)
                        const StatePlaceholderView(
                          icon: Icons.inventory_2_outlined,
                          title: 'Chưa có gói đăng bài nào',
                          subtitle: 'Vui lòng quay lại sau.',
                        )
                      else
                        ..._packages.map(
                          (pkg) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _PackagePlanCard(
                              package: pkg,
                              hasActivePackage: _current.hasActivePackage,
                              purchasing: _purchasingId == pkg.id,
                              disabled: _purchasingId != null,
                              showPurchaseButton: !storeSafe,
                              onBuy: () => _onBuyTap(pkg),
                            ),
                          ),
                        ),
                      if (_history.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        const Text(
                          'Lịch sử đăng ký gói',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ..._history.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _PackageHistoryTile(item: item),
                          ),
                        ),
                      ],
                    ],
                  ),
      ),
    );
  }
}

class _CurrentSubscriptionCard extends StatelessWidget {
  final CurrentPackageSummary summary;
  final double walletBalance;

  const _CurrentSubscriptionCard({
    required this.summary,
    required this.walletBalance,
  });

  @override
  Widget build(BuildContext context) {
    return KhodatCard(
      padding: const EdgeInsets.all(16),
      color: AppColors.primaryDark,
      elevated: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_rounded, color: Colors.amber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  summary.hasActivePackage
                      ? summary.packageName ?? 'Gói đang hoạt động'
                      : 'Chưa có gói đăng bài',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(
                  'Ví: ${formatCurrency(walletBalance)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (summary.hasActivePackage)
            Text(
              'Hạn dùng đến ${summary.expiresAt ?? '-'} (còn ${summary.remainingDays ?? 0} ngày)',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            )
          else
            Text(
              StorePolicyConfig.isStoreSafePaymentsMode
                  ? 'Tài khoản chưa có gói đăng bài hoạt động.'
                  : 'Chưa có gói đăng bài. Chọn mua gói bên dưới để bắt đầu đăng tin.',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
        ],
      ),
    );
  }
}

class _PackagePlanCard extends StatelessWidget {
  final PostingPackageModel package;
  final bool hasActivePackage;
  final bool purchasing;
  final bool disabled;
  final bool showPurchaseButton;
  final VoidCallback onBuy;

  const _PackagePlanCard({
    required this.package,
    required this.hasActivePackage,
    required this.purchasing,
    required this.disabled,
    this.showPurchaseButton = true,
    required this.onBuy,
  });

  @override
  Widget build(BuildContext context) {
    return KhodatCard(
      padding: const EdgeInsets.all(18),
      borderColor: package.isPopular ? AppColors.primary : AppColors.border,
      elevated: package.isPopular,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  package.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (package.isPopular)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: const Text(
                    'Phổ biến nhất',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
            ],
          ),
          if (package.description != null && package.description!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              package.description!,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                formatCurrency(package.price),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              Text(
                '/ ${package.durationMonths} tháng',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              if (package.originalPrice != null &&
                  package.originalPrice! > package.price)
                Text(
                  formatCurrency(package.originalPrice),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (package.discountPercentage > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.errorSoft,
                    borderRadius: AppRadius.pillAll,
                  ),
                  child: Text(
                    '-${package.discountPercentage}%',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _FeatureBullet(
            text: package.isUnlimited
                ? 'Không giới hạn số lượng tin đăng'
                : 'Tối đa ${package.postLimit} tin đăng',
          ),
          if (package.featuredPosts > 0)
            _FeatureBullet(text: '${package.featuredPosts} tin nổi bật ưu tiên'),
          if (package.prioritySupport)
            const _FeatureBullet(text: 'Hỗ trợ duyệt bài & CSKH ưu tiên'),
          ...package.features.map((f) => _FeatureBullet(text: f)),
          if (showPurchaseButton) ...[
            const SizedBox(height: 14),
            KhodatPrimaryButton(
              label: hasActivePackage ? 'Gia hạn cộng dồn' : 'Mua gói bằng ví',
              loading: purchasing,
              onPressed: disabled ? null : onBuy,
            ),
          ],
        ],
      ),
    );
  }
}

class _FeatureBullet extends StatelessWidget {
  final String text;
  const _FeatureBullet({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.check_circle_rounded,
              size: 16,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PackageHistoryTile extends StatelessWidget {
  final UserPackageHistoryItem item;
  const _PackageHistoryTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return KhodatCard(
      padding: const EdgeInsets.all(14),
      elevated: false,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.packageName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.startedAt} → ${item.expiresAt}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  formatCurrency(item.amountPaid),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
          StatusBadge(
            status: item.isActive ? 'active' : item.status,
            compact: true,
          ),
        ],
      ),
    );
  }
}
