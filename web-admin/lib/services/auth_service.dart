import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() => _instance;

  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _user;

  // For testing purposes, we'll allow access without authentication
  bool _isTestMode = true;

  User? get user => _user;

  bool get isAuthenticated => _isTestMode || _user != null;

  Future<void> initialize() async {
    try {
      _user = _auth.currentUser;
      _auth.authStateChanges().listen((User? user) {
        _user = user;
        notifyListeners();
      });
      debugPrint('🔐 AuthService initialized - Test mode: $_isTestMode');
    } catch (e) {
      debugPrint('❌ AuthService error: $e');
    }
  }

  Future<bool> signInWithEmailAndPassword(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _user = result.user;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('❌ Sign in error: $e');
      return false;
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _user = null;
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Sign out error: $e');
    }
  }

  void setTestMode(bool testMode) {
    _isTestMode = testMode;
    notifyListeners();
  }
}