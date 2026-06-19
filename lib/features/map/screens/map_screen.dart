import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/core/widgets/confirm_dialog.dart';
import 'package:territory_hunt/core/widgets/status_view.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';
import 'package:territory_hunt/features/map/provider/map_provider.dart';
import 'package:territory_hunt/features/map/utils/player_color.dart';
import 'package:territory_hunt/features/map/widgets/current_location_layer.dart';
import 'package:territory_hunt/features/map/widgets/debug_movement_panel.dart';
import 'package:territory_hunt/features/map/widgets/location_hud.dart';
import 'package:territory_hunt/features/map/widgets/permission_prompt.dart';
import 'package:territory_hunt/features/map/widgets/remote_players_layer.dart';
import 'package:territory_hunt/features/map/widgets/remote_trails_layer.dart';
import 'package:territory_hunt/features/map/widgets/trail_layer.dart';
import 'package:territory_hunt/features/territory/widgets/territory_hud.dart';
import 'package:territory_hunt/features/territory/widgets/territory_layer.dart';

/// Snapshot of the gates that decide which view to show, so the heavy map
/// subtree only rebuilds when one of these flips (not on every GPS tick).
typedef _MapGate = ({bool initializing, bool canTrack, bool hasFix});

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  late final MapProvider _mapProvider;

  bool _mapReady = false;
  bool _follow = true;
  LatLng? _lastCentered;

  @override
  void initState() {
    super.initState();
    _mapProvider = context.read<MapProvider>();
    _mapProvider.addListener(_onProviderUpdate);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mapProvider.initializeTracking();
    });
  }

  @override
  void dispose() {
    _mapProvider.removeListener(_onProviderUpdate);
    _mapController.dispose();
    super.dispose();
  }

  /// Camera follow runs off the provider listener, keeping camera moves out of
  /// the widget build path entirely.
  void _onProviderUpdate() {
    if (!_mapReady || !_follow) return;
    final position = _mapProvider.currentPosition;
    if (position == null || position == _lastCentered) return;
    _lastCentered = position;
    _mapController.move(position, _mapController.camera.zoom);
  }

  void _onMapReady() {
    _mapReady = true;
    _recenter();
  }

  void _recenter() {
    final position = _mapProvider.currentPosition;
    if (position == null || !_mapReady) return;
    _lastCentered = position;
    _mapController.move(position, _mapController.camera.zoom);
  }

  void _toggleFollow() {
    setState(() => _follow = !_follow);
    if (_follow) _recenter();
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

    await _mapProvider.stopTracking();
    if (!mounted) return;
    await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final trailColor = PlayerColor.fromUid(
      context.read<AuthProvider>().user?.uid,
    );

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
      body: Selector<MapProvider, _MapGate>(
        selector: (_, map) => (
          initializing: map.isInitializing,
          canTrack: map.canTrack,
          hasFix: map.currentPosition != null,
        ),
        builder: (context, gate, _) {
          if (gate.initializing) {
            return const LoadingView(message: 'Requesting location access...');
          }
          if (!gate.canTrack) {
            return Consumer<MapProvider>(
              builder: (_, map, _) => PermissionPrompt(map: map),
            );
          }
          if (!gate.hasFix) {
            return Stack(
              children: [
                const LoadingView(message: 'Waiting for GPS fix...'),
                if (kDebugMode)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 40,
                    child: Center(
                      child: TextButton.icon(
                        onPressed: context.read<MapProvider>().useDemoLocation,
                        icon: const Icon(Icons.place_outlined),
                        label: const Text('Use demo location'),
                      ),
                    ),
                  ),
              ],
            );
          }
          return _buildMap(trailColor);
        },
      ),
    );
  }

  Widget _buildMap(Color trailColor) {
    final initialCenter = _mapProvider.currentPosition!;

    return Stack(
      children: [
        _MapView(
          controller: _mapController,
          initialCenter: initialCenter,
          trailColor: trailColor,
          onMapReady: _onMapReady,
        ),
        Positioned(
          left: 16,
          right: 16,
          top: 12,
          child: SafeArea(
            bottom: false,
            child: const DebugMovementPanel(),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 168,
          child: Column(
            children: [
              FloatingActionButton.small(
                heroTag: 'follow',
                onPressed: _toggleFollow,
                tooltip: _follow ? 'Following' : 'Follow me',
                child: Icon(_follow ? Icons.gps_fixed : Icons.gps_not_fixed),
              ),
              const SizedBox(height: 10),
              FloatingActionButton.small(
                heroTag: 'recenter',
                onPressed: _recenter,
                tooltip: 'Recenter',
                child: const Icon(Icons.my_location),
              ),
            ],
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: TerritoryHud(),
                ),
                const SizedBox(height: 10),
                Consumer<MapProvider>(
                  builder: (_, map, _) => LocationHud(map: map),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The map itself. Built once when the map view is shown; the dynamic layers
/// inside subscribe to the provider independently for minimal rebuilds.
class _MapView extends StatelessWidget {
  const _MapView({
    required this.controller,
    required this.initialCenter,
    required this.trailColor,
    required this.onMapReady,
  });

  final MapController controller;
  final LatLng initialCenter;
  final Color trailColor;
  final VoidCallback onMapReady;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: initialCenter,
        initialZoom: 17,
        minZoom: 3,
        maxZoom: 19,
        onMapReady: onMapReady,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'app.abhishek.territoryhunt',
          maxNativeZoom: 19,
          // flutter_map's default NetworkTileProvider already caches tiles and
          // aborts obsolete requests, which keeps panning/zooming smooth.
          tileProvider: NetworkTileProvider(),
        ),
        const TerritoryLayer(),
        const RemoteTrailsLayer(),
        TrailLayer(color: trailColor),
        const RemotePlayersLayer(),
        const CurrentLocationLayer(),
      ],
    );
  }
}
