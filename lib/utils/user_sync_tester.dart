import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// 🔧 User Sync Tester - Utility to verify user registration sync to admin panel
/// 
/// This class helps test and verify that users created in the mobile app
/// properly appear in the admin panel's User Management section.
class UserSyncTester {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Test user sync by checking all Firestore collections
  static Future<UserSyncReport> testUserSync(String userId) async {
    if (kDebugMode) {
      print('🔍 UserSyncTester: Testing user sync for ID: $userId');
    }

    final report = UserSyncReport(userId: userId);

    try {
      // Check profiles collection (SocialService)
      await _checkProfilesCollection(userId, report);

      // Check users collection (Admin Panel)
      await _checkUsersCollection(userId, report);

      // Check community collection (Analytics)
      await _checkCommunityCollection(userId, report);

      // Check activities collection (Activity Logging)
      await _checkActivitiesCollection(userId, report);

      // Generate overall sync status
      report.generateSyncStatus();

      if (kDebugMode) {
        print('✅ UserSyncTester: Sync test completed');
        print('📊 Overall Status: ${report.overallStatus}');
        print('📊 Collections Found: ${report.collectionsFound}/4');
      }
    } catch (e) {
      report.errors.add('Test execution error: $e');
      if (kDebugMode) {
        print('❌ UserSyncTester: Test failed with error: $e');
      }
    }

    return report;
  }

  /// Check profiles collection
  static Future<void> _checkProfilesCollection(String userId,
      UserSyncReport report) async {
    try {
      final doc = await _firestore
          .collection('profiles')
          .doc(userId)
          .get()
          .timeout(Duration(seconds: 5));

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        report.profilesData = data;
        report.collectionsFound++;

        if (kDebugMode) {
          print('✅ Found in profiles collection: ${data['realName'] ??
              'No name'}');
        }
      } else {
        report.errors.add('User not found in profiles collection');
        if (kDebugMode) {
          print('⚠️ User not found in profiles collection');
        }
      }
    } catch (e) {
      report.errors.add('Error checking profiles collection: $e');
      if (kDebugMode) {
        print('❌ Error checking profiles collection: $e');
      }
    }
  }

  /// Check users collection
  static Future<void> _checkUsersCollection(String userId,
      UserSyncReport report) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .get()
          .timeout(Duration(seconds: 5));

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        report.usersData = data;
        report.collectionsFound++;

        if (kDebugMode) {
          print('✅ Found in users collection: ${data['displayName'] ??
              'No name'}');
        }
      } else {
        report.errors.add(
            'User not found in users collection (ADMIN PANEL ISSUE)');
        if (kDebugMode) {
          print(
              '⚠️ User not found in users collection - ADMIN PANEL WON\'T SHOW USER');
        }
      }
    } catch (e) {
      report.errors.add('Error checking users collection: $e');
      if (kDebugMode) {
        print('❌ Error checking users collection: $e');
      }
    }
  }

  /// Check community collection
  static Future<void> _checkCommunityCollection(String userId,
      UserSyncReport report) async {
    try {
      final doc = await _firestore
          .collection('community')
          .doc(userId)
          .get()
          .timeout(Duration(seconds: 5));

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        report.communityData = data;
        report.collectionsFound++;

        if (kDebugMode) {
          print('✅ Found in community collection: ${data['displayName'] ??
              'No name'}');
        }
      } else {
        report.errors.add('User not found in community collection');
        if (kDebugMode) {
          print('⚠️ User not found in community collection');
        }
      }
    } catch (e) {
      report.errors.add('Error checking community collection: $e');
      if (kDebugMode) {
        print('❌ Error checking community collection: $e');
      }
    }
  }

  /// Check activities collection for registration activity
  static Future<void> _checkActivitiesCollection(String userId,
      UserSyncReport report) async {
    try {
      final query = await _firestore
          .collection('activities')
          .where('userId', isEqualTo: userId)
          .where('action', isEqualTo: 'user_registered')
          .limit(1)
          .get()
          .timeout(Duration(seconds: 5));

      if (query.docs.isNotEmpty) {
        final data = query.docs.first.data();
        report.activitiesData = data;
        report.collectionsFound++;

        if (kDebugMode) {
          print('✅ Found registration activity: ${data['details'] ??
              'No details'}');
        }
      } else {
        report.errors.add(
            'No registration activity found in activities collection');
        if (kDebugMode) {
          print('⚠️ No registration activity found');
        }
      }
    } catch (e) {
      report.errors.add('Error checking activities collection: $e');
      if (kDebugMode) {
        print('❌ Error checking activities collection: $e');
      }
    }
  }

  /// Test current logged-in user
  static Future<UserSyncReport> testCurrentUser() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('No user is currently logged in');
    }

    return await testUserSync(currentUser.uid);
  }

  /// Quick admin panel visibility test
  static Future<bool> isVisibleInAdminPanel(String userId) async {
    try {
      // Check if user exists in users collection (what admin panel reads)
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .get()
          .timeout(Duration(seconds: 5));

      final isVisible = doc.exists;

      if (kDebugMode) {
        print(isVisible
            ? '✅ User IS visible in admin panel'
            : '❌ User is NOT visible in admin panel');
      }

      return isVisible;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking admin panel visibility: $e');
      }
      return false;
    }
  }

  /// Force sync user to admin panel (manual trigger)
  static Future<bool> forceSyncToAdminPanel({
    required String userId,
    required String displayName,
    required String email,
    String? phoneNumber,
    String? emergencyContact,
  }) async {
    try {
      if (kDebugMode) {
        print('🔄 Forcing user sync to admin panel...');
      }

      await _firestore.collection('users').doc(userId).set({
        'uid': userId,
        'firebaseUid': userId,
        'displayName': displayName,
        'name': displayName,
        'firstName': displayName
            .split(' ')
            .first,
        'lastName': displayName
            .split(' ')
            .length > 1
            ? displayName
            .split(' ')
            .last
            : '',
        'email': email,
        'phoneNumber': phoneNumber ?? '',
        'phone': phoneNumber ?? '',
        'emergencyContact': emergencyContact ?? '',
        'emergencyNumber': emergencyContact ?? '',
        'isActive': true,
        'isOnboarded': true,
        'isLoggedIn': true,
        'status': 'active',
        'accountType': 'mobile_user',
        'registrationMethod': 'manual_sync',
        'createdAt': FieldValue.serverTimestamp(),
        'registeredAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
        'version': '1.0',
      }, SetOptions(merge: true)).timeout(Duration(seconds: 10));

      if (kDebugMode) {
        print('✅ User force-synced to admin panel successfully');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Force sync failed: $e');
      }
      return false;
    }
  }
}

/// Report class for user sync test results
class UserSyncReport {
  final String userId;
  final DateTime testTime;

  Map<String, dynamic>? profilesData;
  Map<String, dynamic>? usersData;
  Map<String, dynamic>? communityData;
  Map<String, dynamic>? activitiesData;

  int collectionsFound = 0;
  List<String> errors = [];

  String overallStatus = 'Unknown';

  UserSyncReport({required this.userId}) : testTime = DateTime.now();

  void generateSyncStatus() {
    if (errors.isEmpty && collectionsFound >= 3) {
      overallStatus = 'Excellent - User fully synced';
    } else if (usersData != null && profilesData != null) {
      overallStatus = 'Good - Admin panel will work';
    } else if (usersData != null) {
      overallStatus = 'Partial - Admin panel visible but limited features';
    } else if (profilesData != null) {
      overallStatus = 'Poor - User NOT visible in admin panel';
    } else {
      overallStatus = 'Failed - No sync detected';
    }
  }

  /// Get admin panel visibility status
  bool get isVisibleInAdminPanel => usersData != null;

  /// Get user's display name from any available source
  String get displayName {
    return usersData?['displayName'] ??
        profilesData?['realName'] ??
        communityData?['displayName'] ??
        'Unknown User';
  }

  /// Get user's email from any available source
  String get email {
    return usersData?['email'] ??
        profilesData?['email'] ??
        communityData?['email'] ??
        'No email';
  }

  /// Print detailed report
  void printReport() {
    if (kDebugMode) {
      print('\n🔍 USER SYNC REPORT');
      print('==================');
      print('User ID: $userId');
      print('Test Time: $testTime');
      print('Overall Status: $overallStatus');
      print('Collections Found: $collectionsFound/4');
      print('Admin Panel Visible: ${isVisibleInAdminPanel ? "✅ YES" : "❌ NO"}');
      print('Display Name: $displayName');
      print('Email: $email');

      if (errors.isNotEmpty) {
        print('\n❌ ERRORS:');
        for (final error in errors) {
          print('  - $error');
        }
      }

      print('\n📊 COLLECTION STATUS:');
      print('  - Profiles: ${profilesData != null ? "✅" : "❌"}');
      print('  - Users: ${usersData != null ? "✅" : "❌"} (Admin Panel)');
      print('  - Community: ${communityData != null ? "✅" : "❌"}');
      print('  - Activities: ${activitiesData != null ? "✅" : "❌"}');
      print('==================\n');
    }
  }
}