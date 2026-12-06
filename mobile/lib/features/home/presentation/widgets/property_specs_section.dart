import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/khodat_card.dart';
import '../../../consignments/domain/consignment.dart';
import '../../../consignments/domain/property_labels.dart';

/// Overflow-safe adaptive 2-column specs wrap matching `show.blade.php`.
class PropertySpecsSection extends StatelessWidget {
  final Consignment property;

  const PropertySpecsSection({super.key, required this.property});

  @override
  Widget build(BuildContext context) {
    final landTypeStr = property.landTypes
        .map(PropertyLabels.landTypeLabel)
        .where((s) => s.isNotEmpty)
        .join(', ');

    final directionStr = property.landDirections
        .map(PropertyLabels.directionLabel)
        .where((s) => s.isNotEmpty)
        .join(', ');

    final parcelParts = <String>[
      if (property.sheetNumber != null && property.sheetNumber!.isNotEmpty)
        'Tờ ${property.sheetNumber}',
      if (property.parcelNumber != null && property.parcelNumber!.isNotEmpty)
        'Thửa ${property.parcelNumber}',
    ];

    final specs = <(IconData, String, String)>[
      (Icons.tag_rounded, 'Mã bất động sản', property.displayCode),
      if (property.areaDimensions != null && property.areaDimensions!.isNotEmpty)
        (Icons.straighten_rounded, 'Kích thước / DT', property.areaDimensions!),
      if (property.residentialArea != null && property.residentialArea! > 0)
        (
          Icons.foundation_rounded,
          'Thổ cư',
          formatArea(property.residentialArea),
        )
      else if (property.residentialType != null &&
          property.residentialType!.isNotEmpty)
        (
          Icons.foundation_rounded,
          'Thổ cư',
          PropertyLabels.thoCuLabel(property.residentialType),
        ),
      if (property.frontageActual != null && property.frontageActual! > 0)
        (
          Icons.swap_horiz_rounded,
          'Mặt tiền',
          '${property.frontageActual!.toStringAsFixed(1).replaceAll('.0', '')} m',
        ),
      if (directionStr.isNotEmpty)
        (Icons.explore_outlined, 'Hướng đất', directionStr),
      if (landTypeStr.isNotEmpty)
        (Icons.category_outlined, 'Loại BĐS', landTypeStr),
      if (property.road != null && property.road!.isNotEmpty)
        (Icons.alt_route_rounded, 'Loại đường', property.road!),
      if (property.hasHouse == 'yes' || property.hasHouse == 'co')
        (
          Icons.home_outlined,
          'Nhà trên đất',
          property.floorArea != null && property.floorArea! > 0
              ? 'Có (${formatArea(property.floorArea)})'
              : 'Có nhà',
        ),
      if (parcelParts.isNotEmpty)
        (Icons.grid_view_outlined, 'Tờ / Thửa', parcelParts.join(' - ')),
      if (property.createdAt.isNotEmpty)
        (Icons.calendar_today_outlined, 'Ngày đăng', formatDate(property.createdAt)),
    ];

    if (specs.isEmpty) return const SizedBox.shrink();

    return KhodatCard(
      padding: const EdgeInsets.all(16),
      elevated: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Thông tin chi tiết',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: specs.map((spec) {
                  final (icon, label, value) = spec;
                  return SizedBox(
                    width: tileWidth,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        children: [
                          Icon(icon, size: 17, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  value,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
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
      ),
    );
  }
}
