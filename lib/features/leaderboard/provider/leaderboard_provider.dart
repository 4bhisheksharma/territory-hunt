import 'package:flutter/foundation.dart';
import 'package:territory_hunt/features/profile/provider/players_provider.dart';
import 'package:territory_hunt/features/territory/provider/territory_provider.dart';

import '../model/leaderboard_entry.dart';

/// Ranks players by total owned area, derived from live territory data.
class LeaderboardProvider extends ChangeNotifier {
  List<LeaderboardEntry> _entries = const [];
  int _version = 0;

  List<LeaderboardEntry> get entries => _entries;
  int get version => _version;

  void sync({
    required TerritoryProvider territory,
    required PlayersProvider players,
  }) {
    final totals = <String, ({double area, int zones})>{};

    for (final t in territory.territories) {
      final current = totals[t.ownerId];
      totals[t.ownerId] = (
        area: (current?.area ?? 0) + t.areaSqMeters,
        zones: (current?.zones ?? 0) + 1,
      );
    }

    final rows = <LeaderboardEntry>[];
    totals.forEach((uid, stats) {
      final profile = players.profileFor(uid);
      rows.add(
        LeaderboardEntry(
          uid: uid,
          displayName: profile?.displayName ?? 'Player',
          photoUrl: profile?.photoUrl,
          colorHex: profile?.colorHex ?? '#000000',
          totalAreaSqMeters: stats.area,
          zoneCount: stats.zones,
        ),
      );
    });

    rows.sort((a, b) => b.totalAreaSqMeters.compareTo(a.totalAreaSqMeters));
    if (!_sameEntries(_entries, rows)) {
      _entries = rows;
      _version++;
      notifyListeners();
    }
  }

  bool _sameEntries(List<LeaderboardEntry> a, List<LeaderboardEntry> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final x = a[i];
      final y = b[i];
      if (x.uid != y.uid ||
          x.totalAreaSqMeters != y.totalAreaSqMeters ||
          x.zoneCount != y.zoneCount) {
        return false;
      }
    }
    return true;
  }
}
