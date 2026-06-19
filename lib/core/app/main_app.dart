import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/core/theme/app_theme.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';
import 'package:territory_hunt/features/auth/screens/auth_screen.dart';
import 'package:territory_hunt/features/map/provider/map_provider.dart';
import 'package:territory_hunt/features/map/provider/trails_provider.dart';
import 'package:territory_hunt/features/map/screens/map_screen.dart';
import 'package:territory_hunt/features/territory/provider/territory_provider.dart';

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => MapProvider()),
        ChangeNotifierProxyProvider2<AuthProvider, MapProvider, TrailsProvider>(
          // Eager so publishing/subscribing start as soon as the user is signed
          // in, not only once the map layers are mounted.
          lazy: false,
          create: (_) => TrailsProvider(),
          update: (_, auth, map, trails) {
            (trails ??= TrailsProvider()).sync(uid: auth.user?.uid, map: map);
            return trails;
          },
        ),
        ChangeNotifierProxyProvider2<AuthProvider, MapProvider,
            TerritoryProvider>(
          lazy: false,
          create: (_) => TerritoryProvider(),
          update: (_, auth, map, territory) {
            (territory ??= TerritoryProvider())
                .sync(uid: auth.user?.uid, map: map);
            return territory;
          },
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Territory Hunt',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    if (user == null) {
      return const AuthScreen();
    }

    return const MapScreen();
  }
}
