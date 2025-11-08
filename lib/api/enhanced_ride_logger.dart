import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import '../models/user.dart';
import '../models/ride_log.dart';

/// 🔥 Enhanced Ride Logger - Resolves passenger names and logs to rideHistory collection
class EnhancedRideLogger {
  static FirebaseFirestore? get _firestore {
    try {
      firebase_core.Firebase.app();
      return FirebaseFirestore.instance;
    } catch (e) {
      debugPrint('EnhancedRideLogger: Firebase not available: $e');
      return null;
    }
  }

  /// 🔥 Get passenger's real name from Firestore with retry logic
  static Future<String> getPassengerRealName(String userFirebaseUid) async {
    try {
      final firestore = _firestore;
      if (firestore == null) {
        return 'Passenger'; // Offline fallback
      }

      // First attempt: profiles collection
      try {
        final profileDoc = await firestore
            .collection('profiles')
            .doc(userFirebaseUid)
            .get()
            .timeout(const Duration(seconds: 3));

        if (profileDoc.exists) {
          final data = profileDoc.data() as Map<String, dynamic>;
          final name = data['displayName'] ??
              data['fullName'] ??
              data['name'];
          if (name != null && name
              .toString()
              .isNotEmpty) {
            debugPrint('✅ Retrieved passenger name from profiles: $name');
            return name.toString();
          }
        }
      } catch (e) {
        debugPrint('⚠️ Failed to get from profiles collection: $e');
      }

      // Second attempt: users collection
      try {
        final userDoc = await firestore
            .collection('users')
            .doc(userFirebaseUid)
            .get()
            .timeout(const Duration(seconds: 3));

        if (userDoc.exists) {
          final data = userDoc.data() as Map<String, dynamic>;
          final name = data['displayName'] ??
              data['fullName'] ??
              data['name'];
          if (name != null && name
              .toString()
              .isNotEmpty) {
            debugPrint('✅ Retrieved passenger name from users: $name');
            return name.toString();
          }
        }
      } catch (e) {
        debugPrint('⚠️ Failed to get from users collection: $e');
      }

      // Retry once after delay
      debugPrint('🔄 Retrying passenger name retrieval...');
      await Future.delayed(const Duration(milliseconds: 500));

      final retryDoc = await firestore
          .collection('profiles')
          .doc(userFirebaseUid)
          .get()
          .timeout(const Duration(seconds: 2));

      if (retryDoc.exists) {
        final data = retryDoc.data() as Map<String, dynamic>;
        final name = data['displayName'] ?? data['name'] ?? 'Passenger';
        debugPrint('✅ Retrieved passenger name on retry: $name');
        return name.toString();
      }

      debugPrint('⚠️ No passenger name found, using fallback');
      return 'Passenger';
    } catch (e) {
      debugPrint('❌ Error getting passenger name: $e');
      return 'Passenger';
    }
  }

  /// 🔥 Log ride activity to global rideHistory collection with proper passenger name
  static Future<bool> logRideActivity({
    required User user,
    required RideLog rideLog,
    required String alertMode,
    required Map<String, dynamic> location,
  }) async {
    try {
      final firestore = _firestore;
      if (firestore == null) {
        debugPrint('🔥 Firebase unavailable, ride will sync later');
        return false; // Will be synced later via SyncService
      }

      // Get passenger's real name
      final passengerName = await getPassengerRealName(
          user.firebaseUid ?? user.id);

      // Create comprehensive ride history entry
      final rideHistoryData = {
        'userId': user.firebaseUid ?? user.id,
        'passengerName': passengerName,
        'passengerEmail': user.email,
        'driverName': rideLog.driverName,
        'plateNumber': rideLog.plateNumber,
        'permitNumber': rideLog.mtopNumber,
        'rideTime': Timestamp.fromDate(rideLog.rideStartTime),
        'timestamp': Timestamp.fromDate(rideLog.rideStartTime),
        'location': location['description'] ?? 'QR Scan Location',
        'alertMode': alertMode,
        'status': 'active',
        'syncedAt': FieldValue.serverTimestamp(),
        'appVersion': '2.0',
        'dataSource': 'mobile_app_enhanced',
      };

      // Generate unique ride history ID
      final rideHistoryId = '${user.firebaseUid ?? user.id}_${rideLog
          .rideStartTime.millisecondsSinceEpoch}';

      // Save to global rideHistory collection
      await firestore
          .collection('rideHistory')
          .doc(rideHistoryId)
          .set(rideHistoryData, SetOptions(merge: true));

      debugPrint('✅ Enhanced ride activity logged successfully');
      debugPrint('✅ Passenger: $passengerName');
      debugPrint('✅ Driver: ${rideLog.driverName}');
      debugPrint('✅ Alert Mode: $alertMode');

      return true;
    } catch (e) {
      debugPrint('❌ Error logging enhanced ride activity: $e');
      return false;
    }
  }

  /// 🔥 Sync passenger profile to ensure name is available
  static Future<void> syncPassengerProfile(User user) async {
    try {
      final firestore = _firestore;
      if (firestore == null) return;

      final profileData = {
        'displayName': user.displayName ?? user.email.split('@')[0],
        'fullName': user.displayName ?? user.email.split('@')[0],
        'name': user.displayName ?? user.email.split('@')[0],
        'email': user.email,
        'phoneNumber': user.phoneNumber,
        'lastUpdated': FieldValue.serverTimestamp(),
        'source': 'mobile_app',
      };

      // Save to both profiles collections for compatibility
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

      debugPrint('✅ Passenger profile synced: ${profileData['displayName']}');
    } catch (e) {
      debugPrint('⚠️ Failed to sync passenger profile: $e');
    }
  }

  /// 🔥 Test function to verify passenger name resolution
  static Future<void> testPassengerNameResolution(
      String userFirebaseUid) async {
    debugPrint('🧪 Testing passenger name resolution for: $userFirebaseUid');

    final resolvedName = await getPassengerRealName(userFirebaseUid);

    debugPrint('🧪 Test Result: $resolvedName');
    debugPrint(resolvedName != 'Passenger'
        ? '✅ SUCCESS: Real name resolved'
        : '⚠️ WARNING: Using fallback name');
  }

  /// 🔥 Batch update existing ride history with proper passenger names
  static Future<void> updateExistingRideHistory() async {
    try {
      final firestore = _firestore;
      if (firestore == null) {
        debugPrint('❌ Firebase not available for batch update');
        return;
      }

      debugPrint('🔄 Starting batch update of existing ride history...');

      // Get all ride history entries without proper passenger names
      final querySnapshot = await firestore
          .collection('rideHistory')
          .where(
          'passengerName', whereIn: ['Unknown User', 'undefined', 'Passenger'])
          .limit(100)
          .get();

      int updated = 0;
      for (final doc in querySnapshot.docs) {
        try {
          final data = doc.data();
          final userId = data['userId'];

          if (userId != null) {
            final realName = await getPassengerRealName(userId);

            if (realName != 'Passenger') {
              await doc.reference.update({
                'passengerName': realName,
                'updatedAt': FieldValue.serverTimestamp(),
                'fixedBy': 'batch_update_enhanced',
              });

              updated++;
              debugPrint('✅ Updated ${doc.id}: $realName');
            }
          }
        } catch (e) {
          debugPrint('⚠️ Failed to update ${doc.id}: $e');
        }
      }

      debugPrint('✅ Batch update completed: $updated records updated');
    } catch (e) {
      debugPrint('❌ Error in batch update: $e');
    }
  }
}