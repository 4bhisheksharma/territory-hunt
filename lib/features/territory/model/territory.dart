import 'package:latlong2/latlong.dart';

/// A completed, owned territory polygon stored under `territories/<id>` in the
/// Realtime Database (feature.md section 6).
///
/// ```jsonc
/// "territories": {
///   "<territoryId>": {
///     "ownerId": "<uid>",
///     "color": "#E53935",
///     "areaSqMeters": 4820.5,
///     "updatedAt": 1718600000000,
///     "polygon": [ { "lat": 27.7172, "lng": 85.3240 } ]
///   }
/// }
/// ```
class Territory {
  const Territory({
    required this.id,
    required this.ownerId,
    required this.colorHex,
    required this.areaSqMeters,
    required this.polygon,
    required this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String colorHex;
  final double areaSqMeters;
  final List<LatLng> polygon;
  final int updatedAt;

  bool get isRenderable => polygon.length >= 3;

  Territory copyWith({
    String? id,
    String? ownerId,
    String? colorHex,
    double? areaSqMeters,
    List<LatLng>? polygon,
    int? updatedAt,
  }) {
    return Territory(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      colorHex: colorHex ?? this.colorHex,
      areaSqMeters: areaSqMeters ?? this.areaSqMeters,
      polygon: polygon ?? this.polygon,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Payload written under `territories/<id>` (id is the node key, omitted).
  Map<String, Object?> toJson() {
    return {
      'ownerId': ownerId,
      'color': colorHex,
      'areaSqMeters': areaSqMeters,
      'updatedAt': updatedAt,
      'polygon': [
        for (final p in polygon) {'lat': p.latitude, 'lng': p.longitude},
      ],
    };
  }

  static Territory? fromSnapshot(String id, Object? raw) {
    if (raw is! Map) return null;

    final rawPolygon = raw['polygon'];
    final polygon = <LatLng>[];
    if (rawPolygon is List) {
      for (final entry in rawPolygon) {
        if (entry is Map) {
          final lat = _toDouble(entry['lat']);
          final lng = _toDouble(entry['lng']);
          if (lat != null && lng != null) polygon.add(LatLng(lat, lng));
        }
      }
    }

    final ownerId = raw['ownerId'] as String?;
    if (ownerId == null) return null;

    return Territory(
      id: id,
      ownerId: ownerId,
      colorHex: raw['color'] as String? ?? '#000000',
      areaSqMeters: _toDouble(raw['areaSqMeters']) ?? 0,
      polygon: polygon,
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
