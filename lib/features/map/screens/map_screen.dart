import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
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
import 'package:territory_hunt/features/territory/provider/territory_provider.dart';
import 'package:territory_hunt/features/territory/widgets/territory_hud.dart';
import 'package:territory_hunt/features/territory/widgets/territory_layer.dart';

typedef _MapGate = ({bool initializing, bool canTrack, bool hasFix});

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  late final MapProvider _mapProvider;

  bool _mapReady = false;
  bool _follow = true;
  LatLng? _lastCentered;
  AnimationController? _cameraController;
  LatLngTween? _cameraTween;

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
    _cameraController?.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onProviderUpdate() {
    if (!_mapReady || !_follow) return;
    final position = _mapProvider.currentPosition;
    if (position == null || position == _lastCentered) return;

    final from = _lastCentered ?? position;
    _lastCentered = position;

    _cameraTween = LatLngTween(begin: from, end: position);
    _cameraController?.dispose();
    _cameraController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )..addListener(() {
        final point = _cameraTween!.transform(_cameraController!.value);
        _mapController.move(point, _mapController.camera.zoom);
      });
    _cameraController!.forward();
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

  void _onMapTap(TapPosition _, LatLng point) {
    final territory = context.read<TerritoryProvider>().territoryAt(point);
    if (territory != null) showTerritorySheet(context, territory);
  }

  @override
  Widget build(BuildContext context) {
    final trailColor = PlayerColor.fromUid(
      context.read<AuthProvider>().user?.uid,
    );

    return Scaffold(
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
          onTap: _onMapTap,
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

class _MapView extends StatelessWidget {
  const _MapView({
    required this.controller,
    required this.initialCenter,
    required this.trailColor,
    required this.onMapReady,
    required this.onTap,
  });

  final MapController controller;
  final LatLng initialCenter;
  final Color trailColor;
  final VoidCallback onMapReady;
  final void Function(TapPosition, LatLng) onTap;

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
        onTap: onTap,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'app.abhishek.territoryhunt',
          maxNativeZoom: 19,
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
