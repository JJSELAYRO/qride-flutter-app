import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import '../models/user.dart';

/// 🔥 Passenger Name Resolver - Implements the exact requirements from user query
class PassengerNameResolver {
  static FirebaseFirestore? get _firestore {
    try {
      firebase_core.Firebase.app();
      return FirebaseFirestore.instance;
    } catch (e) {
      debugPrint('PassengerNameResolver: Firebase not available: $e');
      return null;
    }
  }

  /// Implementation of Goal 1: Retrieve passenger's real name from Firestore collection
  /// Uses: await FirebaseFirestore.instance.collection('profiles').doc(userId).get()
  /// Extracts: displayName or fullName field
  static Future<String> getPassengerRealName(String userId) async {
    try {
      final firestore = _firestore;
      if (firestore == null) {
        debugPrint('⚠️ Firebase unavailable, using fallback name');
        return 'Passenger';
      }

      // 🔥 EXACT IMPLEMENTATION from user requirements:
      final userDoc = await FirebaseFirestore.instance
          .collection('profiles')
          .doc(userId)
          .get();
      final passengerName = userDoc.exists
          ? (userDoc.data()?['displayName'] ?? 'Passenger')
          : 'Passenger';

      // If displayName not found, try fullName
      if (passengerName == 'Passenger' && userDoc.exists) {
        final fullName = userDoc.data()?['fullName'];
        if (fullName != null && fullName
            .toString()
            .isNotEmpty) {
          debugPrint('✅ Retrieved fullName from profiles: $fullName');
          return fullName.toString();
        }
      }

      // If still no name from profiles, try users collection
      if (passengerName == 'Passenger') {
        try {
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .get();
          if (userDoc.exists) {
            final userData = userDoc.data();
            final displayName = userData?['displayName'] ??
                userData?['fullName'] ?? userData?['name'];
            if (displayName != null && displayName
                .toString()
                .isNotEmpty) {
              debugPrint(
                  '✅ Retrieved name from users collection: $displayName');
              return displayName.toString();
            }
          }
        } catch (e) {
          debugPrint('⚠️ Error accessing users collection: $e');
        }
      }

      debugPrint(passengerName != 'Passenger'
          ? '✅ Retrieved passenger name: $passengerName'
          : '⚠️ Using fallback name: $passengerName');

      return passengerName;
    } catch (e) {
      debugPrint('❌ Error retrieving passenger name: $e');
      return 'Passenger';
    }
  }

  /// Implementation of Goal 2: Check if a real name exists before saving ride logs.
  /// Returns the real passenger name if available, otherwise returns 'Passenger' fallback.
  /// This method first checks 'profiles' and, if no name, checks 'users' collection.
  static Future<String> checkNameBeforeSaving(String userId) async {
    try {
      // Check in 'profiles' collection first
      final profilesDoc = await FirebaseFirestore.instance
          .collection('profiles')
          .doc(userId)
          .get();

      String? passengerName;
      if (profilesDoc.exists) {
        final data = profilesDoc.data();
        passengerName = data?['displayName'] ?? data?['fullName'];
      }

      // If not found, check in 'users' collection
      if (passengerName == null || passengerName.isEmpty) {
        final usersDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();
        if (usersDoc.exists) {
          final userData = usersDoc.data();
          passengerName = userData?['displayName'] ?? userData?['fullName'] ??
              userData?['name'];
        }
      }

      debugPrint('🔍 Name check result: ${passengerName ?? 'Passenger'}');
      return ((passengerName != null) && (passengerName
          .toString()
          .isNotEmpty))
          ? passengerName.toString()
          : 'Passenger';
    } catch (e) {
      debugPrint('❌ Error in name check: $e');
      return 'Passenger';
    }
  }

  /// Enhanced version with retry logic and error handling
  static Future<Map<String, dynamic>> getPassengerDetails(String userId) async {
    try {
      final firestore = _firestore;
      if (firestore == null) {
        return {
          'name': 'Passenger',
          'email': '',
          'source': 'offline_fallback',
          'success': false,
        };
      }

      // First attempt: profiles collection
      try {
        final profileDoc = await firestore
            .collection('profiles')
            .doc(userId)
            .get()
            .timeout(const Duration(seconds: 3));

        if (profileDoc.exists) {
          final data = profileDoc.data() as Map<String, dynamic>;
          final name = data['displayName'] ?? data['fullName'] ??
              data['name'] ?? 'Passenger';
          final email = data['email'] ?? '';

          debugPrint('✅ Retrieved passenger details from profiles: $name');
          return {
            'name': name,
            'email': email,
            'source': 'profiles_collection',
            'success': true,
          };
        }
      } catch (e) {
        debugPrint('⚠️ Profiles collection access failed: $e');
      }

      // Second attempt: users collection
      try {
        final userDoc = await firestore
            .collection('users')
            .doc(userId)
            .get()
            .timeout(const Duration(seconds: 3));

        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>;
          final name = data['displayName'] ?? data['fullName'] ??
              data['name'] ?? 'Passenger';
          final email = data['email'] ?? '';

          debugPrint('✅ Retrieved passenger details from users: $name');
          return {
            'name': name,
            'email': email,
            'source': 'users_collection',
            'success': true,
          };
        }
      } catch (e) {
        debugPrint('⚠️ Users collection access failed: $e');
      }

      // Goal 8: Retry once if both attempts failed
      debugPrint('🔄 Retrying passenger name retrieval...');
      await Future.delayed(const Duration(milliseconds: 500));

      final retryDoc = await firestore
          .collection('profiles')
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 2));

      if (retryDoc.exists) {
        final data = retryDoc.data() as Map<String, dynamic>;
        final name = data['displayName'] ?? 'Passenger';
        debugPrint('✅ Retrieved passenger name on retry: $name');
        return {
          'name': name,
          'email': data['email'] ?? '',
          'source': 'profiles_retry',
          'success': true,
        };
      }

      debugPrint('⚠️ No passenger details found, using fallback');
      return {
        'name': 'Passenger',
        'email': '',
        'source': 'fallback',
        'success': false,
      };
    } catch (e) {
      // Goal 8: Handle errors gracefully without crash
      debugPrint('❌ Error getting passenger details: $e');
      return {
        'name': 'Passenger',
        'email': '',
        'source': 'error_fallback',
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Sync user profile to ensure name is available for future queries
  static Future<bool> syncUserProfile(User user) async {
    try {
      final firestore = _firestore;
      if (firestore == null) {
        debugPrint('🔥 Firebase unavailable for profile sync');
        return false;
      }

      final profileData = {
        'displayName': user.displayName ?? user.email.split('@')[0],
        'fullName': user.displayName ?? user.email.split('@')[0],
        'name': user.displayName ?? user.email.split('@')[0],
        'email': user.email,
        'phoneNumber': user.phoneNumber,
        'lastUpdated': FieldValue.serverTimestamp(),
        'syncSource': 'mobile_app',
      };

      // Save to both collections for maximum compatibility
      await Future.wait([
        firestore
            .collection('profiles')
            .doc(user.firebaseUid ?? user.id)
            .set(profileData, SetOptions(merge: true)),
        firestore
            .collection('users')
            .doc(user.firebaseUid ?? user.id)
            .set(profileData, SetOptions(merge: true)),
      ]);

      debugPrint('✅ User profile synced: ${profileData['displayName']}');
      return true;
    } catch (e) {
      debugPrint('❌ Failed to sync user profile: $e');
      return false;
    }
  }

  /// Validate and get comprehensive passenger information
  static Future<Map<String, dynamic>> validateAndGetPassengerInfo(
      String userId) async {
    try {
      final details = await getPassengerDetails(userId);

      // Validate that we have meaningful passenger information
      final name = details['name'] as String? ?? 'Passenger';
      final email = details['email'] as String? ?? '';
      final source = details['source'] as String? ?? 'unknown';
      final success = details['success'] as bool? ?? false;

      // Enhanced validation - check if name is actually resolved
      final isValidName = name != 'Passenger' &&
          name != 'Unknown User' &&
          name != 'undefined' &&
          name
              .trim()
              .isNotEmpty;

      return {
        'name': name,
        'email': email,
        'source': source,
        'success': success && isValidName,
        'isValidName': isValidName,
        'userId': userId,
        'validatedAt': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      debugPrint('❌ Error validating passenger info: $e');
      return {
        'name': 'Passenger',
        'email': '',
        'source': 'error_fallback',
        'success': false,
        'isValidName': false,
        'userId': userId,
        'error': e.toString(),
        'validatedAt': DateTime.now().toIso8601String(),
      };
    }
  }

  /// Test the passenger name resolution system
  static Future<void> testNameResolution(String userId) async {
    debugPrint('🧪 Testing passenger name resolution for: $userId');

    final details = await validateAndGetPassengerInfo(userId);

    debugPrint('🧪 Test Results:');
    debugPrint('  Name: ${details['name']}');
    debugPrint('  Email: ${details['email']}');
    debugPrint('  Source: ${details['source']}');
    debugPrint('  Success: ${details['success']}');
    debugPrint('  IsValidName: ${details['isValidName']}');

    if (details['success'] == true && details['isValidName'] == true) {
      debugPrint('✅ SUCCESS: Real passenger name resolved and validated');
    } else {
      debugPrint('⚠️ WARNING: Using fallback name');
    }
  }
}