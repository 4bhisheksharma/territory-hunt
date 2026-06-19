import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:territory_hunt/core/config/firebase_config.dart';

import '../model/player_profile.dart';

class PlayersService {
  PlayersService({FirebaseDatabase? database})
      : _database = database ??
            FirebaseDatabase.instanceFor(
              app: Firebase.app(),
              databaseURL: FirebaseConfig.databaseUrl,
            );

  final FirebaseDatabase _database;

  static const String _path = 'players';

  DatabaseReference get _ref => _database.ref(_path);

  Future<void> upsert(PlayerProfile profile) {
    return _ref.child(profile.uid).set(profile.toJson());
  }

  Stream<Map<String, PlayerProfile>> watchPlayers() {
    return _ref.onValue.map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return <String, PlayerProfile>{};

      final players = <String, PlayerProfile>{};
      value.forEach((key, dynamic node) {
        final profile = PlayerProfile.fromSnapshot(key.toString(), node);
        if (profile != null) players[key.toString()] = profile;
      });
      return players;
    });
  }
}
