import 'package:flutter/foundation.dart';
import 'package:territory_hunt/features/profile/model/player_profile.dart';

/// One row on the leaderboard, derived from territories + player profiles.
@immutable
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.displayName,
    this.photoUrl,
    required this.colorHex,
    required this.totalAreaSqMeters,
    required this.zoneCount,
  });

  final String uid;
  final String displayName;
  final String? photoUrl;
  final String colorHex;
  final double totalAreaSqMeters;
  final int zoneCount;

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory LeaderboardEntry.fromProfile(PlayerProfile profile, {
    required double totalAreaSqMeters,
    required int zoneCount,
  }) {
    return LeaderboardEntry(
      uid: profile.uid,
      displayName: profile.displayName,
      photoUrl: profile.photoUrl,
      colorHex: profile.colorHex,
      totalAreaSqMeters: totalAreaSqMeters,
      zoneCount: zoneCount,
    );
  }
}
