import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/features/map/utils/player_color.dart';

import '../provider/territory_provider.dart';

/// Renders every player's territory as a filled, semi-transparent polygon.
///
/// Rebuilds only when territories change (via [TerritoryProvider.version]).
class TerritoryLayer extends StatelessWidget {
  const TerritoryLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<TerritoryProvider, int>(
      selector: (_, provider) => provider.version,
      builder: (context, _, _) {
        final territories = context.read<TerritoryProvider>().territories;
        if (territories.isEmpty) return const SizedBox.shrink();

        return PolygonLayer(
          polygons: [
            for (final territory in territories)
              Polygon(
                points: territory.polygon,
                color: PlayerColor.fromHex(territory.colorHex)
                    .withValues(alpha: 0.28),
                borderColor: PlayerColor.fromHex(territory.colorHex),
                borderStrokeWidth: 2.5,
              ),
          ],
        );
      },
    );
  }
}
