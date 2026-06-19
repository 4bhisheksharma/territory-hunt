import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:territory_hunt/core/config/firebase_config.dart';

import '../model/player_trail.dart';

/// Reads and writes active player trails in the Realtime Database under the
/// `trails/` node (feature.md F3 publish + F4 subscribe).
class TrailSyncService {
  TrailSyncService({FirebaseDatabase? database})
      : _database = database ??
            FirebaseDatabase.instanceFor(
              app: Firebase.app(),
              databaseURL: FirebaseConfig.databaseUrl,
            );

  final FirebaseDatabase _database;

  static const String _trailsPath = 'trails';

  DatabaseReference get _trailsRef => _database.ref(_trailsPath);

  /// Writes the player's current trail to `trails/<uid>`.
  Future<void> publish(PlayerTrail trail) {
    return _trailsRef.child(trail.uid).set(trail.toJson());
  }

  /// Removes the player's trail node, e.g. when they stop tracking.
  Future<void> clear(String uid) {
    return _trailsRef.child(uid).remove();
  }

  /// Streams all active trails, re-emitting whenever any trail changes.
  Stream<List<PlayerTrail>> watchTrails() {
    return _trailsRef.onValue.map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return const <PlayerTrail>[];

      final trails = <PlayerTrail>[];
      value.forEach((key, dynamic node) {
        final trail = PlayerTrail.fromSnapshot(key.toString(), node);
        if (trail != null) trails.add(trail);
      });
      return trails;
    });
  }
}
