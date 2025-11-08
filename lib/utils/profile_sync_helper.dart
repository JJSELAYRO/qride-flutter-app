import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import '../models/user.dart';
import 'user_name_helper.dart';

/// Profile Sync Helper - Ensures user profiles are properly synced to Firestore
class ProfileSyncHelper {
  static FirebaseFirestore? get _firestore {
    try {
      firebase_core.Firebase.app();
      return FirebaseFirestore.instance;
    } catch (e) {
      debugPrint('ProfileSyncHelper: Firebase not available: $e');
      return null;
    }
  }

  /// Sync user profile to Firestore to ensure passenger name resolution works
  static Future<String> syncAndGetPassengerName(User user) async {
    try {
      final firestore = _firestore;
      if (firestore == null) {
        debugPrint('🔥 ProfileSync: Firebase unavailable, using local name');
        return _getLocalName(user);
      }

      // Get resolved display name using UserNameHelper
      final resolvedName = UserNameHelper.extractDisplayName(
        firebaseDisplayName: user.displayName,
        email: user.email,
        existingDisplayName: user.displayName,
      );

      // Prepare profile data for sync
      final profileData = {
        'displayName': resolvedName,
        'fullName': resolvedName,
        'name': resolvedName,
        'email': user.email,
        'phoneNumber': user.phoneNumber,
        'userId': user.id,
        'firebaseUid': user.firebaseUid ?? user.id,
        'lastUpdated': FieldValue.serverTimestamp(),
        'syncSource': 'mobile_app',
        'appVersion': '2.0.0',
      };

      debugPrint('🔥 ProfileSync: Syncing profile for $resolvedName');

      // Sync to both collections for maximum compatibility
      final userId = user.firebaseUid ?? user.id;

      await Future.wait([
        // Sync to profiles collection
        firestore
            .collection('profiles')
            .doc(userId)
            .set(profileData, SetOptions(merge: true)),

        // Sync to users collection
        firestore
            .collection('users')
            .doc(userId)
            .set(profileData, SetOptions(merge: true)),
      ]);

      debugPrint(
          '✅ ProfileSync: Profile synced successfully for $resolvedName');
      return resolvedName;
    } catch (e) {
      debugPrint('⚠️ ProfileSync: Error syncing profile: $e');
      return _getLocalName(user);
    }
  }

  /// Get passenger name with fallback logic (local-only)
  static String _getLocalName(User user) {
    return UserNameHelper.extractDisplayName(
      firebaseDisplayName: user.displayName,
      email: user.email,
      existingDisplayName: user.displayName,
    );
  }

  /// Get passenger name from Firestore (with local fallback)
  static Future<String> getPassengerNameFromFirestore(String userId,
      User? fallbackUser) async {
    try {
      final firestore = _firestore;
      if (firestore == null) {
        return fallbackUser != null ? _getLocalName(fallbackUser) : 'Passenger';
      }

      // Try profiles collection first
      final profileDoc = await firestore
          .collection('profiles')
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 3));

      if (profileDoc.exists) {
        final data = profileDoc.data() as Map<String, dynamic>;
        final name = data['displayName'] ?? data['fullName'] ?? data['name'];
        if (name != null && name
            .toString()
            .trim()
            .isNotEmpty) {
          debugPrint('✅ ProfileSync: Retrieved name from profiles: $name');
          return name.toString();
        }
      }

      // Try users collection as fallback
      final userDoc = await firestore
          .collection('users')
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 3));

      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        final name = data['displayName'] ?? data['fullName'] ?? data['name'];
        if (name != null && name
            .toString()
            .trim()
            .isNotEmpty) {
          debugPrint('✅ ProfileSync: Retrieved name from users: $name');
          return name.toString();
        }
      }

      debugPrint('⚠️ ProfileSync: No name found in Firestore, using fallback');
      return fallbackUser != null ? _getLocalName(fallbackUser) : 'Passenger';
    } catch (e) {
      debugPrint('⚠️ ProfileSync: Error fetching from Firestore: $e');
      return fallbackUser != null ? _getLocalName(fallbackUser) : 'Passenger';
    }
  }

  /// Test profile sync (for debugging)
  static Future<void> testProfileSync(User user) async {
    debugPrint('🧪 Testing profile sync for: ${user.email}');

    final syncedName = await syncAndGetPassengerName(user);
    debugPrint('🧪 Synced name: $syncedName');

    // Test retrieval
    final retrievedName = await getPassengerNameFromFirestore(
        user.firebaseUid ?? user.id,
        user
    );
    debugPrint('🧪 Retrieved name: $retrievedName');

    if (syncedName == retrievedName) {
      debugPrint('✅ Profile sync test PASSED');
    } else {
      debugPrint(
          '⚠️ Profile sync test discrepancy: $syncedName != $retrievedName');
    }
  }
}