import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/core/widgets/confirm_dialog.dart';
import 'package:territory_hunt/core/widgets/user_avatar.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';
import 'package:territory_hunt/features/map/provider/map_provider.dart';
import 'package:territory_hunt/features/map/utils/player_color.dart';
import 'package:territory_hunt/features/profile/provider/players_provider.dart';
import 'package:territory_hunt/features/territory/provider/territory_provider.dart';

/// Signed-in player profile with stats and sign-out.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    if (user == null) return const SizedBox.shrink();

    final profile = context.select<PlayersProvider, String?>(
      (p) => p.profileFor(user.uid)?.displayName,
    );
    final color = PlayerColor.fromUid(user.uid);
    final area = context.select<TerritoryProvider, double>(
      (t) => t.ownedAreaSqMeters(user.uid),
    );
    final zones = context.select<TerritoryProvider, int>(
      (t) => t.ownedCount(user.uid),
    );

    final displayName = profile ?? user.displayName ?? 'Player';

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: UserAvatar(
              photoUrl: user.photoUrl,
              initials: _initials(displayName),
              color: color,
              radius: 48,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              displayName,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          if (user.email != null) ...[
            const SizedBox(height: 4),
            Center(
              child: Text(
                user.email!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          ],
          const SizedBox(height: 32),
          _StatCard(
            icon: Icons.flag,
            label: 'Total area',
            value: _formatArea(area),
          ),
          const SizedBox(height: 12),
          _StatCard(
            icon: Icons.layers,
            label: 'Zones owned',
            value: '$zones',
          ),
          const SizedBox(height: 12),
          _StatCard(
            icon: Icons.palette_outlined,
            label: 'Player colour',
            value: PlayerColor.hexFromUid(user.uid),
            trailing: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: () => _confirmSignOut(context),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.errorContainer,
              foregroundColor: Theme.of(context).colorScheme.onErrorContainer,
            ),
          ),
        ],
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String _formatArea(double meters) {
    if (meters >= 1000000) {
      return '${(meters / 1000000).toStringAsFixed(2)} km²';
    }
    if (meters >= 10000) return '${(meters / 10000).toStringAsFixed(2)} ha';
    return '${meters.toStringAsFixed(0)} m²';
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Sign out',
      message: 'You will stop tracking and need to sign in again.',
      confirmLabel: 'Sign out',
      isDestructive: true,
      icon: Icons.logout,
    );
    if (!confirmed || !context.mounted) return;

    await context.read<MapProvider>().stopTracking();
    if (!context.mounted) return;
    await context.read<AuthProvider>().signOut();
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.bodySmall),
                  Text(
                    value,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}
