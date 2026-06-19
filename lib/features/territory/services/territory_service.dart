import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:territory_hunt/core/config/firebase_config.dart';

import '../model/territory.dart';

/// Reads and writes owned territories in the Realtime Database under the
/// `territories/` node (feature.md F5 create + F6 render).
class TerritoryService {
  TerritoryService({FirebaseDatabase? database})
      : _database = database ??
            FirebaseDatabase.instanceFor(
              app: Firebase.app(),
              databaseURL: FirebaseConfig.databaseUrl,
            );

  final FirebaseDatabase _database;

  static const String _path = 'territories';

  DatabaseReference get _ref => _database.ref(_path);

  /// Creates a new territory under a generated key.
  Future<void> create(Territory territory) {
    return _ref.push().set(territory.toJson());
  }

  /// Streams all territories, re-emitting on any change.
  Stream<List<Territory>> watchTerritories() {
    return _ref.onValue.map((event) {
      final value = event.snapshot.value;
      if (value is! Map) return const <Territory>[];

      final territories = <Territory>[];
      value.forEach((key, dynamic node) {
        final territory = Territory.fromSnapshot(key.toString(), node);
        if (territory != null) territories.add(territory);
      });
      return territories;
    });
  }
}
