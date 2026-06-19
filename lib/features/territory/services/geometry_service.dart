import 'package:latlong2/latlong.dart';
import 'package:maps_toolkit/maps_toolkit.dart' as mt;

/// Geometry helpers for territory math, bridging `latlong2` (used by the map)
/// and `maps_toolkit` (spherical area). See feature.md section 7.
class GeometryService {
  const GeometryService();

  /// Area enclosed by [polygon] in square metres (0 for degenerate shapes).
  double areaSqMeters(List<LatLng> polygon) {
    if (polygon.length < 3) return 0;
    final points = [
      for (final p in polygon) mt.LatLng(p.latitude, p.longitude),
    ];
    return mt.SphericalUtil.computeArea(points).toDouble();
  }

  /// Whether [point] lies inside [polygon].
  bool contains(LatLng point, List<LatLng> polygon) {
    if (polygon.length < 3) return false;
    return mt.PolygonUtil.containsLocation(
      mt.LatLng(point.latitude, point.longitude),
      [for (final p in polygon) mt.LatLng(p.latitude, p.longitude)],
      false,
    );
  }
}
