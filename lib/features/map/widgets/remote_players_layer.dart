import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/features/map/provider/trails_provider.dart';
import 'package:territory_hunt/features/map/utils/player_color.dart';
import 'package:territory_hunt/features/map/widgets/avatar_heading_marker.dart';
import 'package:territory_hunt/features/profile/provider/players_provider.dart';

/// Avatar markers for remote players at their latest trail position.
class RemotePlayersLayer extends StatelessWidget {
  const RemotePlayersLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<TrailsProvider, int>(
      selector: (_, provider) => provider.version,
      builder: (context, _, __) {
        final trails = context.read<TrailsProvider>().otherTrails;
        if (trails.isEmpty) return const SizedBox.shrink();

        final players = context.read<PlayersProvider>();

        return MarkerLayer(
          markers: [
            for (final trail in trails)
              if (trail.points.isNotEmpty)
                Marker(
                  point: trail.points.last,
                  width: 40,
                  height: 40,
                  child: Builder(
                    builder: (context) {
                      final profile = players.profileFor(trail.uid);
                      final name = profile?.displayName ?? 'Player';
                      return AvatarHeadingMarker(
                        photoUrl: profile?.photoUrl,
                        initials: _initials(name),
                        color: PlayerColor.fromHex(trail.colorHex),
                        size: 38,
                      );
                    },
                  ),
                ),
          ],
        );
      },
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
