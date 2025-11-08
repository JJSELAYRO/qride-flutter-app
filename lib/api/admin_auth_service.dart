import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdminAuthService extends ChangeNotifier {
  static const String authorizedAdminEmail = 'selayrojazeljade2@gmail.com';

  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  User? get currentUser => _currentUser;

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool get isAuthenticated => _currentUser != null;

  bool get isAuthorizedAdmin => _currentUser?.email == authorizedAdminEmail;

  AdminAuthService() {
    _init();
  }

  /// Initialize the auth service and listen to auth state changes
  void _init() {
    _auth.authStateChanges().listen((User? user) {
      _currentUser = user;
      notifyListeners();
    });
  }

  /// Sign in with email and password - restricted to authorized admin
  Future<bool> signInWithEmailAndPassword(String email, String password) async {
    try {
      _setLoading(true);
      _clearError();

      // Check if the email is the authorized admin email
      if (email.toLowerCase() != authorizedAdminEmail.toLowerCase()) {
        _setError('Access denied. Only authorized admin accounts are allowed.');
        return false;
      }

      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user != null) {
        _currentUser = result.user;
        await _saveLoginSession();
        _setError(null);
        notifyListeners();
        return true;
      }

      return false;
    } on FirebaseAuthException catch (e) {
      String errorMessage = _getAuthErrorMessage(e);
      _setError(errorMessage);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Sign out the current admin
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      await _clearLoginSession();
      _currentUser = null;
      _clearError();
      notifyListeners();
    } catch (e) {
      _setError('Error signing out. Please try again.');
    }
  }

  /// Check if user session is valid and user is authorized
  Future<bool> checkAuthStatus() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        if (user.email?.toLowerCase() == authorizedAdminEmail.toLowerCase()) {
          _currentUser = user;
          notifyListeners();
          return true;
        } else {
          // User is signed in but not authorized - sign them out
          await signOut();
          _setError(
              'Access denied. Only authorized admin accounts are allowed.');
          return false;
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Reset password for admin account
  Future<bool> resetPassword(String email) async {
    try {
      _setLoading(true);
      _clearError();

      if (email.toLowerCase() != authorizedAdminEmail.toLowerCase()) {
        _setError(
            'Password reset is only available for the authorized admin account.');
        return false;
      }

      await _auth.sendPasswordResetEmail(email: email);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(_getAuthErrorMessage(e));
      return false;
    } catch (e) {
      _setError('An error occurred while sending reset email.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Save login session to local storage
  Future<void> _saveLoginSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('admin_logged_in', true);
      await prefs.setString('admin_email', _currentUser?.email ?? '');
    } catch (e) {
      debugPrint('Error saving login session: $e');
    }
  }

  /// Clear login session from local storage
  Future<void> _clearLoginSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('admin_logged_in');
      await prefs.remove('admin_email');
    } catch (e) {
      debugPrint('Error clearing login session: $e');
    }
  }

  /// Check if admin was previously logged in
  Future<bool> hasValidSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool('admin_logged_in') ?? false;
      final savedEmail = prefs.getString('admin_email') ?? '';

      return isLoggedIn &&
          savedEmail.toLowerCase() == authorizedAdminEmail.toLowerCase() &&
          _auth.currentUser != null;
    } catch (e) {
      return false;
    }
  }

  /// Convert Firebase Auth exceptions to user-friendly messages
  String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No admin account found with this email address.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-email':
        return 'Invalid email address format.';
      case 'user-disabled':
        return 'This admin account has been disabled.';
      case 'too-many-requests':
        return 'Too many failed attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      case 'invalid-credential':
        return 'Invalid credentials. Please check your email and password.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }

  /// Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Set error message
  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }

  /// Clear error message
  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

}