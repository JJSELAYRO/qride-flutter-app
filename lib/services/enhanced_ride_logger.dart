import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import '../models/ride_log.dart';
import '../models/user.dart';

/// Enhanced Ride Logger Service that properly retrieves passenger names
/// from Firestore profiles before logging ride activities
class EnhancedRideLogger {
  static const String rideHistoryCollection = 'rideHistory';
  static const String profilesCollection = 'profiles';
  static const String usersCollection = 'users';

  // Safe Firebase getter
  static FirebaseFirestore? get _firestore {
    try {
      firebase_core.Firebase.app();
      return FirebaseFirestore.instance;
    } catch (e) {
      if (kDebugMode) {
        print('EnhancedRideLogger: Firebase not initialized: $e');
      }
      return null;
    }
  }

  /// Retrieve passenger's real name from Firestore with multiple fallbacks
  static Future<String> getPassengerRealName(String userId) async {
    if (kDebugMode) {
      print(
          'EnhancedRideLogger: Retrieving passenger name for userId: $userId');
    }

    final firestore = _firestore;
    if (firestore == null) {
      if (kDebugMode) {
        print('EnhancedRideLogger: Firestore unavailable, using fallback');
      }
      return 'Passenger';
    }

    try {
      // Strategy 1: Try profiles collection first
      final profileDoc = await firestore
          .collection(profilesCollection)
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 5));

      if (profileDoc.exists) {
        final data = profileDoc.data() as Map<String, dynamic>;
        final displayName = data['displayName'] as String?;
        final fullName = data['fullName'] as String?;
        final name = displayName ?? fullName;

        if (name != null && name
            .trim()
            .isNotEmpty) {
          if (kDebugMode) {
            print('EnhancedRideLogger: Found name in profiles: $name');
          }
          return name.trim();
        }
      }

      // Strategy 2: Try users collection
      final userDoc = await firestore
          .collection(usersCollection)
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 5));

      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        final displayName = data['displayName'] as String?;
        final fullName = data['fullName'] as String?;
        final email = data['email'] as String?;

        final name = displayName ?? fullName;
        if (name != null && name
            .trim()
            .isNotEmpty) {
          if (kDebugMode) {
            print('EnhancedRideLogger: Found name in users: $name');
          }
          return name.trim();
        }

        // Extract name from email as last resort
        if (email != null && email.contains('@')) {
          final emailName = email.split('@')[0];
          if (emailName.isNotEmpty) {
            if (kDebugMode) {
              print('EnhancedRideLogger: Using email prefix: $emailName');
            }
            return emailName;
          }
        }
      }

      // Strategy 3: Try user's profile subcollection
      final profilesQuery = await firestore
          .collection(usersCollection)
          .doc(userId)
          .collection('profiles')
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 3));

      if (profilesQuery.docs.isNotEmpty) {
        final data = profilesQuery.docs.first.data();
        final displayName = data['displayName'] as String?;
        if (displayName != null && displayName
            .trim()
            .isNotEmpty) {
          if (kDebugMode) {
            print(
                'EnhancedRideLogger: Found name in user profiles: $displayName');
          }
          return displayName.trim();
        }
      }

      if (kDebugMode) {
        print(
            'EnhancedRideLogger: No name found in any collection for userId: $userId');
      }
      return 'Passenger';
    } catch (e) {
      if (kDebugMode) {
        print('EnhancedRideLogger: Error retrieving passenger name: $e');
      }

      // Retry once on failure
      try {
        await Future.delayed(const Duration(milliseconds: 500));
        final retryDoc = await firestore
            .collection(profilesCollection)
            .doc(userId)
            .get()
            .timeout(const Duration(seconds: 3));

        if (retryDoc.exists) {
          final data = retryDoc.data() as Map<String, dynamic>;
          final name = data['displayName'] as String?;
          if (name != null && name
              .trim()
              .isNotEmpty) {
            if (kDebugMode) {
              print('EnhancedRideLogger: Retry successful, found name: $name');
            }
            return name.trim();
          }
        }
      } catch (retryError) {
        if (kDebugMode) {
          print('EnhancedRideLogger: Retry also failed: $retryError');
        }
      }

      return 'Passenger';
    }
  }

  /// Log ride activity with proper passenger name retrieval
  static Future<String?> logRideActivity({
    required User user,
    required RideLog rideLog,
    required String alertMode,
    Map<String, dynamic>? location,
  }) async {
    if (kDebugMode) {
      print('EnhancedRideLogger: Starting enhanced ride logging...');
    }

    final firestore = _firestore;
    if (firestore == null) {
      if (kDebugMode) {
        print(
            'EnhancedRideLogger: Firestore unavailable, skipping cloud logging');
      }
      return null;
    }

    try {
      // Get the passenger's real name
      final passengerName = await getPassengerRealName(
          user.firebaseUid ?? user.id);

      if (kDebugMode) {
        print('EnhancedRideLogger: Using passenger name: $passengerName');
      }

      // Generate unique ride ID
      final rideId = 'ride_${DateTime
          .now()
          .millisecondsSinceEpoch}_${user.id}';

      // Prepare enhanced ride data
      final rideData = {
        'rideId': rideId,
        'passengerId': user.firebaseUid ?? user.id,
        'passengerName': passengerName, // ✅ REAL NAME RETRIEVED
        'passengerEmail': user.email,
        'passengerPhone': user.phoneNumber ?? 'Not provided',
        'driverName': rideLog.driverName,
        'plateNumber': rideLog.plateNumber,
        'permitNumber': rideLog.mtopNumber,
        'rideTime': Timestamp.fromDate(rideLog.rideStartTime),
        'rideEndTime': rideLog.rideEndTime != null
            ? Timestamp.fromDate(rideLog.rideEndTime!)
            : null,
        'timestamp': FieldValue.serverTimestamp(),
        'alertMode': alertMode,
        'location': location ?? {
          'description': 'QR Scan Location',
          'coordinates': null,
        },
        'emergencyContact': user.emergencyContact,
        'status': 'active',
        'qrCodeData': rideLog.qrCodeData,
        'messageSent': rideLog.messageSent,
        'messageStatus': rideLog.messageStatus,
        'app': 'QRide Mobile',
        'version': '2.0',
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      };

      // Log to rideHistory collection for admin monitoring
      await firestore
          .collection(rideHistoryCollection)
          .doc(rideId)
          .set(rideData);

      // Also log to user's personal ride history
      await firestore
          .collection(usersCollection)
          .doc(user.firebaseUid ?? user.id)
          .collection('rides')
          .doc(rideId)
          .set(rideData);

      if (kDebugMode) {
        print(
            'EnhancedRideLogger: Ride logged successfully with passenger name: $passengerName');
        print(
            'EnhancedRideLogger: Driver: ${rideLog.driverName}, Plate: ${rideLog
                .plateNumber}');
      }

      return rideId;
    } catch (e) {
      if (kDebugMode) {
        print('EnhancedRideLogger: Error logging ride activity: $e');
      }
      // Don't rethrow - log warning and continue
      return null;
    }
  }

  /// Update ride status (e.g., when ride ends)
  static Future<bool> updateRideStatus(String rideId, String status,
      {DateTime? endTime}) async {
    final firestore = _firestore;
    if (firestore == null) return false;

    try {
      final updateData = {
        'status': status,
        'updated_at': FieldValue.serverTimestamp(),
      };

      if (endTime != null) {
        updateData['rideEndTime'] = Timestamp.fromDate(endTime);
      }

      await firestore
          .collection(rideHistoryCollection)
          .doc(rideId)
          .update(updateData);

      if (kDebugMode) {
        print('EnhancedRideLogger: Updated ride $rideId status to $status');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('EnhancedRideLogger: Error updating ride status: $e');
      }
      return false;
    }
  }

  /// Get ride history for monitoring (admin use)
  static Future<List<Map<String, dynamic>>> getRideHistory({
    String? passengerNameFilter,
    DateTime? dateFilter,
    int limit = 50,
  }) async {
    final firestore = _firestore;
    if (firestore == null) return [];

    try {
      Query query = firestore
          .collection(rideHistoryCollection)
          .orderBy('timestamp', descending: true);

      if (dateFilter != null) {
        final startOfDay = DateTime(
            dateFilter.year, dateFilter.month, dateFilter.day);
        final endOfDay = startOfDay.add(const Duration(days: 1));

        query = query
            .where(
            'timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
            .where('timestamp', isLessThan: Timestamp.fromDate(endOfDay));
      }

      query = query.limit(limit);

      final snapshot = await query.get();

      List<Map<String, dynamic>> rides = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      // Filter by passenger name if provided (client-side filtering)
      if (passengerNameFilter != null && passengerNameFilter
          .trim()
          .isNotEmpty) {
        rides = rides.where((ride) {
          final passengerName = ride['passengerName'] as String? ?? '';
          return passengerName.toLowerCase().contains(
              passengerNameFilter.toLowerCase());
        }).toList();
      }

      if (kDebugMode) {
        print('EnhancedRideLogger: Retrieved ${rides.length} ride records');
      }

      return rides;
    } catch (e) {
      if (kDebugMode) {
        print('EnhancedRideLogger: Error getting ride history: $e');
      }
      return [];
    }
  }

  /// Sync passenger profile to ensure name is available
  static Future<void> syncPassengerProfile(User user) async {
    final firestore = _firestore;
    if (firestore == null) return;

    try {
      final profileData = {
        'userId': user.id,
        'firebaseUid': user.firebaseUid ?? user.id,
        'displayName': user.displayName ?? _extractNameFromEmail(user.email),
        'fullName': user.displayName,
        'email': user.email,
        'phoneNumber': user.phoneNumber,
        'emergencyContact': user.emergencyContact,
        'updated_at': FieldValue.serverTimestamp(),
        'created_at': FieldValue.serverTimestamp(),
      };

      // Ensure profile exists in profiles collection
      await firestore
          .collection(profilesCollection)
          .doc(user.firebaseUid ?? user.id)
          .set(profileData, SetOptions(merge: true));

      // Also ensure user document exists
      await firestore
          .collection(usersCollection)
          .doc(user.firebaseUid ?? user.id)
          .set(profileData, SetOptions(merge: true));

      if (kDebugMode) {
        print('EnhancedRideLogger: Synced profile for ${user.displayName ??
            user.email}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('EnhancedRideLogger: Error syncing passenger profile: $e');
      }
    }
  }

  /// Extract name from email
  static String _extractNameFromEmail(String email) {
    if (email.contains('@')) {
      return email.split('@')[0];
    }
    return 'User';
  }
}