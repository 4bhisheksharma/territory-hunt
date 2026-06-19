import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:territory_hunt/core/theme/app_theme.dart';
import 'package:territory_hunt/features/auth/provider/auth_provider.dart';
import 'package:territory_hunt/features/leaderboard/provider/leaderboard_provider.dart';
import 'package:territory_hunt/features/map/provider/map_provider.dart';
import 'package:territory_hunt/features/map/provider/trails_provider.dart';
import 'package:territory_hunt/features/profile/provider/players_provider.dart';
import 'package:territory_hunt/features/splash/splash_screen.dart';
import 'package:territory_hunt/features/territory/provider/territory_provider.dart';

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => MapProvider()),
        ChangeNotifierProxyProvider<AuthProvider, PlayersProvider>(
          lazy: false,
          create: (_) => PlayersProvider(),
          update: (_, auth, players) {
            (players ??= PlayersProvider()).sync(user: auth.user);
            return players;
          },
        ),
        ChangeNotifierProxyProvider2<AuthProvider, MapProvider, TrailsProvider>(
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
        ChangeNotifierProxyProvider2<TerritoryProvider, PlayersProvider,
            LeaderboardProvider>(
          lazy: false,
          create: (_) => LeaderboardProvider(),
          update: (_, territory, players, leaderboard) {
            (leaderboard ??= LeaderboardProvider()).sync(
              territory: territory,
              players: players,
            );
            return leaderboard;
          },
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Territory Hunt',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: const BootstrapGate(),
      ),
    );
  }
}
