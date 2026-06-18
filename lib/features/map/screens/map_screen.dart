import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/core/widgets/confirm_dialog.dart';
import 'package:territory_hunt/core/widgets/status_view.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';
import 'package:territory_hunt/features/map/provider/map_provider.dart';
import 'package:territory_hunt/features/map/widgets/location_hud.dart';
import 'package:territory_hunt/features/map/widgets/permission_prompt.dart';
import 'package:territory_hunt/features/map/widgets/user_location_marker.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  bool _didAutoCenter = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MapProvider>().initializeTracking();
    });
  }

  void _centerOnUser(LatLng position) {
    _mapController.move(position, _mapController.camera.zoom);
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Sign out',
      message:
          'You will stop tracking and need to sign in again to continue your hunt.',
      confirmLabel: 'Sign out',
      isDestructive: true,
      icon: Icons.logout,
    );

    if (!confirmed || !mounted) return;

    await context.read<MapProvider>().stopTracking();
    if (!mounted) return;
    await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final map = context.watch<MapProvider>();

    if (map.currentPosition != null && !_didAutoCenter) {
      _didAutoCenter = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _centerOnUser(map.currentPosition!);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Territory Hunt'),
        actions: [
          IconButton(
            onPressed: _confirmSignOut,
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _buildBody(map),
    );
  }

  Widget _buildBody(MapProvider map) {
    if (map.isInitializing) {
      return const LoadingView(message: 'Requesting location access...');
    }

    if (!map.canTrack) {
      return PermissionPrompt(map: map);
    }

    final position = map.currentPosition;
    if (position == null) {
      return const LoadingView(message: 'Waiting for GPS fix...');
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: position,
            initialZoom: 17,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'app.abhishek.territoryhunt',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: position,
                  width: 40,
                  height: 40,
                  child: const UserLocationMarker(),
                ),
              ],
            ),
          ],
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: SafeArea(
            top: false,
            child: LocationHud(map: map),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 132,
          child: FloatingActionButton.small(
            heroTag: 'recenter',
            onPressed: () => _centerOnUser(position),
            tooltip: 'Recenter',
            child: const Icon(Icons.my_location),
          ),
        ),
      ],
    );
  }
}
