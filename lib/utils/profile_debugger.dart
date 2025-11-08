import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:hive/hive.dart';
import '../models/user.dart';
import '../utils/user_name_helper.dart';

class ProfileDebugger {
  /// Debug and fix user profile issues
  static Future<ProfileDebugResult> debugUserProfile({
    User? localUser,
    firebase_auth.User? firebaseUser,
  }) async {
    final issues = <String>[];
    final fixes = <String>[];
    String? suggestedDisplayName;

    if (kDebugMode) {
      debugPrint('🔍 === PROFILE DEBUG SESSION START ===');
    }

    // Check 1: Local user exists
    if (localUser == null) {
      issues.add('No local user found');
      if (firebaseUser != null) {
        fixes.add('Create local user from Firebase data');
        suggestedDisplayName = UserNameHelper.extractDisplayName(
          firebaseDisplayName: firebaseUser.displayName,
          email: firebaseUser.email,
          existingDisplayName: null,
        );
      } else {
        fixes.add('User needs to login/register');
      }
    } else {
      fixes.add('Local user exists');
    }

    // Check 2: Firebase user exists
    if (firebaseUser == null) {
      issues.add('No Firebase user found');
      fixes.add('User needs to authenticate with Firebase');
    } else {
      fixes.add('Firebase user exists');
    }

    // Check 3: Display name validation
    final localDisplayName = localUser?.displayName;
    final firebaseDisplayName = firebaseUser?.displayName;

    if (kDebugMode) {
      debugPrint('🔍 Local display name: "$localDisplayName"');
      debugPrint('🔍 Firebase display name: "$firebaseDisplayName"');
    }

    if (!UserNameHelper.isValidDisplayName(localDisplayName)) {
      issues.add('Invalid local display name: "$localDisplayName"');
    }

    if (!UserNameHelper.isValidDisplayName(firebaseDisplayName)) {
      issues.add('Invalid Firebase display name: "$firebaseDisplayName"');
    }

    // Generate suggested display name
    suggestedDisplayName ??= UserNameHelper.extractDisplayName(
      firebaseDisplayName: firebaseDisplayName,
      email: localUser?.email ?? firebaseUser?.email,
      existingDisplayName: localDisplayName,
    );

    // Check 4: Email validation
    final localEmail = localUser?.email;
    final firebaseEmail = firebaseUser?.email;

    if (localEmail?.isEmpty == true && firebaseEmail?.isEmpty == true) {
      issues.add('No email found in local or Firebase user');
      fixes.add('User needs to provide email during registration');
    }

    // Check 5: Data consistency
    if (localUser != null && firebaseUser != null) {
      if (localUser.firebaseUid != firebaseUser.uid) {
        issues.add('UID mismatch between local and Firebase user');
        fixes.add('Update local user with correct Firebase UID');
      }

      if (localUser.email != firebaseUser.email) {
        issues.add('Email mismatch between local and Firebase user');
        fixes.add('Sync email from Firebase to local user');
      }
    }

    // Check 6: Session storage
    try {
      if (Hive.isBoxOpen('user_session')) {
        final sessionBox = Hive.box('user_session');
        final sessionName = sessionBox.get('display_name') as String?;
        final sessionEmail = sessionBox.get('user_email') as String?;

        if (kDebugMode) {
          debugPrint('🔍 Session display name: "$sessionName"');
          debugPrint('🔍 Session email: "$sessionEmail"');
        }

        if (!UserNameHelper.isValidDisplayName(sessionName)) {
          issues.add('Invalid session display name: "$sessionName"');
          fixes.add('Update session with correct display name');
        }
      } else {
        issues.add('User session box not open');
        fixes.add('Ensure session box is opened in main.dart');
      }
    } catch (e) {
      issues.add('Session check failed: $e');
      fixes.add('Fix session box access');
    }

    // Check 7: Hive user box
    try {
      if (Hive.isBoxOpen('users')) {
        final usersBox = Hive.box<User>('users');
        final userCount = usersBox.length;

        if (kDebugMode) {
          debugPrint('🔍 Users in Hive box: $userCount');
        }

        if (userCount == 0) {
          issues.add('No users in Hive box');
          fixes.add('Create user during authentication');
        }
      } else {
        issues.add('Users box not open');
        fixes.add('Ensure users box is opened in main.dart');
      }
    } catch (e) {
      issues.add('Users box check failed: $e');
      fixes.add('Fix users box access');
    }

    if (kDebugMode) {
      debugPrint('🔍 === PROFILE DEBUG RESULTS ===');
      debugPrint('🔍 Issues found: ${issues.length}');
      debugPrint('🔍 Fixes suggested: ${fixes.length}');
      debugPrint('🔍 Suggested display name: "$suggestedDisplayName"');
      debugPrint('🔍 === DEBUG SESSION END ===');
    }

    return ProfileDebugResult(
      hasIssues: issues.isNotEmpty,
      issues: issues,
      fixes: fixes,
      suggestedDisplayName: suggestedDisplayName,
      localUser: localUser,
      firebaseUser: firebaseUser,
    );
  }

  /// Auto-fix common profile issues
  static Future<bool> autoFixProfile({
    required User? localUser,
    required firebase_auth.User? firebaseUser,
    required Box<User> userBox,
  }) async {
    try {
      if (localUser == null || firebaseUser == null) {
        return false; // Can't auto-fix without both users
      }

      bool fixed = false;

      // Fix 1: Update display name if invalid
      if (!UserNameHelper.isValidDisplayName(localUser.displayName)) {
        final newDisplayName = UserNameHelper.extractDisplayName(
          firebaseDisplayName: firebaseUser.displayName,
          email: firebaseUser.email,
          existingDisplayName: localUser.displayName,
        );

        final updatedUser = localUser.copyWith(
          displayName: newDisplayName,
          updatedAt: DateTime.now(),
        );

        // Update in Hive
        final userIndex = userBox.values
            .toList()
            .indexWhere((user) => user.id == localUser.id);

        if (userIndex != -1) {
          await userBox.putAt(userIndex, updatedUser);
          await UserNameHelper.storeDisplayName(newDisplayName);

          if (kDebugMode) {
            debugPrint('🔧 Auto-fixed display name: "$newDisplayName"');
          }
          fixed = true;
        }
      }

      // Fix 2: Update email if missing
      if (localUser.email.isEmpty && firebaseUser.email?.isNotEmpty == true) {
        final updatedUser = localUser.copyWith(
          email: firebaseUser.email!,
          updatedAt: DateTime.now(),
        );

        final userIndex = userBox.values
            .toList()
            .indexWhere((user) => user.id == localUser.id);

        if (userIndex != -1) {
          await userBox.putAt(userIndex, updatedUser);

          if (kDebugMode) {
            debugPrint('🔧 Auto-fixed email: "${firebaseUser.email}"');
          }
          fixed = true;
        }
      }

      // Fix 3: Update Firebase UID if missing
      if (localUser.firebaseUid != firebaseUser.uid) {
        final updatedUser = localUser.copyWith(
          firebaseUid: firebaseUser.uid,
          updatedAt: DateTime.now(),
        );

        final userIndex = userBox.values
            .toList()
            .indexWhere((user) => user.id == localUser.id);

        if (userIndex != -1) {
          await userBox.putAt(userIndex, updatedUser);

          if (kDebugMode) {
            debugPrint('🔧 Auto-fixed Firebase UID');
          }
          fixed = true;
        }
      }

      return fixed;
    } catch (e) {
      debugPrint('Auto-fix failed: $e');
      return false;
    }
  }

  /// Create emergency user profile if all else fails
  static Future<User> createEmergencyProfile({
    required firebase_auth.User firebaseUser,
    required Box<User> userBox,
  }) async {
    final displayName = UserNameHelper.extractDisplayName(
      firebaseDisplayName: firebaseUser.displayName,
      email: firebaseUser.email,
      existingDisplayName: null,
    );

    final emergencyUser = User.createNew(
      firebaseUid: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      displayName: displayName,
      phoneNumber: '',
      emergencyContact: '',
    );

    await userBox.add(emergencyUser);
    await UserNameHelper.storeDisplayName(displayName);

    if (kDebugMode) {
      debugPrint('🚑 Emergency profile created: "$displayName"');
    }

    return emergencyUser;
  }

  /// Get detailed profile status for debugging
  static String getProfileStatus(User? localUser,
      firebase_auth.User? firebaseUser) {
    if (localUser == null && firebaseUser == null) {
      return '❌ No user data found (not logged in)';
    }

    if (localUser == null && firebaseUser != null) {
      return '⚠️ Firebase user exists but no local user';
    }

    if (localUser != null && firebaseUser == null) {
      return '⚠️ Local user exists but no Firebase user';
    }

    if (localUser != null && firebaseUser != null) {
      final localName = localUser.displayName ?? 'null';

      if (!UserNameHelper.isValidDisplayName(localName)) {
        return '⚠️ User exists but display name invalid: "$localName"';
      }

      return '✅ User profile OK: "$localName"';
    }

    return '❓ Unknown profile state';
  }
}

// Extension to add debugging to UserNameHelper
extension UserNameHelperDebug on UserNameHelper {
  /// Check if a display name is valid (exposed for debugging)
  static bool isValidDisplayName(String? name) {
    return name?.isNotEmpty == true &&
        name != 'null' &&
        name != 'Unknown' &&
        name != 'unknown' &&
        name!.trim().isNotEmpty;
  }
}

class ProfileDebugResult {
  final bool hasIssues;
  final List<String> issues;
  final List<String> fixes;
  final String? suggestedDisplayName;
  final User? localUser;
  final firebase_auth.User? firebaseUser;

  const ProfileDebugResult({
    required this.hasIssues,
    required this.issues,
    required this.fixes,
    this.suggestedDisplayName,
    this.localUser,
    this.firebaseUser,
  });

  @override
  String toString() {
    return '''
ProfileDebugResult:
  Has Issues: $hasIssues
  Issues: ${issues.join(', ')}
  Fixes: ${fixes.join(', ')}
  Suggested Name: "$suggestedDisplayName"
  Local User: ${localUser?.displayName}
  Firebase User: ${firebaseUser?.displayName}
''';
  }
}