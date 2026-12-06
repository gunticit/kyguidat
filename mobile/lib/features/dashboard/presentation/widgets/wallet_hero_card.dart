import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/khodat_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/dashboard_repository.dart';

/// Emerald gradient wallet card on crisp Light Mode canvas.
class WalletHeroCard extends StatelessWidget {
  final DashboardOverview overview;
  final VoidCallback onDepositTap;
  final VoidCallback onPackagesTap;
  final bool storeSafeMode;

  const WalletHeroCard({
    super.key,
    required this.overview,
    required this.onDepositTap,
    required this.onPackagesTap,
    this.storeSafeMode = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.walletGradient,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppColors.primaryShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: AppRadius.mdAll,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Số dư ví Kho Đất',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            formatCurrency(overview.walletBalance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _WalletActionButton(
                  icon: storeSafeMode
                      ? Icons.receipt_long_outlined
                      : Icons.qr_code_2_rounded,
                  label: storeSafeMode ? 'Lịch sử GD' : 'Nạp VietQR',
                  onTap: onDepositTap,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _WalletActionButton(
                  icon: Icons.workspace_premium_outlined,
                  label: storeSafeMode ? 'Gói của tôi' : 'Gói đăng bài',
                  onTap: onPackagesTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WalletActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _WalletActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.18),
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Minimalist KPI stat tile.
class StatMetricTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color softBg;
  final String value;
  final String label;
  final String subtitle;

  const StatMetricTile({
    super.key,
    required this.icon,
    required this.color,
    required this.softBg,
    required this.value,
    required this.label,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return KhodatCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: softBg,
              borderRadius: AppRadius.smAll,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

/// Recent activity row with soft status badge.
class RecentActivityTile extends StatelessWidget {
  final Map<String, dynamic> activity;

  const RecentActivityTile({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final type = activity['type']?.toString() ?? '';
    final title = activity['title']?.toString() ?? '';
    final status = activity['status']?.toString() ?? '';
    final createdAt = activity['created_at']?.toString();

    final (icon, color, bg) = switch (type) {
      'consignment' => (
          Icons.real_estate_agent_outlined,
          AppColors.primary,
          AppColors.primarySoft
        ),
      'payment' => (
          Icons.account_balance_wallet_outlined,
          AppColors.info,
          AppColors.infoSoft
        ),
      'support' => (
          Icons.support_agent_outlined,
          AppColors.warning,
          AppColors.warningSoft
        ),
      _ => (Icons.notifications_outlined, AppColors.textMuted, AppColors.surfaceMuted),
    };

    return KhodatCard(
      padding: const EdgeInsets.all(14),
      elevated: false,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: bg, borderRadius: AppRadius.mdAll),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 13.5,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatTimeAgo(createdAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(status: status, compact: true),
        ],
      ),
    );
  }
}
