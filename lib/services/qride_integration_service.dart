import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../models/user.dart' as app_user;
import '../models/ride_log.dart';
import '../models/driver.dart';
import '../api/passenger_name_resolver.dart';
import '../services/firebase_admin_service.dart';
import '../examples/passenger_name_implementation_example.dart';

/// 🔥 QRide Integration Service - Complete solution for Firebase operations
/// Handles permissions, passenger name resolution, and all CRUD operations
class QRideIntegrationService {
  static final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth
      .instance;

  /// 🔥 MAIN METHOD: Initialize and test the complete system
  static Future<Map<String, dynamic>> initializeAndTest() async {
    debugPrint('🚀 INITIALIZING QRIDE INTEGRATION SERVICE...');
    debugPrint('=' * 80);

    final results = <String, dynamic>{
      'timestamp': DateTime.now().toIso8601String(),
      'status': 'initializing',
      'tests': <String, dynamic>{},
      'errors': <String>[],
      'warnings': <String>[],
    };

    try {
      // Step 1: Test Firebase Connection
      debugPrint('🔥 Step 1: Testing Firebase Connection...');
      final connectionTest = await FirebaseAdminService
          .testFirebaseConnection();
      results['tests']['firebaseConnection'] = connectionTest;

      if (!connectionTest['success']) {
        results['errors'].add('Firebase connection failed');
      }

      // Step 2: Test Admin Permissions
      debugPrint('🔥 Step 2: Testing Admin Permissions...');
      final isAdmin = await FirebaseAdminService.isCurrentUserAdmin();
      results['tests']['adminPermissions'] = {
        'isAdmin': isAdmin,
        'currentUser': _auth.currentUser?.email,
      };

      // Step 3: Test Passenger Name Resolution
      debugPrint('🔥 Step 3: Testing Passenger Name Resolution...');
      await _testPassengerNameResolution(results);

      // Step 4: Test Driver Operations (if admin)
      if (isAdmin) {
        debugPrint('🔥 Step 4: Testing Driver Operations...');
        await _testDriverOperations(results);
      } else {
        results['warnings'].add('Driver operations skipped - not admin');
      }

      // Step 5: Test Ride Log Operations
      debugPrint('🔥 Step 5: Testing Ride Log Operations...');
      await _testRideLogOperations(results);

      // Step 6: Run Integration Examples
      debugPrint('🔥 Step 6: Running Integration Examples...');
      await _runIntegrationExamples(results);

      // Step 7: Batch Fix Existing Issues
      if (isAdmin) {
        debugPrint('🔥 Step 7: Batch Fixing Existing Issues...');
        await _batchFixExistingIssues(results);
      }

      // Final Status
      final hasErrors = (results['errors'] as List).isNotEmpty;
      results['status'] = hasErrors ? 'completed_with_errors' : 'success';
      results['overallSuccess'] = !hasErrors;

      debugPrint('🎉 QRIDE INTEGRATION SERVICE INITIALIZED!');
      debugPrint('Status: ${results['status']}');
      debugPrint('Errors: ${(results['errors'] as List).length}');
      debugPrint('Warnings: ${(results['warnings'] as List).length}');
    } catch (e) {
      results['status'] = 'failed';
      results['errors'].add('Initialization failed: ${e.toString()}');
      debugPrint('❌ INITIALIZATION FAILED: $e');
    }

    debugPrint('=' * 80);
    return results;
  }

  /// Test passenger name resolution system
  static Future<void> _testPassengerNameResolution(
      Map<String, dynamic> results) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        results['warnings'].add(
            'No authenticated user for passenger name test');
        return;
      }

      // Test with current user
      final realName = await PassengerNameResolver.getPassengerRealName(
          currentUser.uid);
      final details = await PassengerNameResolver.getPassengerDetails(
          currentUser.uid);

      results['tests']['passengerNameResolution'] = {
        'userId': currentUser.uid,
        'realName': realName,
        'details': details,
        'nameResolved': realName != 'Passenger' && realName != 'Unknown User',
        'success': true,
      };

      // Ensure user profile exists
      await _ensureUserProfileExists(currentUser);

      debugPrint('✅ Passenger name resolution test completed');
    } catch (e) {
      results['errors'].add('Passenger name resolution test failed: $e');
      debugPrint('❌ Passenger name resolution test failed: $e');
    }
  }

  /// Test driver CRUD operations
  static Future<void> _testDriverOperations(
      Map<String, dynamic> results) async {
    try {
      // Test getting all drivers
      final driversResult = await FirebaseAdminService.getAllDrivers();

      // Test creating a test driver
      final testDriver = Driver(
        id: 'test_driver_${DateTime
            .now()
            .millisecondsSinceEpoch}',
        fullName: 'Test Driver',
        plateNumber: 'TEST-123',
        businessPermitNumber: 'TEST-PERMIT',
        dateRegistered: DateTime.now(),
        qrCodeData: 'test_qr_data',
        isActive: true,
      );

      final createResult = await FirebaseAdminService.createOrUpdateDriver(
          testDriver);

      // Test updating the driver
      final updatedDriver = testDriver.copyWith(
          fullName: 'Updated Test Driver');
      final updateResult = await FirebaseAdminService.createOrUpdateDriver(
          updatedDriver,
          isUpdate: true
      );

      // Test deleting the driver
      final deleteResult = await FirebaseAdminService.deleteDriver(
          testDriver.id);

      results['tests']['driverOperations'] = {
        'getAllDrivers': driversResult,
        'createDriver': createResult,
        'updateDriver': updateResult,
        'deleteDriver': deleteResult,
        'allSuccessful': driversResult['success'] &&
            createResult['success'] &&
            updateResult['success'] &&
            deleteResult['success'],
      };

      debugPrint('✅ Driver operations test completed');
    } catch (e) {
      results['errors'].add('Driver operations test failed: $e');
      debugPrint('❌ Driver operations test failed: $e');
    }
  }

  /// Test ride log operations with passenger name resolution
  static Future<void> _testRideLogOperations(
      Map<String, dynamic> results) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        results['warnings'].add('No authenticated user for ride log test');
        return;
      }

      // Create test ride log with passenger name resolution
      final rideResult = await FirebaseAdminService
          .saveRideLogWithPassengerName(
        userId: currentUser.uid,
        driverName: 'Test Driver Integration',
        plateNumber: 'INT-TEST',
        permitNumber: 'INT-PERMIT',
        rideTime: DateTime.now(),
        location: 'Integration Test Location',
      );

      // Test getting ride history (admin only)
      Map<String, dynamic>? historyResult;
      if (await FirebaseAdminService.isCurrentUserAdmin()) {
        historyResult = await FirebaseAdminService.getRideHistory(
          limit: 10,
          userId: currentUser.uid,
        );
      }

      results['tests']['rideLogOperations'] = {
        'saveRideLog': rideResult,
        'getRideHistory': historyResult,
        'success': rideResult['success'],
      };

      debugPrint('✅ Ride log operations test completed');
    } catch (e) {
      results['errors'].add('Ride log operations test failed: $e');
      debugPrint('❌ Ride log operations test failed: $e');
    }
  }

  /// Run integration examples
  static Future<void> _runIntegrationExamples(
      Map<String, dynamic> results) async {
    try {
      // Run all passenger name implementation examples
      await PassengerNameImplementationExample.runAllExamples();

      results['tests']['integrationExamples'] = {
        'passengerNameExamples': 'completed',
        'success': true,
      };

      debugPrint('✅ Integration examples completed');
    } catch (e) {
      results['errors'].add('Integration examples failed: $e');
      debugPrint('❌ Integration examples failed: $e');
    }
  }

  /// Batch fix existing issues
  static Future<void> _batchFixExistingIssues(
      Map<String, dynamic> results) async {
    try {
      // Fix unresolved passenger names
      final batchFixResult = await FirebaseAdminService
          .batchFixUnresolvedNames();

      results['tests']['batchFix'] = batchFixResult;

      if (batchFixResult['success']) {
        debugPrint(
            '✅ Batch fix completed: ${batchFixResult['fixedCount']} records fixed');
      } else {
        results['errors'].add('Batch fix failed: ${batchFixResult['error']}');
      }
    } catch (e) {
      results['errors'].add('Batch fix failed: $e');
      debugPrint('❌ Batch fix failed: $e');
    }
  }

  /// Ensure user profile exists in Firestore
  static Future<void> _ensureUserProfileExists(
      firebase_auth.User firebaseUser) async {
    try {
      final user = app_user.User.fromFirebaseUser(firebaseUser);
      await PassengerNameResolver.syncUserProfile(user);
      debugPrint('✅ User profile synced for: ${firebaseUser.email}');
    } catch (e) {
      debugPrint('❌ Failed to ensure user profile exists: $e');
    }
  }

  /// 🔥 COMPLETE QR SCAN WORKFLOW with passenger name resolution
  static Future<Map<String, dynamic>> processQRScanWithPassengerName({
    required String qrData,
    required String userId,
    String? location,
  }) async {
    debugPrint('🔥 PROCESSING QR SCAN WITH PASSENGER NAME RESOLUTION...');

    try {
      // Step 1: Parse QR data to extract driver information
      final rideLog = RideLog.fromQRData(
        userId: userId,
        qrData: qrData,
        scanTime: DateTime.now(),
      );

      // Step 2: Resolve passenger name BEFORE saving
      debugPrint('🔍 Resolving passenger name before saving...');
      final passengerName = await PassengerNameResolver.checkNameBeforeSaving(
          userId);

      // Enhanced name resolution if needed
      String finalPassengerName = passengerName;
      if (passengerName == 'Passenger') {
        final details = await PassengerNameResolver.getPassengerDetails(userId);
        finalPassengerName = details['name'] ?? 'Passenger';
      }

      // Step 3: Save ride log with resolved passenger name
      final saveResult = await FirebaseAdminService
          .saveRideLogWithPassengerName(
        userId: userId,
        driverName: rideLog.driverName,
        plateNumber: rideLog.plateNumber,
        permitNumber: rideLog.mtopNumber,
        rideTime: rideLog.rideStartTime,
        location: location,
      );

      if (saveResult['success']) {
        debugPrint(
            '✅ QR scan processed successfully with passenger name: $finalPassengerName');

        return {
          'success': true,
          'message': 'QR scan processed successfully',
          'passengerName': finalPassengerName,
          'driverName': rideLog.driverName,
          'plateNumber': rideLog.plateNumber,
          'rideTime': rideLog.rideStartTime.toIso8601String(),
          'rideHistoryId': saveResult['rideHistoryId'],
          'nameResolved': finalPassengerName != 'Passenger' &&
              finalPassengerName != 'Unknown User',
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to save ride log',
          'details': saveResult,
        };
      }
    } catch (e) {
      debugPrint('❌ QR scan processing failed: $e');
      return {
        'success': false,
        'error': 'QR scan processing failed: ${e.toString()}',
      };
    }
  }

  /// 🔥 ADMIN DASHBOARD DATA with resolved passenger names
  static Future<Map<String, dynamic>> getAdminDashboardData({
    int daysBack = 7,
    int limit = 100,
  }) async {
    try {
      // Check admin permissions
      if (!await FirebaseAdminService.isCurrentUserAdmin()) {
        return {
          'success': false,
          'error': 'Admin access required',
          'code': 'PERMISSION_DENIED'
        };
      }

      final endDate = DateTime.now();
      final startDate = endDate.subtract(Duration(days: daysBack));

      // Get recent ride history
      final rideHistoryResult = await FirebaseAdminService.getRideHistory(
        limit: limit,
        startDate: startDate,
        endDate: endDate,
      );

      // Get driver statistics
      final driversResult = await FirebaseAdminService.getAllDrivers();

      // Calculate statistics
      final rides = rideHistoryResult['rides'] as List? ?? [];
      final unresolvedCount = rideHistoryResult['unresolvedCount'] as int? ?? 0;
      final totalRides = rides.length;
      final resolvedCount = totalRides - unresolvedCount;

      // Group by passenger names to identify most frequent users
      final passengerStats = <String, int>{};
      final driverStats = <String, int>{};

      for (final ride in rides) {
        final passengerName = ride['passengerName'] ?? 'Unknown';
        final driverName = ride['driverName'] ?? 'Unknown Driver';

        passengerStats[passengerName] =
            (passengerStats[passengerName] ?? 0) + 1;
        driverStats[driverName] = (driverStats[driverName] ?? 0) + 1;
      }

      return {
        'success': true,
        'dashboardData': {
          'period': {
            'startDate': startDate.toIso8601String(),
            'endDate': endDate.toIso8601String(),
            'daysBack': daysBack,
          },
          'rideStatistics': {
            'totalRides': totalRides,
            'resolvedNames': resolvedCount,
            'unresolvedNames': unresolvedCount,
            'resolutionRate': totalRides > 0 ? (resolvedCount / totalRides *
                100).round() : 0,
          },
          'topPassengers': _getTopEntries(passengerStats, 10),
          'topDrivers': _getTopEntries(driverStats, 10),
          'recentRides': rides.take(20).toList(),
          'drivers': driversResult['drivers'] ?? [],
          'driverCount': driversResult['count'] ?? 0,
        },
        'metadata': {
          'generatedAt': DateTime.now().toIso8601String(),
          'hasUnresolvedNames': unresolvedCount > 0,
          'needsBatchFix': unresolvedCount > 10,
        }
      };
    } catch (e) {
      debugPrint('❌ Failed to get admin dashboard data: $e');
      return {
        'success': false,
        'error': 'Failed to get dashboard data: ${e.toString()}',
      };
    }
  }

  /// Helper to get top entries from a statistics map
  static List<Map<String, dynamic>> _getTopEntries(Map<String, int> stats,
      int limit) {
    final entries = stats.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));

    return entries.take(limit).map((entry) =>
    {
      'name': entry.key,
      'count': entry.value,
    }).toList();
  }

  /// 🔥 COMPREHENSIVE HEALTH CHECK
  static Future<Map<String, dynamic>> performHealthCheck() async {
    debugPrint('🏥 PERFORMING COMPREHENSIVE HEALTH CHECK...');

    final healthResults = <String, dynamic>{
      'timestamp': DateTime.now().toIso8601String(),
      'overallHealth': 'unknown',
      'checks': <String, dynamic>{},
      'recommendations': <String>[],
    };

    try {
      // Firebase connectivity
      final connectionTest = await FirebaseAdminService
          .testFirebaseConnection();
      healthResults['checks']['firebaseConnection'] = connectionTest;

      // Passenger name resolution
      final currentUser = _auth.currentUser;
      if (currentUser != null) {
        final nameTest = await PassengerNameResolver.getPassengerDetails(
            currentUser.uid);
        healthResults['checks']['passengerNameResolution'] = {
          'success': nameTest['success'],
          'nameResolved': nameTest['name'] != 'Passenger',
          'source': nameTest['source'],
        };
      }

      // Admin permissions (if applicable)
      final isAdmin = await FirebaseAdminService.isCurrentUserAdmin();
      healthResults['checks']['adminPermissions'] = {
        'isAdmin': isAdmin,
        'userEmail': currentUser?.email,
      };

      // Check for unresolved passenger names (admin only)
      if (isAdmin) {
        final historyResult = await FirebaseAdminService.getRideHistory(
            limit: 50);
        if (historyResult['success']) {
          final unresolvedCount = historyResult['unresolvedCount'] as int;
          healthResults['checks']['unresolvedNames'] = {
            'count': unresolvedCount,
            'needsAttention': unresolvedCount > 0,
          };

          if (unresolvedCount > 10) {
            healthResults['recommendations'].add(
                'Run batch fix for unresolved passenger names');
          }
        }
      }

      // Overall health assessment
      final allChecks = healthResults['checks'] as Map<String, dynamic>;
      final failedChecks = allChecks.values.where((check) {
        if (check is Map<String, dynamic>) {
          return check.containsKey('success') && check['success'] != true;
        }
        return false;
      }).length;

      if (failedChecks == 0) {
        healthResults['overallHealth'] = 'excellent';
      } else if (failedChecks <= 2) {
        healthResults['overallHealth'] = 'good';
        healthResults['recommendations'].add('Address failed health checks');
      } else {
        healthResults['overallHealth'] = 'needs_attention';
        healthResults['recommendations'].add('Multiple systems need attention');
      }

      debugPrint('🏥 Health check completed: ${healthResults['overallHealth']}');
      return healthResults;
    } catch (e) {
      healthResults['overallHealth'] = 'critical';
      healthResults['error'] = e.toString();
      debugPrint('❌ Health check failed: $e');
      return healthResults;
    }
  }

  /// 🔥 QUICK SETUP for new installations
  static Future<Map<String, dynamic>> quickSetup() async {
    debugPrint('⚡ RUNNING QUICK SETUP...');

    final setupResults = <String, dynamic>{
      'timestamp': DateTime.now().toIso8601String(),
      'steps': <String, dynamic>{},
      'success': false,
    };

    try {
      // Step 1: Initialize Firebase connection
      final connectionTest = await FirebaseAdminService
          .testFirebaseConnection();
      setupResults['steps']['firebaseConnection'] = connectionTest;

      // Step 2: Ensure current user profile exists
      final currentUser = _auth.currentUser;
      if (currentUser != null) {
        await _ensureUserProfileExists(currentUser);
        setupResults['steps']['userProfile'] =
        {'success': true, 'userId': currentUser.uid};
      }

      // Step 3: Test passenger name resolution
      if (currentUser != null) {
        final nameTest = await PassengerNameResolver.getPassengerRealName(
            currentUser.uid);
        setupResults['steps']['nameResolution'] = {
          'success': true,
          'resolvedName': nameTest,
          'nameResolved': nameTest != 'Passenger',
        };
      }

      // Step 4: Run a quick integration test
      await PassengerNameImplementationExample
          .exampleRideLogWithNameResolution();
      setupResults['steps']['integrationTest'] = {'success': true};

      setupResults['success'] = true;
      debugPrint('⚡ Quick setup completed successfully!');
    } catch (e) {
      setupResults['error'] = e.toString();
      debugPrint('❌ Quick setup failed: $e');
    }

    return setupResults;
  }
}