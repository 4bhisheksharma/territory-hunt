import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Territory Hunt'),
        actions: [
          IconButton(
            onPressed: context.read<AuthProvider>().signOut,
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          ),
        ],
      ),
      body: Center(
        child: Text(
          'Welcome, ${user?.displayName ?? user?.email ?? 'Player'}!',
        ),
      ),
    );
  }
}
