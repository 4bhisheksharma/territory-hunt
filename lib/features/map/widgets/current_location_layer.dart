import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../provider/map_provider.dart';
import 'user_location_marker.dart';

/// Renders the current-location marker. Rebuilds only when the position
/// changes, keeping the rest of the map static.
class CurrentLocationLayer extends StatelessWidget {
  const CurrentLocationLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return Selector<MapProvider, LatLng?>(
      selector: (_, map) => map.currentPosition,
      builder: (context, position, _) {
        if (position == null) return const SizedBox.shrink();

        return MarkerLayer(
          markers: [
            Marker(
              point: position,
              width: 40,
              height: 40,
              child: const UserLocationMarker(),
            ),
          ],
        );
      },
    );
  }
}
