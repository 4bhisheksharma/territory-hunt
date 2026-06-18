import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';
import 'package:territory_hunt/features/map/model/location_permission_state.dart';
import 'package:territory_hunt/features/map/provider/map_provider.dart';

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

  @override
  Widget build(BuildContext context) {
    final map = context.watch<MapProvider>();
    final theme = Theme.of(context);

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
          if (map.currentPosition != null)
            IconButton(
              onPressed: () => _centerOnUser(map.currentPosition!),
              icon: const Icon(Icons.my_location),
              tooltip: 'Recenter',
            ),
          IconButton(
            onPressed: context.read<AuthProvider>().signOut,
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          ),
        ],
      ),
      body: _buildBody(context, map, theme),
    );
  }

  Widget _buildBody(BuildContext context, MapProvider map, ThemeData theme) {
    if (map.isInitializing) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Requesting location access...'),
          ],
        ),
      );
    }

    if (!map.canTrack) {
      return _PermissionPrompt(map: map);
    }

    final position = map.currentPosition;
    if (position == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Waiting for GPS fix...'),
          ],
        ),
      );
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: position,
            initialZoom: 17,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all,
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
                  width: 48,
                  height: 48,
                  child: Icon(
                    Icons.navigation,
                    color: theme.colorScheme.primary,
                    size: 36,
                  ),
                ),
              ],
            ),
          ],
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: _LocationHud(map: map),
        ),
      ],
    );
  }
}

class _PermissionPrompt extends StatelessWidget {
  const _PermissionPrompt({required this.map});

  final MapProvider map;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isServiceDisabled =
        map.permissionState == LocationPermissionState.serviceDisabled;
    final isDeniedForever =
        map.permissionState == LocationPermissionState.deniedForever;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.location_off, size: 64, color: theme.colorScheme.error),
          const SizedBox(height: 24),
          Text(
            map.error ?? map.permissionState.message,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: map.retryPermissionRequest,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
          const SizedBox(height: 12),
          if (isServiceDisabled)
            OutlinedButton.icon(
              onPressed: map.openLocationSettings,
              icon: const Icon(Icons.settings),
              label: const Text('Open location settings'),
            ),
          if (isDeniedForever)
            OutlinedButton.icon(
              onPressed: map.openAppSettings,
              icon: const Icon(Icons.settings),
              label: const Text('Open app settings'),
            ),
        ],
      ),
    );
  }
}

class _LocationHud extends StatelessWidget {
  const _LocationHud({required this.map});

  final MapProvider map;

  @override
  Widget build(BuildContext context) {
    final position = map.currentPosition!;
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  map.isTracking ? Icons.gps_fixed : Icons.gps_off,
                  size: 18,
                  color: map.isTracking
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Text(
                  map.isTracking ? 'Tracking active' : 'Not tracking',
                  style: theme.textTheme.labelLarge,
                ),
                const Spacer(),
                Text(
                  map.permissionState == LocationPermissionState.always
                      ? 'Background'
                      : 'While in use',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${position.latitude.toStringAsFixed(6)}, '
              '${position.longitude.toStringAsFixed(6)}',
              style: theme.textTheme.bodySmall,
            ),
            if (map.accuracyMeters != null) ...[
              const SizedBox(height: 4),
              Text(
                'Accuracy: ${map.accuracyMeters!.toStringAsFixed(1)} m',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
