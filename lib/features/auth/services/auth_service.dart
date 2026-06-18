import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../model/auth_session.dart';
import 'session_storage.dart';

class AuthService {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final SessionStorage _sessionStorage;

  AuthService({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
    SessionStorage? sessionStorage,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
        _sessionStorage = sessionStorage ?? SessionStorage();

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  User? get currentUser => _firebaseAuth.currentUser;

  Future<AuthSession?> readSession() => _sessionStorage.read();

  /// Caches the user's token + profile in secure storage.
  Future<void> persistSession(User user) async {
    String? token;
    try {
      token = await user.getIdToken();
    } catch (_) {
      token = null;
    }

    await _sessionStorage.save(
      AuthSession(
        uid: user.uid,
        idToken: token,
        displayName: user.displayName,
        email: user.email,
        photoUrl: user.photoURL,
      ),
    );
  }

  Future<UserCredential?> signInWithGoogle() async {
    final UserCredential userCredential;

    if (kIsWeb) {
      userCredential =
          await _firebaseAuth.signInWithPopup(GoogleAuthProvider());
    } else {
      try {
        final account = await _googleSignIn.authenticate();
        final idToken = account.authentication.idToken;

        if (idToken == null) {
          throw FirebaseAuthException(
            code: 'missing-id-token',
            message: 'Google sign-in did not return an ID token.',
          );
        }

        final credential = GoogleAuthProvider.credential(idToken: idToken);
        userCredential = await _firebaseAuth.signInWithCredential(credential);
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) {
          return null;
        }
        rethrow;
      }
    }

    final user = userCredential.user;
    if (user != null) {
      await persistSession(user);
    }
    return userCredential;
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      await _googleSignIn.signOut();
    }
    await _firebaseAuth.signOut();
    await _sessionStorage.clear();
  }
}
