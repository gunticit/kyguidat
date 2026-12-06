import 'dart:math' as math;
import 'package:latlong2/latlong.dart';
import '../../../consignments/domain/consignment.dart';

/// Represents either a single property pin or a clustered group of properties.
class MapClusterNode {
  final LatLng center;
  final List<Consignment> items;

  const MapClusterNode({
    required this.center,
    required this.items,
  });

  bool get isCluster => items.length > 1;
  Consignment get single => items.first;
  int get count => items.length;
}

/// Fast zoom-aware spatial grid clusterer (mimics Leaflet maxClusterRadius ~50px).
List<MapClusterNode> buildMapClusters(
  List<Consignment> properties,
  double zoom,
) {
  final valid = properties.where((p) => p.hasValidCoordinates).toList();
  if (valid.isEmpty) return const [];

  // At high zoom levels show every individual marker cleanly.
  if (zoom >= 15.5 || valid.length <= 1) {
    return valid
        .map((p) => MapClusterNode(
              center: LatLng(p.latitude!, p.longitude!),
              items: [p],
            ))
        .toList();
  }

  // Approximate degree cell size corresponding to ~56 logical pixels.
  final degreesPerPixel = 360.0 / (256.0 * math.pow(2.0, zoom));
  final cellSize = degreesPerPixel * 56.0;

  final buckets = <String, List<Consignment>>{};
  for (final p in valid) {
    final gx = (p.longitude! / cellSize).floor();
    final gy = (p.latitude! / cellSize).floor();
    final key = '$gx:$gy';
    buckets.putIfAbsent(key, () => []).add(p);
  }

  return buckets.values.map((group) {
    double sumLat = 0;
    double sumLng = 0;
    for (final p in group) {
      sumLat += p.latitude!;
      sumLng += p.longitude!;
    }
    return MapClusterNode(
      center: LatLng(sumLat / group.length, sumLng / group.length),
      items: group,
    );
  }).toList();
}
