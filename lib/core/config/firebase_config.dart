/// Firebase Realtime Database configuration.
///
/// The FlutterFire CLI does not write the Realtime Database URL into
/// [DefaultFirebaseOptions], so it is provided here explicitly.
///
/// IMPORTANT: Create the Realtime Database in the Firebase console
/// (Build > Realtime Database) and paste its URL below. The default assumes the
/// US `firebaseio.com` instance; a regional database looks like
/// `https://territory-hunt-default-rtdb.<region>.firebasedatabase.app`.
class FirebaseConfig {
  FirebaseConfig._();

  static const String databaseUrl =
      'https://territory-hunt-default-rtdb.asia-southeast1.firebasedatabase.app/';
}
