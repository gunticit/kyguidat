import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../consignments/domain/consignment.dart';
import 'widgets/property_map_widget.dart';

/// Fullscreen interactive property map screen (parity with Leaflet Fullscreen on khodat.com).
class FullscreenMapScreen extends StatelessWidget {
  final List<Consignment> properties;
  final String title;

  const FullscreenMapScreen({
    super.key,
    required this.properties,
    this.title = 'Bản đồ bất động sản',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: PropertyMapWidget(
        properties: properties,
        isFullscreen: true,
        onSelectPropertyDetail: (property) {
          context.push(
            '/property/${Uri.encodeComponent(property.detailSlugOrId)}',
            extra: property,
          );
        },
      ),
    );
  }
}
