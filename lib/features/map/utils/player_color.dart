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
    final hash = uid.codeUnits.fold<int>(
      7,
      (acc, code) => (acc * 31 + code) & 0x7fffffff,
    );
    return palette[hash % palette.length];
  }
}
