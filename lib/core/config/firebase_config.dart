/// Firebase Realtime Database configuration.
///
/// The FlutterFire CLI does not write the Realtime Database URL into
/// [DefaultFirebaseOptions], so it is provided here explicitly.
///
/// Security rules for `players/`, `trails/`, and `territories/` are in
/// [firebase/database.rules.json] — deploy via Firebase console or CLI.
class FirebaseConfig {
  FirebaseConfig._();

  static const String databaseUrl =
      'https://territory-hunt-default-rtdb.asia-southeast1.firebasedatabase.app/';
}
