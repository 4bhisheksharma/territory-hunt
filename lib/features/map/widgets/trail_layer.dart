import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../provider/map_provider.dart';

/// Renders the active trail polyline. Rebuilds only when the trail changes
/// (tracked via [MapProvider.trailVersion]), not on every map frame.
class TrailLayer extends StatelessWidget {
  const TrailLayer({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Selector<MapProvider, int>(
      selector: (_, map) => map.trailVersion,
      builder: (context, _, _) {
        final points = context.read<MapProvider>().trail;
        if (points.length < 2) return const SizedBox.shrink();

        return PolylineLayer(
          polylines: [
            Polyline(
              points: points.toList(growable: false),
              strokeWidth: 5,
              color: color,
              borderStrokeWidth: 1.5,
              borderColor: Colors.white.withValues(alpha: 0.85),
            ),
          ],
        );
      },
    );
  }
}
