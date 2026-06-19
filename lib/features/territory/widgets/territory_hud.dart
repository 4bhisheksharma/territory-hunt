import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/core/widgets/user_avatar.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';
import 'package:territory_hunt/features/map/provider/map_provider.dart';
import 'package:territory_hunt/features/map/utils/player_color.dart';
import 'package:territory_hunt/features/profile/provider/players_provider.dart';
import 'package:territory_hunt/features/territory/model/territory.dart';
import 'package:territory_hunt/features/territory/provider/territory_provider.dart';

/// F9 HUD: owned area, recording indicator, and active player colour legend.
class TerritoryHud extends StatelessWidget {
  const TerritoryHud({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.select<AuthProvider, String?>((a) => a.user?.uid);
    final isRecording = context.select<MapProvider, bool>((m) => m.isRecording);
    final trailPoints = context.select<MapProvider, int>((m) => m.trailPointCount);

    return Selector<TerritoryProvider, int>(
      selector: (_, provider) => provider.version,
      builder: (context, _, __) {
        final territory = context.read<TerritoryProvider>();
        final players = context.read<PlayersProvider>();
        final area = territory.ownedAreaSqMeters(uid);
        final zones = territory.ownedCount(uid);
        final theme = Theme.of(context);

        final legendUids = <String>{
          for (final t in territory.territories) t.ownerId,
        };

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Card(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flag, size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      '${formatTerritoryArea(area)}  ·  $zones ${zones == 1 ? 'zone' : 'zones'}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isRecording ? Icons.fiber_manual_record : Icons.pause_circle,
                      size: 14,
                      color: isRecording ? Colors.redAccent : Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isRecording
                          ? (trailPoints >= 3
                              ? 'Round in progress ($trailPoints pts)'
                              : 'Recording trail')
                          : 'Paused',
                      style: theme.textTheme.labelLarge,
                    ),
                  ],
                ),
              ),
            ),
            if (legendUids.isNotEmpty) ...[
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    children: [
                      for (final playerUid in legendUids)
                        _LegendChip(
                          name: players.profileFor(playerUid)?.displayName ??
                              'Player',
                          colorHex: players.profileFor(playerUid)?.colorHex ??
                              PlayerColor.hexFromUid(playerUid),
                          photoUrl:
                              players.profileFor(playerUid)?.photoUrl,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

String formatTerritoryArea(double meters) {
  if (meters >= 1000000) {
    return '${(meters / 1000000).toStringAsFixed(2)} km²';
  }
  if (meters >= 10000) return '${(meters / 10000).toStringAsFixed(2)} ha';
  return '${meters.toStringAsFixed(0)} m²';
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.name,
    required this.colorHex,
    this.photoUrl,
  });

  final String name;
  final String colorHex;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final color = PlayerColor.fromHex(colorHex);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        UserAvatar(
          photoUrl: photoUrl,
          initials: _initials(name),
          color: color,
          radius: 10,
          showBorder: true,
        ),
        const SizedBox(width: 4),
        Text(name, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

/// Bottom sheet shown when a territory polygon is tapped.
void showTerritorySheet(BuildContext context, Territory territory) {
  final players = context.read<PlayersProvider>();
  final profile = players.profileFor(territory.ownerId);
  final name = profile?.displayName ?? 'Player';
  final color = PlayerColor.fromHex(territory.colorHex);

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UserAvatar(
              photoUrl: profile?.photoUrl,
              initials: _initials(name),
              color: color,
              radius: 32,
            ),
            const SizedBox(height: 12),
            Text(
              name,
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              formatTerritoryArea(territory.areaSqMeters),
              style: Theme.of(ctx).textTheme.titleMedium,
            ),
          ],
        ),
      );
    },
  );
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}
