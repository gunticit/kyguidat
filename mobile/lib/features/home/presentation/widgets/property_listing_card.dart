import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/khodat_cached_image.dart';
import '../../../../core/widgets/khodat_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../consignments/domain/consignment.dart';
import '../../../consignments/domain/property_labels.dart';

/// Minimalist Light Mode real-estate listing card for the public feed (website parity).
class PropertyListingCard extends StatelessWidget {
  final Consignment consignment;
  final VoidCallback onTap;

  const PropertyListingCard({
    super.key,
    required this.consignment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final directionStr = consignment.landDirections
        .map(PropertyLabels.directionLabel)
        .where((s) => s.isNotEmpty)
        .join(', ');

    final landTypeStr = consignment.landTypes
        .map(PropertyLabels.landTypeLabel)
        .where((s) => s.isNotEmpty)
        .join(', ');

    final detailRows = <(IconData, String, String)>[
      if (consignment.areaDimensions != null &&
          consignment.areaDimensions!.isNotEmpty)
        (Icons.straighten_rounded, 'Diện tích', consignment.areaDimensions!),
      if (consignment.residentialArea != null &&
          consignment.residentialArea! > 0)
        (
          Icons.foundation_rounded,
          'Thổ cư',
          formatArea(consignment.residentialArea),
        )
      else if (consignment.residentialType != null &&
          consignment.residentialType!.isNotEmpty)
        (
          Icons.foundation_rounded,
          'Thổ cư',
          PropertyLabels.thoCuLabel(consignment.residentialType),
        ),
      if (directionStr.isNotEmpty)
        (Icons.explore_outlined, 'Hướng đất', directionStr),
      if (consignment.road != null && consignment.road!.isNotEmpty)
        (Icons.alt_route_rounded, 'Loại đường', consignment.road!),
      if (consignment.frontageActual != null && consignment.frontageActual! > 0)
        (
          Icons.swap_horiz_rounded,
          'Mặt tiền',
          '${consignment.frontageActual!.toStringAsFixed(1).replaceAll('.0', '')} m',
        ),
      if (consignment.hasHouse == 'yes' || consignment.hasHouse == 'co')
        (
          Icons.home_outlined,
          'Nhà trên đất',
          consignment.floorArea != null && consignment.floorArea! > 0
              ? 'Có (${formatArea(consignment.floorArea)})'
              : 'Có nhà',
        ),
      if (landTypeStr.isNotEmpty)
        (Icons.category_outlined, 'Loại BĐS', landTypeStr),
    ];

    return KhodatCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: KhodatCachedImage(imageUrl: consignment.displayImage),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: StatusBadge(
                  status: consignment.effectiveStatus,
                  compact: true,
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary.withValues(alpha: 0.72),
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Text(
                    consignment.displayCode,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      formatCompactPrice(consignment.price),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const Spacer(),
                    if (consignment.createdAt.isNotEmpty)
                      Text(
                        formatTimeAgo(consignment.createdAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  consignment.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        height: 1.35,
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 15,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        consignment.locationSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                      ),
                    ),
                  ],
                ),
                if (detailRows.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final colWidth = (constraints.maxWidth - 8) / 2;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: detailRows.map((row) {
                          final (icon, label, value) = row;
                          return SizedBox(
                            width: colWidth,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: AppRadius.smAll,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    icon,
                                    size: 13,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: '$label: ',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textMuted,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          TextSpan(
                                            text: value,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textPrimary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
