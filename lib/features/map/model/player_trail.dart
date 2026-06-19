import 'package:latlong2/latlong.dart';

/// An active, in-progress trail for a single player as stored under
/// `trails/<uid>` in the Realtime Database.
///
/// Schema (see feature.md section 6):
/// ```jsonc
/// "trails": {
///   "<uid>": {
///     "color": "#E53935",
///     "updatedAt": 1718600000000,
///     "points": [ { "lat": 27.7172, "lng": 85.3240 } ]
///   }
/// }
/// ```
class PlayerTrail {
  const PlayerTrail({
    required this.uid,
    required this.colorHex,
    required this.points,
    required this.updatedAt,
  });

  final String uid;
  final String colorHex;
  final List<LatLng> points;
  final int updatedAt;

  bool get isRenderable => points.length >= 2;

  /// Payload written to `trails/<uid>` (the uid is the node key, so it is
  /// intentionally omitted here).
  Map<String, Object?> toJson() {
    return {
      'color': colorHex,
      'updatedAt': updatedAt,
      'points': [
        for (final p in points) {'lat': p.latitude, 'lng': p.longitude},
      ],
    };
  }

  /// Parses a single `trails/<uid>` entry. Returns `null` for malformed nodes
  /// so a single bad record can't break the whole stream.
  static PlayerTrail? fromSnapshot(String uid, Object? raw) {
    if (raw is! Map) return null;

    final rawPoints = raw['points'];
    final points = <LatLng>[];
    if (rawPoints is List) {
      for (final entry in rawPoints) {
        if (entry is Map) {
          final lat = _toDouble(entry['lat']);
          final lng = _toDouble(entry['lng']);
          if (lat != null && lng != null) {
            points.add(LatLng(lat, lng));
          }
        }
      }
    }

    return PlayerTrail(
      uid: uid,
      colorHex: raw['color'] as String? ?? '#000000',
      points: points,
      updatedAt: _toInt(raw['updatedAt']) ?? 0,
    );
  }

  static double? _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
