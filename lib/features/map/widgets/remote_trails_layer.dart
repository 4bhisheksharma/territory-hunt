import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../provider/trails_provider.dart';
import '../utils/player_color.dart';

/// Renders every other player's live trail as a coloured polyline.
///
/// Rebuilds only when remote trails change (via [TrailsProvider.version]),
/// keeping it off the per-frame map render path.
class RemoteTrailsLayer extends StatelessWidget {
  const RemoteTrailsLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<TrailsProvider, int>(
      selector: (_, provider) => provider.version,
      builder: (context, _, _) {
        final trails = context.read<TrailsProvider>().otherTrails;
        if (trails.isEmpty) return const SizedBox.shrink();

        return PolylineLayer(
          polylines: [
            for (final trail in trails)
              Polyline(
                points: trail.points,
                strokeWidth: 4,
                color: PlayerColor.fromHex(trail.colorHex)
                    .withValues(alpha: 0.75),
                borderStrokeWidth: 1,
                borderColor: Colors.white.withValues(alpha: 0.5),
              ),
          ],
        );
      },
    );
  }
}
