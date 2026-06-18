import 'package:flutter/material.dart';

import '../model/location_permission_state.dart';
import '../provider/map_provider.dart';

/// Compact status card: live tracking state, coordinates, and trail controls.
class LocationHud extends StatelessWidget {
  const LocationHud({super.key, required this.map});

  final MapProvider map;

  @override
  Widget build(BuildContext context) {
    final position = map.currentPosition;
    if (position == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isBackground = map.permissionState == LocationPermissionState.always;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _StatusDot(active: map.isTracking),
                const SizedBox(width: 8),
                Text(
                  map.isTracking ? 'Tracking active' : 'Paused',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                _Chip(label: isBackground ? 'Background' : 'In use'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Metric(
                    label: 'Latitude',
                    value: position.latitude.toStringAsFixed(5),
                  ),
                ),
                Expanded(
                  child: _Metric(
                    label: 'Longitude',
                    value: position.longitude.toStringAsFixed(5),
                  ),
                ),
                if (map.accuracyMeters != null)
                  Expanded(
                    child: _Metric(
                      label: 'Accuracy',
                      value: '${map.accuracyMeters!.toStringAsFixed(0)} m',
                    ),
                  ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _Metric(
                    label: 'Trail',
                    value: _formatDistance(map.trailDistanceMeters),
                  ),
                ),
                Expanded(
                  child: _Metric(
                    label: 'Points',
                    value: '${map.trailPointCount}',
                  ),
                ),
                _TrailActions(map: map),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(2)} km';
    }
    return '${meters.toStringAsFixed(0)} m';
  }
}

class _TrailActions extends StatelessWidget {
  const _TrailActions({required this.map});

  final MapProvider map;

  @override
  Widget build(BuildContext context) {
    final recording = map.isRecording;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          onPressed: map.toggleRecording,
          icon: Icon(recording ? Icons.pause : Icons.play_arrow),
          tooltip: recording ? 'Pause trail' : 'Resume trail',
          visualDensity: VisualDensity.compact,
        ),
        const SizedBox(width: 4),
        IconButton(
          onPressed: map.trailPointCount > 0 ? map.clearTrail : null,
          icon: const Icon(Icons.delete_outline),
          tooltip: 'Clear trail',
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = active ? theme.colorScheme.primary : theme.colorScheme.error;

    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 6),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
