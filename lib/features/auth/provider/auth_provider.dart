import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../model/auth_model.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _service;
  StreamSubscription<User?>? _authSubscription;

  AppUser? _user;
  bool _isLoading = false;
  String? _error;

  AuthProvider({AuthService? service}) : _service = service ?? AuthService() {
    _user = _service.currentUser != null
        ? AppUser.fromFirebaseUser(_service.currentUser!)
        : null;
    _authSubscription = _service.authStateChanges.listen(_onAuthStateChanged);
  }

  AppUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  void _onAuthStateChanged(User? firebaseUser) {
    _user =
        firebaseUser != null ? AppUser.fromFirebaseUser(firebaseUser) : null;
    notifyListeners();

    // Keep the secure session cache in sync with the latest token/profile.
    if (firebaseUser != null) {
      unawaited(_service.persistSession(firebaseUser));
    }
  }

  Future<void> signInWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.signInWithGoogle();
    } on FirebaseAuthException catch (e) {
      _error = e.message ?? 'Authentication failed.';
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) {
        _error = e.description ?? 'Google sign-in failed.';
      }
    } catch (e) {
      _error = 'An unexpected error occurred. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _service.signOut();
    } catch (e) {
      _error = 'Failed to sign out. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
