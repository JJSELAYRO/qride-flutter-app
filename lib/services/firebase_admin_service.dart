import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/driver.dart';
import '../api/passenger_name_resolver.dart';

/// 🔥 Firebase Admin Service - Handles CRUD operations with proper permissions
class FirebaseAdminService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Check if current user has admin permissions
  static Future<bool> isCurrentUserAdmin() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      // Check if user email is in admin list
      final adminEmails = [
        'admin@qride.com',
        'support@qride.com',
        'selay@qride.com',
        'developer@qride.com'
      ];

      if (adminEmails.contains(user.email)) {
        return true;
      }

      // Check for admin custom claims
      final idTokenResult = await user.getIdTokenResult();
      return idTokenResult.claims?['admin'] == true;
    } catch (e) {
      debugPrint('❌ Error checking admin status: $e');
      return false;
    }
  }

  /// 🔥 FIXED: Delete driver with proper error handling
  static Future<Map<String, dynamic>> deleteDriver(String driverId) async {
    try {
      // Check admin permissions
      if (!await isCurrentUserAdmin()) {
        return {
          'success': false,
          'error': 'Insufficient permissions. Admin access required.',
          'code': 'PERMISSION_DENIED'
        };
      }

      // Verify driver exists
      final driverDoc = await _firestore
          .collection('drivers')
          .doc(driverId)
          .get();
      if (!driverDoc.exists) {
        return {
          'success': false,
          'error': 'Driver not found',
          'code': 'NOT_FOUND'
        };
      }

      // Perform delete operation
      await _firestore.collection('drivers').doc(driverId).delete();

      debugPrint('✅ Successfully deleted driver: $driverId');
      return {
        'success': true,
        'message': 'Driver deleted successfully',
        'driverId': driverId
      };
    } catch (e) {
      debugPrint('❌ Error deleting driver: $e');

      // Handle specific Firebase errors
      if (e.toString().contains('permission-denied')) {
        return {
          'success': false,
          'error': 'Permission denied. Please check Firestore security rules.',
          'code': 'PERMISSION_DENIED',
          'details': e.toString()
        };
      }

      return {
        'success': false,
        'error': 'Failed to delete driver: ${e.toString()}',
        'code': 'DELETE_FAILED'
      };
    }
  }

  /// 🔥 Create/Update driver with proper validation
  static Future<Map<String, dynamic>> createOrUpdateDriver(Driver driver,
      {bool isUpdate = false}) async {
    try {
      // Check admin permissions
      if (!await isCurrentUserAdmin()) {
        return {
          'success': false,
          'error': 'Insufficient permissions. Admin access required.',
          'code': 'PERMISSION_DENIED'
        };
      }

      // Validate driver data
      if (driver.fullName.isEmpty || driver.plateNumber.isEmpty) {
        return {
          'success': false,
          'error': 'Driver name and plate number are required',
          'code': 'VALIDATION_ERROR'
        };
      }

      // Prepare driver data for Firestore
      final driverData = {
        'fullName': driver.fullName,
        'plateNumber': driver.plateNumber,
        'businessPermitNumber': driver.businessPermitNumber,
        'dateRegistered': driver.dateRegistered.toIso8601String(),
        'qrCodeData': driver.qrCodeData,
        'isActive': driver.isActive,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': _auth.currentUser?.email ?? 'admin',
      };

      if (!isUpdate) {
        driverData['createdAt'] = FieldValue.serverTimestamp();
        driverData['createdBy'] = _auth.currentUser?.email ?? 'admin';
      }

      // Save to Firestore
      if (isUpdate) {
        await _firestore.collection('drivers').doc(driver.id).update(
            driverData);
      } else {
        await _firestore.collection('drivers').doc(driver.id).set(driverData);
      }

      debugPrint(
          '✅ Successfully ${isUpdate ? 'updated' : 'created'} driver: ${driver
              .id}');
      return {
        'success': true,
        'message': 'Driver ${isUpdate ? 'updated' : 'created'} successfully',
        'driverId': driver.id
      };
    } catch (e) {
      debugPrint('❌ Error ${isUpdate ? 'updating' : 'creating'} driver: $e');

      return {
        'success': false,
        'error': 'Failed to ${isUpdate ? 'update' : 'create'} driver: ${e
            .toString()}',
        'code': isUpdate ? 'UPDATE_FAILED' : 'CREATE_FAILED'
      };
    }
  }

  /// 🔥 Get all drivers with proper error handling
  static Future<Map<String, dynamic>> getAllDrivers() async {
    try {
      // Check admin permissions for sensitive operations
      final isAdmin = await isCurrentUserAdmin();

      final querySnapshot = await _firestore
          .collection('drivers')
          .orderBy('name')
          .get();

      final drivers = querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;

        // Filter sensitive data if not admin
        if (!isAdmin) {
          data.remove('phoneNumber');
          data.remove('emergencyContact');
        }

        return data;
      }).toList();

      return {
        'success': true,
        'drivers': drivers,
        'count': drivers.length,
        'isAdmin': isAdmin
      };
    } catch (e) {
      debugPrint('❌ Error getting drivers: $e');
      return {
        'success': false,
        'error': 'Failed to retrieve drivers: ${e.toString()}',
        'code': 'FETCH_FAILED'
      };
    }
  }

  /// 🔥 Save ride log with resolved passenger name
  static Future<Map<String, dynamic>> saveRideLogWithPassengerName({
    required String userId,
    required String driverName,
    required String plateNumber,
    required String permitNumber,
    required DateTime rideTime,
    String? location,
  }) async {
    try {
      // 🔥 IMPLEMENTATION: Before saving ride logs, check if name exists
      debugPrint('🔍 Checking passenger name before saving ride log...');

      final passengerName = await PassengerNameResolver.checkNameBeforeSaving(
          userId);
      debugPrint('✅ Passenger name resolved: $passengerName');

      // If name is still generic, try to get more details
      String finalPassengerName = passengerName;
      if (passengerName == 'Passenger') {
        final details = await PassengerNameResolver.getPassengerDetails(userId);
        finalPassengerName = details['name'] ?? 'Passenger';
        debugPrint('🔍 Enhanced name resolution: $finalPassengerName');
      }

      // Prepare ride data with all required fields
      final rideData = {
        'userId': userId,
        'passengerName': finalPassengerName, // ✅ Real passenger name
        'driverName': driverName,
        'plateNumber': plateNumber,
        'permitNumber': permitNumber,
        'rideTime': Timestamp.fromDate(rideTime),
        'timestamp': Timestamp.fromDate(rideTime),
        'location': location ?? 'QR Scan Location',
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'syncedAt': FieldValue.serverTimestamp(),
        'appVersion': '2.0',
        'dataSource': 'mobile_app',
      };

      // Generate unique ride ID
      final rideHistoryId = '${userId}_${rideTime.millisecondsSinceEpoch}';

      // Save to both locations as required
      await Future.wait([
        // Save to user's rides subcollection
        _firestore
            .collection('users')
            .doc(userId)
            .collection('rides')
            .add(rideData),

        // Save to global rideHistory collection for admin monitoring
        _firestore
            .collection('rideHistory')
            .doc(rideHistoryId)
            .set(rideData, SetOptions(merge: true)),
      ]);

      debugPrint(
          '✅ Ride log saved successfully with passenger name: $finalPassengerName');

      return {
        'success': true,
        'message': 'Ride log saved successfully',
        'passengerName': finalPassengerName,
        'rideHistoryId': rideHistoryId,
        'rideData': rideData,
      };
    } catch (e) {
      debugPrint('❌ Error saving ride log: $e');

      return {
        'success': false,
        'error': 'Failed to save ride log: ${e.toString()}',
        'code': 'SAVE_FAILED'
      };
    }
  }

  /// 🔥 Get ride history for admin monitoring
  static Future<Map<String, dynamic>> getRideHistory({
    int limit = 50,
    String? userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      // Check admin permissions
      if (!await isCurrentUserAdmin()) {
        return {
          'success': false,
          'error': 'Admin access required for ride history',
          'code': 'PERMISSION_DENIED'
        };
      }

      Query query = _firestore
          .collection('rideHistory')
          .orderBy('timestamp', descending: true);

      // Apply filters
      if (userId != null) {
        query = query.where('userId', isEqualTo: userId);
      }

      if (startDate != null) {
        query = query.where(
            'timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }

      if (endDate != null) {
        query = query.where(
            'timestamp', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      final querySnapshot = await query.limit(limit).get();

      final rides = querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;

        // Check if passenger name is properly resolved
        final passengerName = data['passengerName'] ?? 'Unknown';
        data['nameResolved'] = passengerName != 'Unknown User' &&
            passengerName != 'undefined' &&
            passengerName != 'Passenger';

        return data;
      }).toList();

      // Count unresolved names
      final unresolvedCount = rides
          .where((ride) => !ride['nameResolved'])
          .length;

      return {
        'success': true,
        'rides': rides,
        'totalCount': rides.length,
        'unresolvedCount': unresolvedCount,
        'filters': {
          'userId': userId,
          'startDate': startDate?.toIso8601String(),
          'endDate': endDate?.toIso8601String(),
          'limit': limit,
        }
      };
    } catch (e) {
      debugPrint('❌ Error getting ride history: $e');
      return {
        'success': false,
        'error': 'Failed to retrieve ride history: ${e.toString()}',
        'code': 'FETCH_FAILED'
      };
    }
  }

  /// 🔥 Batch fix unresolved passenger names
  static Future<Map<String, dynamic>> batchFixUnresolvedNames(
      {int batchSize = 50}) async {
    try {
      // Check admin permissions
      if (!await isCurrentUserAdmin()) {
        return {
          'success': false,
          'error': 'Admin access required for batch operations',
          'code': 'PERMISSION_DENIED'
        };
      }

      debugPrint('🔧 Starting batch fix for unresolved passenger names...');

      // Find records with unresolved names
      final querySnapshot = await _firestore
          .collection('rideHistory')
          .where('passengerName',
          whereIn: ['Unknown User', 'undefined', 'null', 'Passenger'])
          .limit(batchSize)
          .get();

      int fixedCount = 0;
      int errorCount = 0;

      for (final doc in querySnapshot.docs) {
        try {
          final data = doc.data();
          final userId = data['userId'] as String?;

          if (userId != null) {
            // Get real passenger name
            final realName = await PassengerNameResolver.getPassengerRealName(
                userId);

            if (realName != 'Passenger' && realName != 'Unknown User') {
              // Update the record
              await doc.reference.update({
                'passengerName': realName,
                'fixedAt': FieldValue.serverTimestamp(),
                'fixedBy': _auth.currentUser?.email ?? 'batch_fix_process',
              });

              fixedCount++;
              debugPrint('✅ Fixed record ${doc.id}: $realName');
            }
          }
        } catch (e) {
          errorCount++;
          debugPrint('❌ Error fixing record ${doc.id}: $e');
        }
      }

      return {
        'success': true,
        'message': 'Batch fix completed',
        'fixedCount': fixedCount,
        'errorCount': errorCount,
        'totalProcessed': querySnapshot.docs.length,
        'remainingRecords': querySnapshot.docs.length - fixedCount,
      };
    } catch (e) {
      debugPrint('❌ Error in batch fix: $e');
      return {
        'success': false,
        'error': 'Batch fix failed: ${e.toString()}',
        'code': 'BATCH_FIX_FAILED'
      };
    }
  }

  /// 🔥 Test Firebase permissions and connectivity
  static Future<Map<String, dynamic>> testFirebaseConnection() async {
    try {
      debugPrint('🧪 Testing Firebase connection and permissions...');

      final results = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
        'tests': <String, dynamic>{},
      };

      // Test 1: Authentication
      final user = _auth.currentUser;
      results['tests']['authentication'] = {
        'passed': user != null,
        'userEmail': user?.email,
        'userId': user?.uid,
      };

      // Test 2: Admin permissions
      final isAdmin = await isCurrentUserAdmin();
      results['tests']['adminPermissions'] = {
        'passed': isAdmin,
        'isAdmin': isAdmin,
      };

      // Test 3: Firestore read access
      try {
        final testDoc = await _firestore.collection('system').doc('test').get();
        results['tests']['firestoreRead'] = {
          'passed': true,
          'docExists': testDoc.exists,
        };
      } catch (e) {
        results['tests']['firestoreRead'] = {
          'passed': false,
          'error': e.toString(),
        };
      }

      // Test 4: Firestore write access (admin only)
      if (isAdmin) {
        try {
          await _firestore.collection('system').doc('test').set({
            'testTimestamp': FieldValue.serverTimestamp(),
            'testBy': user?.email ?? 'unknown',
          }, SetOptions(merge: true));

          results['tests']['firestoreWrite'] = {
            'passed': true,
            'message': 'Write test successful',
          };
        } catch (e) {
          results['tests']['firestoreWrite'] = {
            'passed': false,
            'error': e.toString(),
          };
        }
      }

      // Test 5: Passenger name resolution
      if (user != null) {
        try {
          final passengerName = await PassengerNameResolver
              .getPassengerRealName(user.uid);
          results['tests']['passengerNameResolution'] = {
            'passed': true,
            'resolvedName': passengerName,
            'isResolved': passengerName != 'Passenger',
          };
        } catch (e) {
          results['tests']['passengerNameResolution'] = {
            'passed': false,
            'error': e.toString(),
          };
        }
      }

      final allTestsPassed = results['tests'].values.every((
          test) => test['passed'] == true);
      results['overallSuccess'] = allTestsPassed;

      debugPrint(
          '🧪 Firebase connection test completed. Success: $allTestsPassed');
      return {
        'success': true,
        'results': results,
      };
    } catch (e) {
      debugPrint('❌ Firebase connection test failed: $e');
      return {
        'success': false,
        'error': 'Connection test failed: ${e.toString()}',
        'code': 'TEST_FAILED'
      };
    }
  }
}