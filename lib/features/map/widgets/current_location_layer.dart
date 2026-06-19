import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';
import 'package:territory_hunt/features/map/provider/map_provider.dart';
import 'package:territory_hunt/features/map/utils/player_color.dart';
import 'package:territory_hunt/features/map/widgets/animated_lat_lng_marker.dart';
import 'package:territory_hunt/features/map/widgets/avatar_heading_marker.dart';
import 'package:territory_hunt/features/profile/provider/players_provider.dart';

/// Renders the local player as an avatar marker with smooth movement.
class CurrentLocationLayer extends StatelessWidget {
  const CurrentLocationLayer({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().user?.uid;

    return Selector<MapProvider, ({LatLng? pos, double? heading})>(
      selector: (_, map) => (
        pos: map.currentPosition,
        heading: map.headingDegrees,
      ),
      builder: (context, data, _) {
        final position = data.pos;
        if (position == null) return const SizedBox.shrink();

        final profile = context.read<PlayersProvider>().profileFor(uid);
        final name = profile?.displayName ?? 'You';
        final color = PlayerColor.fromUid(uid);

        return SmoothMarker(
          target: position,
          width: 48,
          height: 48,
          child: AvatarHeadingMarker(
            photoUrl: profile?.photoUrl,
            initials: _initials(name),
            color: color,
            headingDegrees: data.heading,
          ),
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
