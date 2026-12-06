import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/khodat_button.dart';
import '../../../consignments/domain/property_labels.dart';
import '../../domain/public_search_filter.dart';

/// Shows the full 15-criteria real-estate filter bottom sheet matching `khodat.com`.
Future<PublicSearchFilter?> showDeepFilterSheet(
  BuildContext context, {
  required PublicSearchFilter initialFilter,
  required List<ProvinceItem> provinces,
}) {
  return showModalBottomSheet<PublicSearchFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    builder: (_) => _DeepFilterSheetBody(
      initialFilter: initialFilter,
      provinces: provinces,
    ),
  );
}

class _DeepFilterSheetBody extends StatefulWidget {
  final PublicSearchFilter initialFilter;
  final List<ProvinceItem> provinces;

  const _DeepFilterSheetBody({
    required this.initialFilter,
    required this.provinces,
  });

  @override
  State<_DeepFilterSheetBody> createState() => _DeepFilterSheetBodyState();
}

class _DeepFilterSheetBodyState extends State<_DeepFilterSheetBody> {
  late PublicSearchFilter _draft;
  late final TextEditingController _soToCtl;
  late final TextEditingController _soThuaCtl;
  late final TextEditingController _phoneCtl;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialFilter;
    _soToCtl = TextEditingController(text: _draft.soTo ?? '');
    _soThuaCtl = TextEditingController(text: _draft.soThua ?? '');
    _phoneCtl = TextEditingController(text: _draft.phone ?? '');
  }

  @override
  void dispose() {
    _soToCtl.dispose();
    _soThuaCtl.dispose();
    _phoneCtl.dispose();
    super.dispose();
  }

  List<String> get _currentWards {
    if (_draft.province == null || _draft.province!.isEmpty) return const [];
    for (final p in widget.provinces) {
      if (p.name == _draft.province) return p.wards;
    }
    return const [];
  }

  void _reset() {
    _soToCtl.clear();
    _soThuaCtl.clear();
    _phoneCtl.clear();
    setState(() => _draft = PublicSearchFilter(search: _draft.search));
  }

  void _apply() {
    final result = _draft.copyWith(
      soTo: _soToCtl.text.trim(),
      clearSoTo: _soToCtl.text.trim().isEmpty,
      soThua: _soThuaCtl.text.trim(),
      clearSoThua: _soThuaCtl.text.trim().isEmpty,
      phone: _phoneCtl.text.trim(),
      clearPhone: _phoneCtl.text.trim().isEmpty,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final provinceNames = widget.provinces.map((p) => p.name).toList();
    final selectedProvince = provinceNames.contains(_draft.province)
        ? _draft.province
        : null;
    final wards = _currentWards;
    final selectedWard = wards.contains(_draft.district) ? _draft.district : null;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      maxChildSize: 0.94,
      minChildSize: 0.5,
      builder: (context, scrollCtl) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderStrong,
              borderRadius: AppRadius.pillAll,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
            child: Row(
              children: [
                Text(
                  'Bộ lọc chi tiết',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Spacer(),
                TextButton(
                  onPressed: _reset,
                  child: const Text('Làm mới'),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView(
              controller: scrollCtl,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                _DropdownField(
                  label: 'Tỉnh / Thành phố',
                  value: selectedProvince,
                  hint: 'Tất cả tỉnh/thành',
                  items: provinceNames.map((n) => (n, n)).toList(),
                  onChanged: (v) => setState(() {
                    _draft = _draft.copyWith(
                      province: v,
                      clearProvince: v == null,
                      clearDistrict: true,
                    );
                  }),
                ),
                const SizedBox(height: 14),
                _DropdownField(
                  label: 'Xã / Phường / Đặc khu',
                  value: selectedWard,
                  hint: selectedProvince == null
                      ? 'Chọn tỉnh/thành trước'
                      : 'Tất cả xã/phường',
                  enabled: selectedProvince != null && wards.isNotEmpty,
                  items: wards.map((w) => (w, w)).toList(),
                  onChanged: (v) => setState(() {
                    _draft = _draft.copyWith(
                      district: v,
                      clearDistrict: v == null,
                    );
                  }),
                ),
                const SizedBox(height: 14),
                _DropdownField(
                  label: 'Tài chính (Khoảng giá)',
                  value: _draft.priceRange,
                  hint: 'Tất cả mức giá',
                  items: PropertyLabels.priceRanges,
                  onChanged: (v) => setState(() {
                    _draft = _draft.copyWith(
                      priceRange: v,
                      clearPriceRange: v == null,
                    );
                  }),
                ),
                const SizedBox(height: 14),
                _DropdownField(
                  label: 'Loại bất động sản',
                  value: _draft.propertyType,
                  hint: 'Tất cả loại BĐS',
                  items: PropertyLabels.propertyTypes,
                  onChanged: (v) => setState(() {
                    _draft = _draft.copyWith(
                      propertyType: v,
                      clearPropertyType: v == null,
                    );
                  }),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DropdownField(
                        label: 'Nhà trên đất',
                        value: _draft.houseOnLand,
                        hint: 'Tất cả',
                        items: PropertyLabels.houseOnLandOptions,
                        onChanged: (v) => setState(() {
                          _draft = _draft.copyWith(
                            houseOnLand: v,
                            clearHouseOnLand: v == null,
                            clearFloorAreaRange: v != 'co',
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DropdownField(
                        label: 'Diện tích sàn',
                        value: _draft.houseOnLand == 'co'
                            ? _draft.floorAreaRange
                            : null,
                        hint: 'Tất cả',
                        enabled: _draft.houseOnLand == 'co',
                        items: PropertyLabels.floorAreaRanges,
                        onChanged: (v) => setState(() {
                          _draft = _draft.copyWith(
                            floorAreaRange: v,
                            clearFloorAreaRange: v == null,
                          );
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DropdownField(
                        label: 'Thổ cư',
                        value: _draft.thoCu,
                        hint: 'Tất cả',
                        items: PropertyLabels.thoCuOptions,
                        onChanged: (v) => setState(() {
                          _draft = _draft.copyWith(
                            thoCu: v,
                            clearThoCu: v == null,
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DropdownField(
                        label: 'Đường thể hiện',
                        value: _draft.roadType,
                        hint: 'Tất cả',
                        items: PropertyLabels.roadTypeOptions,
                        onChanged: (v) => setState(() {
                          _draft = _draft.copyWith(
                            roadType: v,
                            clearRoadType: v == null,
                          );
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DropdownField(
                        label: 'Chiều dài mặt tiền',
                        value: _draft.frontage,
                        hint: 'Tất cả',
                        items: PropertyLabels.frontageRanges,
                        onChanged: (v) => setState(() {
                          _draft = _draft.copyWith(
                            frontage: v,
                            clearFrontage: v == null,
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DropdownField(
                        label: 'Diện tích đất',
                        value: _draft.areaRange,
                        hint: 'Tất cả',
                        items: PropertyLabels.areaRanges,
                        onChanged: (v) => setState(() {
                          _draft = _draft.copyWith(
                            areaRange: v,
                            clearAreaRange: v == null,
                          );
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DropdownField(
                        label: 'Hướng đất',
                        value: _draft.direction,
                        hint: 'Tất cả',
                        items: PropertyLabels.directions,
                        onChanged: (v) => setState(() {
                          _draft = _draft.copyWith(
                            direction: v,
                            clearDirection: v == null,
                          );
                        }),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DropdownField(
                        label: 'Sắp xếp',
                        value: _draft.sort,
                        hint: 'Mặc định',
                        items: PropertyLabels.sortOptions,
                        onChanged: (v) => setState(() {
                          _draft = _draft.copyWith(
                            sort: v,
                            clearSort: v == null,
                          );
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Số tờ',
                              style: Theme.of(context).textTheme.labelMedium),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _soToCtl,
                            decoration: const InputDecoration(hintText: 'VD: 12'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Số thửa',
                              style: Theme.of(context).textTheme.labelMedium),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _soThuaCtl,
                            decoration: const InputDecoration(hintText: 'VD: 45'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Tìm nhanh theo STT hoặc SĐT',
                    style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 6),
                TextField(
                  controller: _phoneCtl,
                  decoration: const InputDecoration(
                    hintText: 'Nhập số thứ tự hoặc số điện thoại...',
                    prefixIcon: Icon(Icons.tag_rounded, size: 18),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: KhodatPrimaryButton(
              label: 'Áp dụng bộ lọc',
              icon: Icons.search_rounded,
              onPressed: _apply,
            ),
          ),
        ],
      ),
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String label;
  final String? value;
  final String hint;
  final List<(String, String)> items;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  const _DropdownField({
    required this.label,
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final validValue =
        items.any((item) => item.$1 == value) ? value : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          key: ValueKey('$label:$validValue:${items.length}'),
          initialValue: validValue,
          isExpanded: true,
          decoration: InputDecoration(
            hintText: hint,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            fillColor: enabled ? AppColors.surface : AppColors.surfaceMuted,
          ),
          items: [
            DropdownMenuItem<String>(
              value: null,
              child: Text(
                hint,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
              ),
            ),
            ...items.map(
              (item) => DropdownMenuItem<String>(
                value: item.$1,
                child: Text(
                  item.$2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5),
                ),
              ),
            ),
          ],
          onChanged: enabled ? onChanged : null,
        ),
      ],
    );
  }
}
