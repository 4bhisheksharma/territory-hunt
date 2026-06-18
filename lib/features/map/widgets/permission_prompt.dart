import 'package:flutter/material.dart';
import 'package:territory_hunt/core/widgets/status_view.dart';

import '../model/location_permission_state.dart';
import '../provider/map_provider.dart';

/// Shown when location access is unavailable; offers context-aware actions.
class PermissionPrompt extends StatelessWidget {
  const PermissionPrompt({super.key, required this.map});

  final MapProvider map;

  @override
  Widget build(BuildContext context) {
    final state = map.permissionState;
    final isServiceDisabled =
        state == LocationPermissionState.serviceDisabled;
    final isDeniedForever = state == LocationPermissionState.deniedForever;

    Widget? secondaryAction;
    if (isServiceDisabled) {
      secondaryAction = OutlinedButton.icon(
        onPressed: map.openLocationSettings,
        icon: const Icon(Icons.settings_outlined),
        label: const Text('Open location settings'),
      );
    } else if (isDeniedForever) {
      secondaryAction = OutlinedButton.icon(
        onPressed: map.openAppSettings,
        icon: const Icon(Icons.settings_outlined),
        label: const Text('Open app settings'),
      );
    }

    return MessageView(
      icon: Icons.location_off_outlined,
      iconColor: Theme.of(context).colorScheme.error,
      message: map.error ?? state.message,
      primaryAction: FilledButton.icon(
        onPressed: map.retryPermissionRequest,
        icon: const Icon(Icons.refresh),
        label: const Text('Enable location'),
      ),
      secondaryAction: secondaryAction,
    );
  }
}
