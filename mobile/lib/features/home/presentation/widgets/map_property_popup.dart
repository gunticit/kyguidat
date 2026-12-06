import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/khodat_cached_image.dart';
import '../../../../core/widgets/khodat_card.dart';
import '../../../consignments/domain/consignment.dart';
import '../../../consignments/domain/property_labels.dart';

/// Rich property preview popup shown when tapping a map marker (parity with khodat.com).
class MapPropertyPopup extends StatelessWidget {
  final Consignment property;
  final VoidCallback onClose;
  final VoidCallback onViewDetail;

  const MapPropertyPopup({
    super.key,
    required this.property,
    required this.onClose,
    required this.onViewDetail,
  });

  @override
  Widget build(BuildContext context) {
    final directionsText = property.landDirections
        .map(PropertyLabels.directionLabel)
        .where((s) => s.isNotEmpty)
        .join(', ');

    final specs = <(String, String)>[
      if (property.areaDimensions != null && property.areaDimensions!.isNotEmpty)
        ('Diện tích', property.areaDimensions!),
      if (property.residentialArea != null && property.residentialArea! > 0)
        ('Thổ cư', formatArea(property.residentialArea)),
      if (directionsText.isNotEmpty) ('Hướng', directionsText),
      if (property.road != null && property.road!.isNotEmpty)
        ('Đường', property.road!),
      if (property.frontageActual != null && property.frontageActual! > 0)
        ('Mặt tiền', '${property.frontageActual!.toStringAsFixed(0)} m'),
    ];

    return KhodatCard(
      padding: EdgeInsets.zero,
      borderRadius: AppRadius.lg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(10),
                child: KhodatCachedImage(
                  imageUrl: property.displayImage,
                  width: 92,
                  height: 92,
                  borderRadius: AppRadius.mdAll,
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 10, 6, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: AppRadius.smAll,
                            ),
                            child: Text(
                              'Mã: ${property.displayCode}',
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          InkWell(
                            onTap: onClose,
                            borderRadius: AppRadius.pillAll,
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        property.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontSize: 13.5,
                              height: 1.25,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatCompactPrice(property.price),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        property.address.isNotEmpty
                            ? property.address
                            : property.locationSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (specs.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: specs
                    .take(4)
                    .map(
                      (s) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: AppRadius.smAll,
                        ),
                        child: Text(
                          '${s.$1}: ${s.$2}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: SizedBox(
              height: 38,
              child: FilledButton(
                onPressed: onViewDetail,
                child: const Text(
                  'Xem chi tiết bất động sản',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
