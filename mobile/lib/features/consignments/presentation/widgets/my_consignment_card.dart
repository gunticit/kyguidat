import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/khodat_cached_image.dart';
import '../../../../core/widgets/khodat_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/consignment.dart';

/// Compact horizontal Light Mode card for the user's own consignments list.
class MyConsignmentCard extends StatelessWidget {
  final Consignment consignment;
  final VoidCallback onTap;

  const MyConsignmentCard({
    super.key,
    required this.consignment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final daysLeft = consignment.daysRemaining;

    return KhodatCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KhodatCachedImage(
            imageUrl: consignment.displayImage,
            width: 88,
            height: 88,
            borderRadius: AppRadius.mdAll,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge(
                      status: consignment.effectiveStatus,
                      compact: true,
                    ),
                    const Spacer(),
                    if (daysLeft != null && daysLeft >= 0)
                      Text(
                        'Còn $daysLeft ngày',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: daysLeft <= 5
                              ? AppColors.warning
                              : AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  consignment.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                        height: 1.3,
                      ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      formatCompactPrice(consignment.price),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      formatDate(consignment.createdAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
