import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../provider/trails_provider.dart';
import '../utils/player_color.dart';

/// Shows a coloured marker at each other player's latest trail position, so
/// rivals are easy to spot even when their trail is short.
class RemotePlayersLayer extends StatelessWidget {
  const RemotePlayersLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<TrailsProvider, int>(
      selector: (_, provider) => provider.version,
      builder: (context, _, _) {
        final trails = context.read<TrailsProvider>().otherTrails;
        if (trails.isEmpty) return const SizedBox.shrink();

        return MarkerLayer(
          markers: [
            for (final trail in trails)
              if (trail.points.isNotEmpty)
                Marker(
                  point: trail.points.last,
                  width: 22,
                  height: 22,
                  child: _PlayerDot(color: PlayerColor.fromHex(trail.colorHex)),
                ),
          ],
        );
      },
    );
  }
}

class _PlayerDot extends StatelessWidget {
  const _PlayerDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
    );
  }
}
