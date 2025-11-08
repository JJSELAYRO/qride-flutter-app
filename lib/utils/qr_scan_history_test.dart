import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Test utility to verify QR scan history implementation
class QRScanHistoryTest {
  static const String testUserId = 'test_user_123';
  static const String testUserName = 'Test User';

  /// Test QR scan history recording
  static Future<void> testQRScanHistoryRecording() async {
    if (!kDebugMode) {
      debugPrint('⚠️ QR Scan History Test: Only available in debug mode');
      return;
    }

    debugPrint('🔧 QR Scan History Test: Starting verification...');

    try {
      final firestore = FirebaseFirestore.instance;
      final timestamp = DateTime
          .now()
          .millisecondsSinceEpoch;

      // Test data simulating a QR scan
      final testScanData = {
        'id': 'test_qr_scan_$timestamp',
        'userId': testUserId,
        'userName': testUserName,
        'activityType': 'qr_code_scanned',
        'driverInfo': {
          'name': 'Test Driver',
          'driver_name': 'Test Driver',
          'plateNumber': 'TEST123',
          'plate_number': 'TEST123',
          'mtopNumber': 'PERMIT456',
          'mtop_number': 'PERMIT456',
          'permit': 'PERMIT456',
          'company': 'Test Transport Co.',
          'scanTime': DateTime.now().toIso8601String(),
          'scanSource': 'mobile_qr_scanner_test',
        },
        'generatedMessage': 'QR code scanned for driver Test Driver (Plate: TEST123, MTOP: PERMIT456)',
        'location': {
          'description': 'Test QR Scan Location',
          'coordinates': null,
          'timestamp': DateTime.now().toIso8601String(),
          'source': 'qr_scanner_test',
        },
        'timestamp': DateTime.now().toIso8601String(),
        'messageStatus': 'completed',
        'emergencyContacts': [],
        'incidentType': 'qr_scan_test',
        'synced': false,
      };

      // Test 1: Save to user's personal activities collection
      await firestore
          .collection('users')
          .doc(testUserId)
          .collection('activities')
          .doc(testScanData['id'] as String)
          .set({
        ...testScanData,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'testMarker': 'user_activity_test',
      });

      debugPrint('✅ Test 1: User activity saved successfully');
      debugPrint(
          '   Collection: users/$testUserId/activities/${testScanData['id']}');

      // Test 2: Save to global activities collection
      await firestore
          .collection('activities')
          .doc(testScanData['id'] as String)
          .set({
        ...testScanData,
        'passengerFirebaseUid': testUserId,
        'passengerEmail': 'test@qride.app',
        'globalSyncTimestamp': FieldValue.serverTimestamp(),
        'source': 'mobile_app_qr_scan_test',
        'appVersion': '2.0.0-test',
        'testMarker': 'global_activity_test',
      });

      debugPrint('✅ Test 2: Global activity saved successfully');
      debugPrint('   Collection: activities/${testScanData['id']}');

      // Test 3: Save to ride history collection (web admin view)
      await firestore
          .collection('rideHistory')
          .doc('${testUserId}_$timestamp')
          .set({
        'userId': testUserId,
        'passengerName': testUserName,
        'passengerEmail': 'test@qride.app',
        'passengerPhone': '+1234567890',
        'driverName': 'Test Driver',
        'plateNumber': 'TEST123',
        'permitNumber': 'PERMIT456',
        'rideTime': Timestamp.now(),
        'location': 'Test QR Scan Location',
        'status': 'qr_scanned_test',
        'messageStatus': 'completed',
        'source': 'mobile_qr_scan_test',
        'qrScanData': {
          'rawQRData': '{"driver":"Test Driver","plate":"TEST123","permit":"PERMIT456"}',
          'parsedDriverInfo': {
            'name': 'Test Driver',
            'plate': 'TEST123',
            'permit': 'PERMIT456',
            'company': 'Test Transport Co.',
          },
          'scanTimestamp': DateTime.now().toIso8601String(),
          'scanDevice': 'mobile_app_test',
        },
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'testMarker': 'ride_history_test',
      });

      debugPrint('✅ Test 3: Ride history saved successfully');
      debugPrint('   Collection: rideHistory/${testUserId}_$timestamp');

      debugPrint('🎉 QR Scan History Test: All tests completed successfully!');
      debugPrint('');
      debugPrint('📊 Test Results Summary:');
      debugPrint('   ✅ User Activity History: RECORDED');
      debugPrint('   ✅ Global Activity Monitoring: RECORDED');
      debugPrint('   ✅ Web Admin Ride History: RECORDED');
      debugPrint('');
      debugPrint('🔍 Verification Instructions:');
      debugPrint('   1. Check mobile app Activity History for test entries');
      debugPrint('   2. Check web admin for ride history entries');
      debugPrint(
          '   3. All entries should have "test" markers for identification');

      // Schedule cleanup after 5 minutes
      _scheduleTestDataCleanup(
          testScanData['id'] as String, testUserId, timestamp);
    } catch (e) {
      debugPrint('❌ QR Scan History Test: Error - $e');
    }
  }

  /// Test data retrieval from user's activity history
  static Future<void> testQRScanHistoryRetrieval() async {
    if (!kDebugMode) {
      debugPrint(
          '⚠️ QR Scan History Retrieval Test: Only available in debug mode');
      return;
    }

    debugPrint('🔧 QR Scan History Retrieval Test: Starting...');

    try {
      final firestore = FirebaseFirestore.instance;

      // Test retrieving user's QR scan activities
      final userActivities = await firestore
          .collection('users')
          .doc(testUserId)
          .collection('activities')
          .where('activityType', isEqualTo: 'qr_code_scanned')
          .orderBy('timestamp', descending: true)
          .limit(10)
          .get();

      debugPrint('🔍 User Activities Retrieved: ${userActivities.docs.length}');

      for (final doc in userActivities.docs) {
        final data = doc.data();
        debugPrint('   📱 Activity: ${data['id']}');
        debugPrint('   👤 User: ${data['userName']}');
        debugPrint('   🚗 Driver: ${data['driverInfo']?['name'] ?? 'Unknown'}');
        debugPrint(
            '   🔢 Plate: ${data['driverInfo']?['plateNumber'] ?? 'Unknown'}');
        debugPrint('   📅 Time: ${data['timestamp']}');
        debugPrint('   ---');
      }

      // Test retrieving global activities (admin view)
      final globalActivities = await firestore
          .collection('activities')
          .where('activityType', isEqualTo: 'qr_code_scanned')
          .where('passengerFirebaseUid', isEqualTo: testUserId)
          .orderBy('timestamp', descending: true)
          .limit(10)
          .get();

      debugPrint(
          '🌐 Global Activities Retrieved: ${globalActivities.docs.length}');

      // Test retrieving ride history (web admin view)
      final rideHistory = await firestore
          .collection('rideHistory')
          .where('userId', isEqualTo: testUserId)
          .where('source', isEqualTo: 'mobile_qr_scan_test')
          .orderBy('rideTime', descending: true)
          .limit(10)
          .get();

      debugPrint('📊 Ride History Retrieved: ${rideHistory.docs.length}');

      for (final doc in rideHistory.docs) {
        final data = doc.data();
        debugPrint('   🚗 Driver: ${data['driverName']}');
        debugPrint('   🔢 Plate: ${data['plateNumber']}');
        debugPrint('   👤 Passenger: ${data['passengerName']}');
        debugPrint('   📅 Time: ${data['rideTime']}');
        debugPrint('   ---');
      }

      debugPrint('✅ QR Scan History Retrieval Test: Completed successfully!');
    } catch (e) {
      debugPrint('❌ QR Scan History Retrieval Test: Error - $e');
    }
  }

  /// Schedule cleanup of test data
  static void _scheduleTestDataCleanup(String activityId, String userId,
      int timestamp) {
    Future.delayed(const Duration(minutes: 5), () async {
      try {
        debugPrint('🧹 QR Scan History Test: Cleaning up test data...');

        final firestore = FirebaseFirestore.instance;

        // Clean up user activity
        await firestore
            .collection('users')
            .doc(userId)
            .collection('activities')
            .doc(activityId)
            .delete();

        // Clean up global activity
        await firestore
            .collection('activities')
            .doc(activityId)
            .delete();

        // Clean up ride history
        await firestore
            .collection('rideHistory')
            .doc('${userId}_$timestamp')
            .delete();

        debugPrint('✅ QR Scan History Test: Test data cleaned up successfully');
      } catch (e) {
        debugPrint('⚠️ QR Scan History Test: Cleanup error (non-critical): $e');
      }
    });
  }

  /// Verify collections exist and are accessible
  static Future<void> verifyCollectionAccess() async {
    if (!kDebugMode) {
      debugPrint(
          '⚠️ Collection Access Verification: Only available in debug mode');
      return;
    }

    debugPrint('🔧 Collection Access Verification: Starting...');

    try {
      final firestore = FirebaseFirestore.instance;

      // Test 1: Users collection access
      try {
        await firestore.collection('users').limit(1).get();
        debugPrint('✅ Users collection: ACCESSIBLE');
      } catch (e) {
        debugPrint('❌ Users collection: ERROR - $e');
      }

      // Test 2: Activities collection access
      try {
        await firestore.collection('activities').limit(1).get();
        debugPrint('✅ Activities collection: ACCESSIBLE');
      } catch (e) {
        debugPrint('❌ Activities collection: ERROR - $e');
      }

      // Test 3: RideHistory collection access
      try {
        await firestore.collection('rideHistory').limit(1).get();
        debugPrint('✅ RideHistory collection: ACCESSIBLE');
      } catch (e) {
        debugPrint('❌ RideHistory collection: ERROR - $e');
      }

      debugPrint('🎉 Collection Access Verification: Completed');
    } catch (e) {
      debugPrint('❌ Collection Access Verification: General error - $e');
    }
  }

  /// Run all tests in sequence
  static Future<void> runAllTests() async {
    if (!kDebugMode) {
      debugPrint('⚠️ QR Scan History Tests: Only available in debug mode');
      return;
    }

    debugPrint('🚀 QR Scan History Tests: Starting comprehensive test suite...');
    debugPrint('=========================================================');

    await verifyCollectionAccess();
    debugPrint('');

    await testQRScanHistoryRecording();
    debugPrint('');

    // Wait a moment for data to propagate
    await Future.delayed(const Duration(seconds: 2));

    await testQRScanHistoryRetrieval();
    debugPrint('');

    debugPrint('🏁 QR Scan History Tests: All tests completed!');
    debugPrint('=========================================================');
  }
}

/// Extension to make testing easier from debug console
extension QRScanHistoryTestExtension on Object {
  /// Quick test method - call this from debug console or main app
  static Future<void> testQRScanHistory() async {
    await QRScanHistoryTest.runAllTests();
  }
}