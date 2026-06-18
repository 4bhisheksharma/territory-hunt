import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../provider/map_provider.dart';

/// Debug-only controls to simulate walking and draw a live trail on the map.
///
/// Visible only in debug builds ([kDebugMode]).
class DebugMovementPanel extends StatelessWidget {
  const DebugMovementPanel({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    final map = context.watch<MapProvider>();
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.bug_report_outlined,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Debug movement',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _DirectionPad(onStep: map.simulateStep),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: map.toggleAutoSimulation,
              icon: Icon(
                map.isSimulating ? Icons.stop_circle_outlined : Icons.play_arrow,
              ),
              label: Text(
                map.isSimulating ? 'Stop auto walk' : 'Auto walk',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectionPad extends StatelessWidget {
  const _DirectionPad({required this.onStep});

  final void Function(double bearing) onStep;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _StepButton(
          icon: Icons.keyboard_arrow_up,
          bearing: 0,
          onStep: onStep,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _StepButton(
              icon: Icons.keyboard_arrow_left,
              bearing: 270,
              onStep: onStep,
            ),
            const SizedBox(width: 8),
            _StepButton(
              icon: Icons.keyboard_arrow_right,
              bearing: 90,
              onStep: onStep,
            ),
          ],
        ),
        _StepButton(
          icon: Icons.keyboard_arrow_down,
          bearing: 180,
          onStep: onStep,
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.bearing,
    required this.onStep,
  });

  final IconData icon;
  final double bearing;
  final void Function(double bearing) onStep;

  @override
  Widget build(BuildContext context) {
    return IconButton.filledTonal(
      onPressed: () => onStep(bearing),
      icon: Icon(icon),
      visualDensity: VisualDensity.compact,
      tooltip: 'Move ${_bearingLabel(bearing)}',
    );
  }

  static String _bearingLabel(double bearing) {
    return switch (bearing.toInt()) {
      0 => 'north',
      90 => 'east',
      180 => 'south',
      270 => 'west',
      _ => '${bearing.toInt()}°',
    };
  }
}
