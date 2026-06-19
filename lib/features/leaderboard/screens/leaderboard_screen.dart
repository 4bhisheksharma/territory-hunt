import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/core/widgets/user_avatar.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';
import 'package:territory_hunt/features/leaderboard/provider/leaderboard_provider.dart';
import 'package:territory_hunt/features/map/utils/player_color.dart';

/// Ranked list of players by total owned area (F8).
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.select<AuthProvider, String?>((a) => a.user?.uid);

    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: Selector<LeaderboardProvider, int>(
        selector: (_, p) => p.version,
        builder: (context, _, __) {
          final entries = context.read<LeaderboardProvider>().entries;
          if (entries.isEmpty) {
            return const Center(
              child: Text('No territories yet.\nClose a loop on the map!'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: entries.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final isMe = entry.uid == uid;
              final rank = index + 1;

              return ListTile(
                tileColor: isMe
                    ? Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.35)
                    : null,
                leading: SizedBox(
                  width: 48,
                  child: Text(
                    '#$rank',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: _medalColor(rank),
                        ),
                  ),
                ),
                title: Row(
                  children: [
                    UserAvatar(
                      photoUrl: entry.photoUrl,
                      initials: entry.initials,
                      color: PlayerColor.fromHex(entry.colorHex),
                      radius: 18,
                      showBorder: true,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        entry.displayName,
                        style: TextStyle(
                          fontWeight: isMe ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  '${_formatArea(entry.totalAreaSqMeters)} · ${entry.zoneCount} ${entry.zoneCount == 1 ? 'zone' : 'zones'}',
                ),
              );
            },
          );
        },
      ),
    );
  }

  static Color? _medalColor(int rank) {
    return switch (rank) {
      1 => const Color(0xFFFFD700),
      2 => const Color(0xFFC0C0C0),
      3 => const Color(0xFFCD7F32),
      _ => null,
    };
  }

  static String _formatArea(double meters) {
    if (meters >= 1000000) {
      return '${(meters / 1000000).toStringAsFixed(2)} km²';
    }
    if (meters >= 10000) return '${(meters / 10000).toStringAsFixed(2)} ha';
    return '${meters.toStringAsFixed(0)} m²';
  }
}
