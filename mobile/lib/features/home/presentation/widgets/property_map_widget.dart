import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../consignments/domain/consignment.dart';
import 'map_cluster_helper.dart';
import 'map_property_popup.dart';

/// Interactive Google-Maps-tile map with Emerald markers, memoized clustering,
/// degenerate-bounds crash guard, Road/Satellite toggle, and property preview popup.
class PropertyMapWidget extends StatefulWidget {
  final List<Consignment> properties;
  final void Function(Consignment property) onSelectPropertyDetail;
  final VoidCallback? onOpenFullscreen;
  final bool isFullscreen;
  final double height;
  final bool loading;
  final ValueChanged<bool>? onInteractionFocusChanged;

  const PropertyMapWidget({
    super.key,
    required this.properties,
    required this.onSelectPropertyDetail,
    this.onOpenFullscreen,
    this.isFullscreen = false,
    this.height = 320,
    this.loading = false,
    this.onInteractionFocusChanged,
  });

  @override
  State<PropertyMapWidget> createState() => _PropertyMapWidgetState();
}

class _PropertyMapWidgetState extends State<PropertyMapWidget> {
  static const _defaultCenter = LatLng(11.3, 107.2);
  static const _defaultZoom = 7.0;

  final MapController _mapController = MapController();
  bool _satelliteMode = false;
  double _currentZoom = _defaultZoom;
  Consignment? _selectedProperty;
  bool _mapReady = false;
  bool _isMapFocused = false;

  bool get _isInteractive => widget.isFullscreen || _isMapFocused;

  void _setMapFocused(bool focused) {
    if (widget.isFullscreen || _isMapFocused == focused) return;
    setState(() => _isMapFocused = focused);
    widget.onInteractionFocusChanged?.call(focused);
  }

  // Memoized cluster state to avoid recomputing on popup/layer toggles.
  List<Consignment> _validProperties = const [];
  List<MapClusterNode> _cachedClusters = const [];
  int _lastZoomBucket = -1;

  @override
  void initState() {
    super.initState();
    _rebuildClusters(force: true);
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PropertyMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.properties != widget.properties) {
      if (_selectedProperty != null &&
          !widget.properties.any((p) => p.id == _selectedProperty!.id)) {
        _selectedProperty = null;
      }
      _rebuildClusters(force: true);
      if (_mapReady) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _fitAllMarkers());
      }
    }
  }

  void _rebuildClusters({bool force = false}) {
    final zoomBucket = (_currentZoom * 2).round();
    if (!force && zoomBucket == _lastZoomBucket) return;
    _lastZoomBucket = zoomBucket;
    _validProperties =
        widget.properties.where((p) => p.hasValidCoordinates).toList();
    _cachedClusters = buildMapClusters(_validProperties, _currentZoom);
  }

  void _fitAllMarkers() {
    if (!mounted || !_mapReady) return;
    if (_validProperties.isEmpty) {
      _mapController.move(_defaultCenter, _defaultZoom);
      return;
    }
    if (_validProperties.length == 1) {
      final only = _validProperties.first;
      _mapController.move(LatLng(only.latitude!, only.longitude!), 14.5);
      return;
    }

    final points =
        _validProperties.map((p) => LatLng(p.latitude!, p.longitude!)).toList();
    final bounds = LatLngBounds.fromPoints(points);

    // Guard against degenerate zero-area bounds (e.g., multiple plots at identical coords).
    final isDegenerate =
        (bounds.north - bounds.south).abs() < 1e-6 &&
            (bounds.east - bounds.west).abs() < 1e-6;
    if (isDegenerate) {
      _mapController.move(points.first, 15.0);
      return;
    }

    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(46),
        maxZoom: 15,
      ),
    );
  }

  void _handleClusterTap(MapClusterNode node) {
    final points =
        node.items.map((p) => LatLng(p.latitude!, p.longitude!)).toList();
    final bounds = LatLngBounds.fromPoints(points);
    final isDegenerate =
        (bounds.north - bounds.south).abs() < 1e-6 &&
            (bounds.east - bounds.west).abs() < 1e-6;

    if (isDegenerate) {
      _mapController.move(node.center, (_currentZoom + 2).clamp(4, 19));
      setState(() => _selectedProperty = node.items.first);
      return;
    }
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(56),
        maxZoom: 17,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mapView = ClipRRect(
      borderRadius: widget.isFullscreen ? BorderRadius.zero : AppRadius.lgAll,
      child: Stack(
        children: [
          IgnorePointer(
            ignoring: !_isInteractive,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _defaultCenter,
                initialZoom: _defaultZoom,
                minZoom: 4,
                maxZoom: 20,
                interactionOptions: InteractionOptions(
                  flags: _isInteractive
                      ? InteractiveFlag.all
                      : InteractiveFlag.none,
                ),
                onMapReady: () {
                  _mapReady = true;
                  _fitAllMarkers();
                },
                onPositionChanged: (camera, _) {
                  final nextZoom = camera.zoom;
                  if ((nextZoom - _currentZoom).abs() >= 0.4) {
                    setState(() {
                      _currentZoom = nextZoom;
                      _rebuildClusters();
                    });
                  }
                },
                onTap: (_, __) {
                  if (_selectedProperty != null) {
                    setState(() => _selectedProperty = null);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: _satelliteMode
                      ? 'https://mt{s}.google.com/vt/lyrs=y&x={x}&y={y}&z={z}'
                      : 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                  subdomains: const ['0', '1', '2', '3'],
                  userAgentPackageName: 'com.khodat.app',
                  maxZoom: 20,
                ),
                MarkerLayer(
                  markers: _cachedClusters.map((node) {
                    if (node.isCluster) {
                      return Marker(
                        point: node.center,
                        width: 44,
                        height: 44,
                        child: GestureDetector(
                          onTap: () => _handleClusterTap(node),
                          child: _ClusterMarkerBadge(count: node.count),
                        ),
                      );
                    }
                    final prop = node.single;
                    final isSelected = _selectedProperty?.id == prop.id;
                    return Marker(
                      point: node.center,
                      width: isSelected ? 34 : 26,
                      height: isSelected ? 34 : 26,
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _selectedProperty = prop);
                          _mapController.move(
                            node.center,
                            _currentZoom < 12 ? 13 : _currentZoom,
                          );
                        },
                        child: _GreenPinMarker(selected: isSelected),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          if (!_isInteractive)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => _setMapFocused(true),
              ),
            ),

          Positioned(
            top: 10,
            left: 10,
            child: Row(
              children: [
                if (!widget.isFullscreen && widget.onOpenFullscreen != null) ...[
                  _MapOverlayButton(
                    icon: Icons.fullscreen_rounded,
                    tooltip: 'Xem toàn màn hình',
                    onTap: widget.onOpenFullscreen!,
                  ),
                  const SizedBox(width: 8),
                ],
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.94),
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppColors.softShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.loading
                            ? 'Đang tải...'
                            : '${_validProperties.length} vị trí',
                        style: const TextStyle(
                          fontSize: 12,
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

          Positioned(
            top: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.94),
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.softShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LayerChip(
                    label: 'Bản đồ',
                    selected: !_satelliteMode,
                    onTap: () => setState(() => _satelliteMode = false),
                  ),
                  _LayerChip(
                    label: 'Vệ tinh',
                    selected: _satelliteMode,
                    onTap: () => setState(() => _satelliteMode = true),
                  ),
                ],
              ),
            ),
          ),

          Positioned(
            right: 10,
            top: 56,
            child: Column(
              children: [
                _MapOverlayButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Phóng to',
                  onTap: () {
                    _setMapFocused(true);
                    _mapController.move(
                      _mapController.camera.center,
                      (_mapController.camera.zoom + 1.5).clamp(4, 20),
                    );
                  },
                ),
                const SizedBox(height: 6),
                _MapOverlayButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Thu nhỏ',
                  onTap: () {
                    _setMapFocused(true);
                    _mapController.move(
                      _mapController.camera.center,
                      (_mapController.camera.zoom - 1.5).clamp(4, 20),
                    );
                  },
                ),
                const SizedBox(height: 6),
                _MapOverlayButton(
                  icon: Icons.center_focus_strong_rounded,
                  tooltip: 'Xem tất cả vị trí',
                  onTap: () {
                    _setMapFocused(true);
                    _fitAllMarkers();
                  },
                ),
              ],
            ),
          ),

          if (!widget.isFullscreen && !_isMapFocused && _selectedProperty == null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: Center(
                child: GestureDetector(
                  onTap: () => _setMapFocused(true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.textPrimary.withValues(alpha: 0.78),
                      borderRadius: AppRadius.pillAll,
                      boxShadow: AppColors.softShadow,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.touch_app_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Chạm để tương tác bản đồ',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          if (!widget.isFullscreen && _isMapFocused)
            Positioned(
              top: 52,
              left: 10,
              child: Tooltip(
                message: 'Khóa bản đồ để cuộn trang',
                child: GestureDetector(
                  onTap: () => _setMapFocused(false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: AppRadius.pillAll,
                      boxShadow: AppColors.softShadow,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Xong',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          if (_selectedProperty != null)
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: MapPropertyPopup(
                property: _selectedProperty!,
                onClose: () => setState(() => _selectedProperty = null),
                onViewDetail: () =>
                    widget.onSelectPropertyDetail(_selectedProperty!),
              ),
            ),
        ],
      ),
    );

    if (widget.isFullscreen) return mapView;

    return TapRegion(
      onTapOutside: (_) => _setMapFocused(false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: AppRadius.lgAll,
          border: Border.all(
            color: _isMapFocused ? AppColors.primary : AppColors.border,
            width: _isMapFocused ? 2 : 1,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: mapView,
      ),
    );
  }
}

class _GreenPinMarker extends StatelessWidget {
  final bool selected;
  const _GreenPinMarker({required this.selected});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF047857) : const Color(0xFF22C55E),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: selected ? 3 : 2.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF16A34A)
                .withValues(alpha: selected ? 0.55 : 0.35),
            blurRadius: selected ? 10 : 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: selected
          ? const Icon(Icons.home_rounded, color: Colors.white, size: 14)
          : null,
    );
  }
}

class _ClusterMarkerBadge extends StatelessWidget {
  final int count;
  const _ClusterMarkerBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF22C55E).withValues(alpha: 0.28),
        shape: BoxShape.circle,
      ),
      padding: const EdgeInsets.all(5),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF16A34A),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          '$count',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _LayerChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LayerChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: AppRadius.smAll,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _MapOverlayButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _MapOverlayButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: AppRadius.smAll,
        elevation: 1,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.smAll,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: AppRadius.smAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: 19, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}
