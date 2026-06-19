import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:territory_hunt/features/auth/model/auth_model.dart';
import 'package:territory_hunt/features/map/utils/player_color.dart';

import '../model/player_profile.dart';
import '../services/players_service.dart';

/// Streams all player profiles and upserts the signed-in user's profile.
class PlayersProvider extends ChangeNotifier {
  PlayersProvider({PlayersService? service})
      : _service = service ?? PlayersService();

  final PlayersService _service;

  StreamSubscription<Map<String, PlayerProfile>>? _subscription;

  Map<String, PlayerProfile> _players = {};
  int _version = 0;
  String? _lastSyncedUid;

  Map<String, PlayerProfile> get players => _players;
  int get version => _version;

  PlayerProfile? profileFor(String? uid) =>
      uid == null ? null : _players[uid];

  void sync({required AppUser? user}) {
    if (user?.uid != _lastSyncedUid) {
      _lastSyncedUid = user?.uid;
      _resubscribe();
    }
    if (user != null) {
      unawaited(_upsertOwnProfile(user));
    }
  }

  void _resubscribe() {
    _subscription?.cancel();
    _players = {};
    _version++;
    Future.microtask(notifyListeners);

    _subscription = _service.watchPlayers().listen(
      (all) {
        _players = all;
        _version++;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('PlayersProvider: failed to read players/ -> $error');
      },
    );
  }

  Future<void> _upsertOwnProfile(AppUser user) async {
    try {
      await _service.upsert(
        PlayerProfile(
          uid: user.uid,
          displayName: user.displayName ?? user.email ?? 'Player',
          photoUrl: user.photoUrl,
          colorHex: PlayerColor.hexFromUid(user.uid),
          lastActiveAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } catch (error) {
      debugPrint('PlayersProvider: failed to upsert profile -> $error');
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
