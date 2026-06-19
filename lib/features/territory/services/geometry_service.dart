import 'package:clipper2/clipper2.dart';
import 'package:latlong2/latlong.dart';
import 'package:maps_toolkit/maps_toolkit.dart' as mt;

/// Geometry helpers for territory math: spherical area (maps_toolkit) and
/// planar boolean ops (clipper2) at gameplay scale.
class GeometryService {
  const GeometryService();

  static const FillRule _fillRule = FillRule.nonZero;
  static const int _clipPrecision = 6;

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

  /// Whether two polygons overlap (intersection non-empty or mutual containment).
  bool overlaps(List<LatLng> a, List<LatLng> b) {
    if (a.length < 3 || b.length < 3) return false;
    if (contains(a.first, b) || contains(b.first, a)) return true;
    final hit = Clipper.intersectD(
      subject: [_toPath(a)],
      clip: [_toPath(b)],
      fillRule: _fillRule,
      precision: _clipPrecision,
    );
    return hit.isNotEmpty && hit.first.length >= 3;
  }

  /// Union of two polygons; returns the largest resulting ring.
  List<LatLng> union(List<LatLng> a, List<LatLng> b) {
    if (a.length < 3) return List<LatLng>.of(b);
    if (b.length < 3) return List<LatLng>.of(a);
    final result = Clipper.unionD(
      subject: [_toPath(a)],
      clip: [_toPath(b)],
      fillRule: _fillRule,
      precision: _clipPrecision,
    );
    return _largestPath(result);
  }

  /// [subject] minus [clip]; returns the largest remaining ring (may be empty).
  List<LatLng> difference(List<LatLng> subject, List<LatLng> clip) {
    if (subject.length < 3) return const [];
    if (clip.length < 3) return List<LatLng>.of(subject);
    final result = Clipper.differenceD(
      subject: [_toPath(subject)],
      clip: [_toPath(clip)],
      fillRule: _fillRule,
      precision: _clipPrecision,
    );
    return _largestPath(result);
  }

  /// Detects whether the newest trail segment crosses an earlier segment and
  /// returns the enclosed sub-polygon if so.
  List<LatLng>? selfIntersectionLoop(List<LatLng> trail) {
    final n = trail.length;
    if (n < 4) return null;

    final a = trail[n - 2];
    final b = trail[n - 1];

    for (var i = 0; i < n - 3; i++) {
      final c = trail[i];
      final d = trail[i + 1];
      final hit = _segmentIntersection(a, b, c, d);
      if (hit == null) continue;

      final loop = <LatLng>[hit, ...trail.sublist(i + 1, n - 1)];
      if (loop.length >= 3) return loop;
    }
    return null;
  }

  PathD _toPath(List<LatLng> polygon) {
    return [
      for (final p in polygon) PointD(p.longitude, p.latitude),
    ];
  }

  List<LatLng> _largestPath(PathsD paths) {
    if (paths.isEmpty) return const [];
    PathD? best;
    var bestArea = 0.0;
    for (final path in paths) {
      if (path.length < 3) continue;
      final absArea = path.area.abs();
      if (absArea > bestArea) {
        bestArea = absArea;
        best = path;
      }
    }
    if (best == null) return const [];
    return [for (final p in best) LatLng(p.y, p.x)];
  }

  LatLng? _segmentIntersection(LatLng p1, LatLng p2, LatLng p3, LatLng p4) {
    final d1x = p2.longitude - p1.longitude;
    final d1y = p2.latitude - p1.latitude;
    final d2x = p4.longitude - p3.longitude;
    final d2y = p4.latitude - p3.latitude;

    final denom = d1x * d2y - d1y * d2x;
    if (denom.abs() < 1e-12) return null;

    final t = ((p3.longitude - p1.longitude) * d2y -
            (p3.latitude - p1.latitude) * d2x) /
        denom;
    final u = ((p3.longitude - p1.longitude) * d1y -
            (p3.latitude - p1.latitude) * d1x) /
        denom;

    const eps = 1e-9;
    if (t <= eps || t >= 1 - eps || u <= eps || u >= 1 - eps) return null;

    return LatLng(
      p1.latitude + t * d1y,
      p1.longitude + t * d1x,
    );
  }
}
