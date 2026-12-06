import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../consignments/domain/property_labels.dart';
import '../../domain/public_search_filter.dart';

/// Quick province chips loaded from `/api/public/featured-provinces`.
class FeaturedProvincesStrip extends StatelessWidget {
  final List<FeaturedProvince> provinces;
  final String? selectedProvince;
  final ValueChanged<String?> onSelectProvince;

  const FeaturedProvincesStrip({
    super.key,
    required this.provinces,
    required this.selectedProvince,
    required this.onSelectProvince,
  });

  @override
  Widget build(BuildContext context) {
    if (provinces.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: provinces.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            final selected =
                selectedProvince == null || selectedProvince!.isEmpty;
            return _ProvincePill(
              label: 'Tất cả khu vực',
              selected: selected,
              onTap: () => onSelectProvince(null),
            );
          }
          final item = provinces[index - 1];
          final selected = selectedProvince == item.name;
          final label =
              item.count > 0 ? '${item.name} (${item.count})' : item.name;
          return _ProvincePill(
            label: label,
            selected: selected,
            onTap: () => onSelectProvince(selected ? null : item.name),
          );
        },
      ),
    );
  }
}

class _ProvincePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ProvincePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.border,
      ),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : AppColors.textSecondary,
      ),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
      onSelected: (_) => onTap(),
    );
  }
}

/// Displays active filter tags with one-tap removal and "Xóa tất cả".
class ActiveFiltersBar extends StatelessWidget {
  final PublicSearchFilter filter;
  final ValueChanged<PublicSearchFilter> onUpdate;

  const ActiveFiltersBar({
    super.key,
    required this.filter,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final chips = <(String, VoidCallback)>[
      if (filter.province != null)
        (
          filter.province!,
          () => onUpdate(filter.copyWith(clearProvince: true, clearDistrict: true))
        ),
      if (filter.district != null)
        (filter.district!, () => onUpdate(filter.copyWith(clearDistrict: true))),
      if (filter.priceRange != null)
        (
          PropertyLabels.priceRangeLabel(filter.priceRange!),
          () => onUpdate(filter.copyWith(clearPriceRange: true))
        ),
      if (filter.propertyType != null)
        (
          PropertyLabels.landTypeLabel(filter.propertyType!),
          () => onUpdate(filter.copyWith(clearPropertyType: true))
        ),
      if (filter.areaRange != null)
        (
          PropertyLabels.areaRangeLabel(filter.areaRange!),
          () => onUpdate(filter.copyWith(clearAreaRange: true))
        ),
      if (filter.thoCu != null)
        (
          PropertyLabels.thoCuLabel(filter.thoCu),
          () => onUpdate(filter.copyWith(clearThoCu: true))
        ),
      if (filter.direction != null)
        (
          'Hướng ${PropertyLabels.directionLabel(filter.direction!)}',
          () => onUpdate(filter.copyWith(clearDirection: true))
        ),
      if (filter.frontage != null)
        (
          'MT ${PropertyLabels.frontageLabel(filter.frontage!)}',
          () => onUpdate(filter.copyWith(clearFrontage: true))
        ),
      if (filter.sort != null)
        (
          PropertyLabels.sortLabel(filter.sort!),
          () => onUpdate(filter.copyWith(clearSort: true))
        ),
    ];

    if (chips.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: chips.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          if (i == chips.length) {
            return ActionChip(
              label: const Text(
                'Xóa lọc',
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              backgroundColor: AppColors.errorSoft,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
              onPressed: () =>
                  onUpdate(PublicSearchFilter(search: filter.search)),
            );
          }
          final (label, onRemove) = chips[i];
          return InputChip(
            label: Text(
              label,
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            deleteIcon: const Icon(
              Icons.close_rounded,
              size: 14,
              color: AppColors.primaryDark,
            ),
            onDeleted: onRemove,
            backgroundColor: AppColors.primarySoft,
            side: const BorderSide(color: AppColors.primaryBorder),
            shape: RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
          );
        },
      ),
    );
  }
}
