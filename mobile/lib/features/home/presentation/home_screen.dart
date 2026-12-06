import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/api_config.dart';
import '../../../core/network/api_error.dart';
import '../../../core/security/content_moderation_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/khodat_button.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/presentation/auth_provider.dart';
import '../../consignments/data/consignment_repository.dart';
import '../../consignments/domain/consignment.dart';
import '../domain/public_search_filter.dart';
import 'fullscreen_map_screen.dart';
import 'widgets/deep_filter_sheet.dart';
import 'widgets/explore_header_widgets.dart';
import 'widgets/property_listing_card.dart';
import 'widgets/property_map_widget.dart';

/// Explore tab (Sàn Đất công khai) — website-parity Map + Markers + Deep Filters + Infinite Feed.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchCtl = TextEditingController();
  final _scrollCtl = ScrollController();
  Timer? _debounce;
  CancelToken? _activeCancelToken;
  int _requestVersion = 0;

  PublicSearchFilter _filter = const PublicSearchFilter();
  List<Consignment> _items = const [];
  List<Consignment> _mapMarkers = const [];
  List<ProvinceItem> _provinces = const [];
  List<FeaturedProvince> _featuredProvinces = const [];

  int _page = 1;
  int _totalCount = 0;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMap = true;
  bool _loadingMore = false;
  bool _showMap = true;
  bool _mapFocused = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollCtl.addListener(_onScroll);
    _loadMetadata();
    _loadFeedAndMap();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _activeCancelToken?.cancel();
    _searchCtl.dispose();
    _scrollCtl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore || _loading) return;
    if (_scrollCtl.position.pixels >=
        _scrollCtl.position.maxScrollExtent - 320) {
      _loadNextPage();
    }
  }

  Future<void> _loadMetadata() async {
    final repo = ref.read(consignmentRepositoryProvider);
    try {
      final results = await Future.wait([
        repo.getProvinces(),
        repo.getFeaturedProvinces(),
      ]);
      if (!mounted) return;
      setState(() {
        _provinces = results[0] as List<ProvinceItem>;
        _featuredProvinces = results[1] as List<FeaturedProvince>;
      });
    } catch (_) {
      // Non-blocking: feed and map still work without metadata.
    }
  }

  Future<void> _loadFeedAndMap() async {
    _activeCancelToken?.cancel('Superseded by newer search');
    final token = CancelToken();
    _activeCancelToken = token;
    final version = ++_requestVersion;

    setState(() {
      _loading = true;
      _loadingMap = true;
      _error = null;
      _page = 1;
    });

    final repo = ref.read(consignmentRepositoryProvider);
    try {
      final listFuture = repo.getPublicList(
        filter: _filter,
        page: 1,
        limit: 12,
        cancelToken: token,
      );
      final mapFuture = repo
          .getPublicMapMarkers(filter: _filter, limit: 100, cancelToken: token)
          .catchError((_) => <Consignment>[]);

      final listResult = await listFuture;
      if (!mounted || version != _requestVersion) return;
      setState(() {
        _items = listResult.items;
        _totalCount = listResult.total;
        _hasMore = listResult.hasMore;
        _loading = false;
      });

      final markers = await mapFuture;
      if (!mounted || version != _requestVersion) return;
      setState(() {
        _mapMarkers = markers.isNotEmpty
            ? markers
            : _items.where((e) => e.hasValidCoordinates).toList();
        _loadingMap = false;
      });
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) return;
      if (!mounted || version != _requestVersion) return;
      setState(() {
        _error = parseApiError(e);
        _loading = false;
        _loadingMap = false;
      });
    }
  }

  Future<void> _loadNextPage() async {
    setState(() => _loadingMore = true);
    try {
      final nextPage = _page + 1;
      final repo = ref.read(consignmentRepositoryProvider);
      final result =
          await repo.getPublicList(filter: _filter, page: nextPage, limit: 12);
      if (!mounted) return;
      setState(() {
        _page = nextPage;
        _items = [..._items, ...result.items];
        _hasMore = result.hasMore;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _applyFilter(PublicSearchFilter next) {
    setState(() => _filter = next);
    _loadFeedAndMap();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (_filter.search != value.trim()) {
        _applyFilter(_filter.copyWith(search: value.trim()));
      }
    });
  }

  Future<void> _openFilterSheet() async {
    final result = await showDeepFilterSheet(
      context,
      initialFilter: _filter,
      provinces: _provinces,
    );
    if (result != null) {
      _applyFilter(result);
    }
  }

  void _openPropertyDetail(Consignment item) {
    context.push(
      '/property/${Uri.encodeComponent(item.detailSlugOrId)}',
      extra: item,
    );
  }

  void _openFullscreenMap(List<Consignment> visibleMarkers) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullscreenMapScreen(
          properties: visibleMarkers,
          title: _filter.province != null
              ? 'Bản đồ ${_filter.province}'
              : 'Bản đồ ${ApiConfig.appName} (${visibleMarkers.length})',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final moderation = ref.watch(contentModerationProvider);
    final visibleItems =
        _items.where((c) => !moderation.isHidden(c)).toList();
    final visibleMarkers =
        _mapMarkers.where((c) => !moderation.isHidden(c)).toList();
    final filterCount = _filter.activeFilterCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([_loadMetadata(), _loadFeedAndMap()]);
          },
          color: AppColors.primary,
          child: CustomScrollView(
            controller: _scrollCtl,
            physics: _mapFocused
                ? const NeverScrollableScrollPhysics()
                : null,
            slivers: [
              // Brand header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const KhodatLogo(height: 26),
                            const SizedBox(height: 4),
                            Text(
                              ApiConfig.appSlogan,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          if (!_filter.isEmpty || _searchCtl.text.isNotEmpty) {
                            _searchCtl.clear();
                            _applyFilter(const PublicSearchFilter());
                          } else {
                            _loadFeedAndMap();
                          }
                          if (_scrollCtl.hasClients) {
                            _scrollCtl.animateTo(
                              0,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                            );
                          }
                        },
                        tooltip: 'Trang chủ',
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primarySoft,
                          foregroundColor: AppColors.primaryDark,
                        ),
                        icon: const Icon(Icons.home_rounded, size: 19),
                      ),
                      const SizedBox(width: 8),
                      if (authState.isAuthenticated)
                        GestureDetector(
                          onTap: () => context.go('/profile'),
                          child: CircleAvatar(
                            radius: 19,
                            backgroundColor: AppColors.primarySoft,
                            child: Text(
                              authState.user!.initials,
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                      else
                        OutlinedButton(
                          onPressed: () => context.push('/login'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            side: const BorderSide(color: AppColors.primary),
                          ),
                          child: const Text(
                            'Đăng nhập',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Search & Filter button
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _searchCtl,
                          builder: (_, value, __) => TextField(
                            controller: _searchCtl,
                            textInputAction: TextInputAction.search,
                            onChanged: _onSearchChanged,
                            onSubmitted: (v) => _applyFilter(
                              _filter.copyWith(search: v.trim()),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Tìm khu vực, mã tin, tên đường...',
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: AppColors.primary,
                              ),
                              suffixIcon: value.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                      ),
                                      onPressed: () {
                                        _searchCtl.clear();
                                        _applyFilter(
                                          _filter.copyWith(search: ''),
                                        );
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Material(
                            color: filterCount > 0
                                ? AppColors.primary
                                : AppColors.surface,
                            borderRadius: AppRadius.mdAll,
                            child: InkWell(
                              onTap: _openFilterSheet,
                              borderRadius: AppRadius.mdAll,
                              child: Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  borderRadius: AppRadius.mdAll,
                                  border: Border.all(
                                    color: filterCount > 0
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                ),
                                child: Icon(
                                  Icons.tune_rounded,
                                  color: filterCount > 0
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                          if (filterCount > 0)
                            Positioned(
                              top: -5,
                              right: -5,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.warning,
                                  borderRadius: AppRadius.pillAll,
                                  border: Border.all(
                                    color: AppColors.surface,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  '$filterCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Featured Provinces quick chips
              if (_featuredProvinces.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FeaturedProvincesStrip(
                      provinces: _featuredProvinces,
                      selectedProvince: _filter.province,
                      onSelectProvince: (p) => _applyFilter(
                        _filter.copyWith(
                          province: p,
                          clearProvince: p == null,
                          clearDistrict: true,
                        ),
                      ),
                    ),
                  ),
                ),

              // Active Filter chips
              if (filterCount > 0)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ActiveFiltersBar(
                      filter: _filter,
                      onUpdate: _applyFilter,
                    ),
                  ),
                ),

              // Interactive Map Section (website parity!)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 16),
                  child: Column(
                    children: [
                      SectionHeader(
                        title: 'Bản đồ bất động sản',
                        actionLabel: _showMap ? 'Thu gọn' : 'Hiện bản đồ',
                        onAction: () => setState(() {
                          _showMap = !_showMap;
                          if (!_showMap) _mapFocused = false;
                        }),
                      ),
                      if (_showMap) ...[
                        const SizedBox(height: 10),
                        PropertyMapWidget(
                          properties: visibleMarkers,
                          loading: _loadingMap,
                          height: 300,
                          onInteractionFocusChanged: (focused) {
                            if (_mapFocused != focused) {
                              setState(() => _mapFocused = focused);
                            }
                          },
                          onOpenFullscreen: () {
                            if (_mapFocused) {
                              setState(() => _mapFocused = false);
                            }
                            _openFullscreenMap(visibleMarkers);
                          },
                          onSelectPropertyDetail: _openPropertyDetail,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Listings Heading
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: SectionHeader(
                    title: _totalCount > 0
                        ? 'Danh sách bất động sản ($_totalCount)'
                        : 'Danh sách bất động sản',
                    actionLabel: 'Bộ lọc',
                    onAction: _openFilterSheet,
                  ),
                ),
              ),

              // Listings Feed
              if (_loading)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList.separated(
                    itemCount: 3,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (_, __) => const PropertyCardSkeleton(),
                  ),
                )
              else if (_error != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: StatePlaceholderView(
                    icon: Icons.wifi_off_rounded,
                    title: 'Không thể tải danh sách',
                    subtitle: _error!,
                    buttonLabel: 'Thử lại',
                    onButtonPressed: _loadFeedAndMap,
                  ),
                )
              else if (visibleItems.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: StatePlaceholderView(
                    icon: Icons.search_off_rounded,
                    title: 'Không có BĐS phù hợp',
                    subtitle:
                        'Thử mở rộng khu vực hoặc bỏ bớt tiêu chí bộ lọc.',
                    buttonLabel: 'Xóa bộ lọc',
                    onButtonPressed: () {
                      _searchCtl.clear();
                      _applyFilter(const PublicSearchFilter());
                    },
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  sliver: SliverList.separated(
                    itemCount: visibleItems.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final item = visibleItems[index];
                      return PropertyListingCard(
                        consignment: item,
                        onTap: () => _openPropertyDetail(item),
                      );
                    },
                  ),
                ),

              // Infinite scroll loader
              if (_loadingMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 2.5,
                      ),
                    ),
                  ),
                )
              else
                const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          ),
        ),
      ),
    );
  }
}
