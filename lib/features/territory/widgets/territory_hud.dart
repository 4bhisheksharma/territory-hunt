import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';

import '../provider/territory_provider.dart';

/// Compact badge showing the local player's owned area and zone count.
class TerritoryHud extends StatelessWidget {
  const TerritoryHud({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.select<AuthProvider, String?>((a) => a.user?.uid);

    return Selector<TerritoryProvider, int>(
      selector: (_, provider) => provider.version,
      builder: (context, _, _) {
        final provider = context.read<TerritoryProvider>();
        final area = provider.ownedAreaSqMeters(uid);
        final zones = provider.ownedCount(uid);
        final theme = Theme.of(context);

        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.flag, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  '${_formatArea(area)}  ·  $zones ${zones == 1 ? 'zone' : 'zones'}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _formatArea(double meters) {
    if (meters >= 1000000) return '${(meters / 1000000).toStringAsFixed(2)} km²';
    if (meters >= 10000) return '${(meters / 10000).toStringAsFixed(2)} ha';
    return '${meters.toStringAsFixed(0)} m²';
  }
}
