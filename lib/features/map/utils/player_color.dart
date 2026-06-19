import 'package:flutter/material.dart';

/// Maps a player id to a stable, distinct colour.
///
/// Used for trails and territories so a player keeps the same colour across
/// sessions until colours are persisted in the database (see feature.md F1/F4).
class PlayerColor {
  PlayerColor._();

  static const List<Color> palette = <Color>[
    Color(0xFFE53935), // red
    Color(0xFF8E24AA), // purple
    Color(0xFF3949AB), // indigo
    Color(0xFF1E88E5), // blue
    Color(0xFF00897B), // teal
    Color(0xFF43A047), // green
    Color(0xFFFB8C00), // orange
    Color(0xFFD81B60), // pink
  ];

  static Color fromUid(String? uid) {
    if (uid == null || uid.isEmpty) return palette.first;
    return palette[_hash(uid) % palette.length];
  }

  /// Stable `#RRGGBB` hex for a player, suitable for storing in the database.
  static String hexFromUid(String? uid) => toHex(fromUid(uid));

  static String toHex(Color color) {
    final argb = color.toARGB32();
    final rgb = argb & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// Parses `#RRGGBB`/`#AARRGGBB`; falls back to [palette] first on bad input.
  static Color fromHex(String? hex) {
    if (hex == null) return palette.first;
    var value = hex.replaceFirst('#', '').trim();
    if (value.length == 6) value = 'FF$value';
    final parsed = int.tryParse(value, radix: 16);
    return parsed == null ? palette.first : Color(parsed);
  }

  static int _hash(String input) => input.codeUnits.fold<int>(
        7,
        (acc, code) => (acc * 31 + code) & 0x7fffffff,
      );
}
