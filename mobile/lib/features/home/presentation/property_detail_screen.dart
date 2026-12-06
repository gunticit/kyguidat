import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/api_config.dart';
import '../../../core/network/api_error.dart';
import '../../../core/security/content_moderation_store.dart';
import '../../../core/security/safe_url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/khodat_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/widgets/youtube_description_view.dart';
import '../../consignments/data/consignment_repository.dart';
import '../../consignments/domain/consignment.dart';
import '../../consignments/domain/property_labels.dart';
import '../domain/public_search_filter.dart';
import 'fullscreen_map_screen.dart';
import 'widgets/property_gallery_carousel.dart';
import 'widgets/property_listing_card.dart';
import 'widgets/property_map_widget.dart';
import 'widgets/property_specs_section.dart';
import 'widgets/report_listing_sheet.dart';

/// Full public real-estate detail screen with gallery, specs, map, related listings, and Call/Zalo bar.
class PropertyDetailScreen extends ConsumerStatefulWidget {
  final String slugOrId;
  final Consignment? initialProperty;

  const PropertyDetailScreen({
    super.key,
    required this.slugOrId,
    this.initialProperty,
  });

  @override
  ConsumerState<PropertyDetailScreen> createState() =>
      _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends ConsumerState<PropertyDetailScreen> {
  Consignment? _property;
  List<Consignment> _related = const [];
  bool _loading = true;
  bool _mapFocused = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _property = widget.initialProperty;
    _loading = widget.initialProperty == null;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final repo = ref.read(consignmentRepositoryProvider);
    try {
      final detail = await repo.getPublicDetail(widget.slugOrId);
      if (!mounted) return;
      setState(() {
        _property = detail;
        _loading = false;
        _error = null;
      });
      if (detail.province != null && detail.province!.isNotEmpty) {
        final relatedRes = await repo.getPublicList(
          filter: PublicSearchFilter(province: detail.province),
          page: 1,
          limit: 6,
        );
        if (!mounted) return;
        setState(() {
          _related =
              relatedRes.items.where((item) => item.id != detail.id).toList();
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_property == null) _error = parseApiError(e);
      });
    }
  }

  String get _contactPhone {
    final p = _property;
    final raw = (p?.consignerPhone?.trim().isNotEmpty == true)
        ? p!.consignerPhone!
        : (p?.sellerPhone.trim().isNotEmpty == true)
            ? p!.sellerPhone
            : ApiConfig.supportHotline;
    return raw.replaceAll(RegExp(r'[^0-9+]'), '');
  }

  Future<void> _openExternalGoogleMaps() async {
    final p = _property;
    if (p == null) return;
    if (await safeLaunchExternalUrl(p.googleMapLink)) return;
    if (p.hasValidCoordinates) {
      await safeLaunchExternalUrl(
        'https://www.google.com/maps/search/?api=1&query=${p.latitude},${p.longitude}',
      );
      return;
    }
    if (p.address.isNotEmpty) {
      await safeLaunchExternalUrl(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(p.address)}',
      );
    }
  }

  Future<void> _onReportProperty(Consignment property) async {
    final result = await showReportListingSheet(context, property: property);
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.submittedToServer
              ? 'Đã gửi báo cáo vi phạm tới BQT ${ApiConfig.appName} và ẩn tin này.'
              : 'Đã ghi nhận báo cáo và ẩn tin khỏi danh sách của bạn.',
        ),
        backgroundColor: AppColors.primaryDark,
      ),
    );
    if (result.hidden && context.canPop()) {
      context.pop();
    }
  }

  Future<void> _onHideProperty(Consignment property) async {
    await ref.read(contentModerationProvider.notifier).hideProperty(property.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã ẩn tin này khỏi danh sách và bản đồ.'),
      ),
    );
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final property = _property;
    final moderation = ref.watch(contentModerationProvider);
    final visibleRelated =
        _related.where((item) => !moderation.isHidden(item)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(property?.displayCode ?? 'Chi tiết BĐS'),
        actions: [
          if (property != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              tooltip: 'Tùy chọn',
              onSelected: (value) {
                switch (value) {
                  case 'report':
                    _onReportProperty(property);
                  case 'hide':
                    _onHideProperty(property);
                  case 'web':
                    safeLaunchExternalUrl(
                      '${ApiConfig.webBaseUrl}/bat-dong-san/${property.detailSlugOrId}',
                    );
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'report',
                  child: Row(
                    children: [
                      Icon(Icons.flag_outlined, size: 19, color: AppColors.error),
                      SizedBox(width: 10),
                      Text('Báo cáo tin vi phạm'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'hide',
                  child: Row(
                    children: [
                      Icon(Icons.visibility_off_outlined, size: 19),
                      SizedBox(width: 10),
                      Text('Ẩn tin này'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'web',
                  child: Row(
                    children: [
                      Icon(Icons.open_in_new_rounded, size: 19),
                      SizedBox(width: 10),
                      Text('Mở trên khodat.com'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null || property == null
              ? StatePlaceholderView(
                  icon: Icons.error_outline_rounded,
                  title: 'Không thể tải bất động sản',
                  subtitle: _error ?? 'Tin đăng không tồn tại hoặc đã bị gỡ.',
                  buttonLabel: 'Thử lại',
                  onButtonPressed: _loadDetail,
                )
              : ListView(
                  physics: _mapFocused
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  padding: const EdgeInsets.only(bottom: 100),
                  children: [
                    PropertyGalleryCarousel(images: property.galleryImages),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              StatusBadge(status: property.effectiveStatus),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceMuted,
                                  borderRadius: AppRadius.smAll,
                                ),
                                child: Text(
                                  property.displayCode,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            property.title,
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(height: 1.3),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                formatCompactPrice(property.price),
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              if (property.price >= 1000000) ...[
                                const SizedBox(width: 10),
                                Text(
                                  formatCurrency(property.price),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.location_on_rounded,
                                  size: 17,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  property.address.isNotEmpty
                                      ? property.address
                                      : property.locationSummary,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          PropertySpecsSection(property: property),
                          const SizedBox(height: AppSpacing.md),
                          if (PropertyLabels.stripHtml(property.description)
                              .isNotEmpty) ...[
                            KhodatCard(
                              padding: const EdgeInsets.all(16),
                              elevated: false,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Mô tả chi tiết',
                                    style:
                                        Theme.of(context).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 10),
                                  YoutubeDescriptionView(
                                    text: PropertyLabels.stripHtml(
                                        property.description),
                                    textStyle: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(height: 1.6),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          KhodatCard(
                            padding: const EdgeInsets.all(16),
                            elevated: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SectionHeader(
                                  title: 'Vị trí trên bản đồ',
                                  actionLabel: 'Chỉ đường',
                                  onAction: _openExternalGoogleMaps,
                                ),
                                const SizedBox(height: 10),
                                if (property.hasValidCoordinates)
                                  PropertyMapWidget(
                                    properties: [property],
                                    height: 220,
                                    onInteractionFocusChanged: (focused) {
                                      if (_mapFocused != focused) {
                                        setState(() => _mapFocused = focused);
                                      }
                                    },
                                    onSelectPropertyDetail: (_) {},
                                    onOpenFullscreen: () {
                                      if (_mapFocused) {
                                        setState(() => _mapFocused = false);
                                      }
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => FullscreenMapScreen(
                                            properties: [property],
                                            title: property.title,
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                else
                                  OutlinedButton.icon(
                                    onPressed: _openExternalGoogleMaps,
                                    icon: const Icon(Icons.map_outlined),
                                    label: const Text('Mở vị trí trên Google Maps'),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (visibleRelated.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
                        child: SectionHeader(title: 'Bất động sản cùng khu vực'),
                      ),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: visibleRelated
                              .map(
                                (rel) => Container(
                                  width: 268,
                                  margin: const EdgeInsets.only(right: 14),
                                  child: PropertyListingCard(
                                    consignment: rel,
                                    onTap: () => context.push(
                                      '/property/${Uri.encodeComponent(rel.detailSlugOrId)}',
                                      extra: rel,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ],
                  ],
                ),
      bottomNavigationBar: property == null
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0x0A0F172A),
                    blurRadius: 16,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    IconButton.outlined(
                      onPressed: _openExternalGoogleMaps,
                      icon: const Icon(Icons.directions_outlined),
                      tooltip: 'Chỉ đường',
                      style: IconButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        side: const BorderSide(color: AppColors.border),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => safeLaunchZalo(_contactPhone),
                        icon: const Icon(Icons.chat_bubble_outline_rounded,
                            size: 18),
                        label: const Text('Nhắn Zalo'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          side: const BorderSide(color: AppColors.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => safeLaunchPhone(_contactPhone),
                        icon: const Icon(Icons.phone_rounded, size: 18),
                        label: const Text('Gọi ngay'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
