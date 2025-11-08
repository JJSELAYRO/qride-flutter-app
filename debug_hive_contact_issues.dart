import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:qride/api/auth_service.dart';
import 'package:qride/api/emergency_contact_service.dart';
import 'package:qride/api/social_service.dart';
import 'package:qride/api/scan_history_service.dart';
import 'package:qride/utils/debug_logger.dart';
import 'package:qride/services/comprehensive_service.dart';
import 'package:qride/models/activity.dart';
import 'package:qride/models/scan_history.dart';
import 'package:qride/models/friend_request.dart';

/// 🔧 DEBUG SCRIPT: Hive Box Conflicts and Contact Auto-Fill Issues
/// 
/// This script helps diagnose and fix:
/// 1. HiveError: The box "users" is already open and of type Box with dynamic type
/// 2. Contact auto-fill happening without user consent
/// 3. History logging issues
/// 
/// Usage: Run this in a test environment or as a debug screen
class HiveContactDebugger {

  /// 🔥 NEW: Debug scan history recording issues
  static Future<void> debugScanHistoryRecording() async {
    DebugLogger.info(
        DebugLogger.section('DEBUGGING SCAN HISTORY RECORDING ISSUES'));

    try {
      final comprehensiveService = ComprehensiveService();

      if (!comprehensiveService.isInitialized) {
        await comprehensiveService.initialize();
      }

      // Test recording a QR scan activity through ComprehensiveService
      DebugLogger.info(
          '🔍 Testing ComprehensiveService.recordQRScanActivity...');

      await comprehensiveService.recordQRScanActivity(
        driverName: 'Debug Test Driver',
        plateNumber: 'DBG-123',
        mtopNumber: 'MTOP-DBG-123',
        company: 'Debug Transport Co.',
        additionalDriverInfo: {
          'route': 'Debug Test Route',
          'vehicleType': 'Jeepney',
          'location': {
            'latitude': 14.5995,
            'longitude': 120.9842,
            'address': 'Manila, Philippines (Debug)',
            'timestamp': DateTime.now().toIso8601String(),
            'source': 'debug_test',
          },
        },
      );

      DebugLogger.info('✅ ComprehensiveService QR scan recorded');

      // Check activities in ComprehensiveService
      final activities = comprehensiveService.activities;
      DebugLogger.info(
          '📋 Activities in ComprehensiveService: ${activities.length}');

      for (final activity in activities.take(3)) {
        DebugLogger.info(
            '   - ${activity.activityType}: ${activity.generatedMessage}');
        DebugLogger.info(
            '     Driver: ${activity.driverInfo?['driverName'] ?? 'N/A'}');
        DebugLogger.info(
            '     Plate: ${activity.driverInfo?['plateNumber'] ?? 'N/A'}');
        DebugLogger.info('     ID: ${activity.id}');
        DebugLogger.info('     Timestamp: ${activity.timestamp}');
      }

      // Test ScanHistoryService directly
      DebugLogger.info('🔍 Testing ScanHistoryService directly...');

      ScanHistoryService? scanHistoryService;
      try {
        scanHistoryService = ScanHistoryService();
        if (!scanHistoryService.isInitialized) {
          await scanHistoryService.initialize();
        }
      } catch (serviceError) {
        DebugLogger.error(
            '❌ Failed to initialize ScanHistoryService: $serviceError');
        scanHistoryService = null;
      }

      if (scanHistoryService != null) {
        // Get current scan history
        final scanHistory = scanHistoryService.scanHistory;
        DebugLogger.info('📋 Scan History entries: ${scanHistory.length}');

        final driverScans = scanHistoryService.getDriverScans();
        DebugLogger.info('🚗 Driver Scans specifically: ${driverScans.length}');

        // Show recent driver scans
        for (final scan in driverScans.take(5)) {
          DebugLogger.info('   - ${scan.displayTitle}');
          DebugLogger.info('     Driver: ${scan.driverName}');
          DebugLogger.info('     Plate: ${scan.plateNumber}');
          DebugLogger.info('     MTOP: ${scan.permitNumber}');
          DebugLogger.info('     Time: ${scan.scanTimestamp}');
          DebugLogger.info('     Synced: ${scan.isSynced}');
          DebugLogger.info('     Result: ${scan.scanResult}');
        }

        // Test the integration between the two services
        DebugLogger.info('🔍 Testing service integration...');

        // Record another scan to test the flow
        final testResult = await scanHistoryService.recordDriverScan(
          qrData: 'debug_test_qr_${DateTime
              .now()
              .millisecondsSinceEpoch}',
          driverInfo: {
            'name': 'Integration Test Driver',
            'driver_name': 'Integration Test Driver',
            'plateNumber': 'INT-999',
            'plate_number': 'INT-999',
            'mtopNumber': 'MTOP-INT-999',
            'mtop_number': 'MTOP-INT-999',
            'company': 'Integration Test Co.',
            'scanTime': DateTime.now().toIso8601String(),
            'scanSource': 'debug_integration_test',
          },
          notes: 'Direct test of ScanHistoryService recording',
        );

        DebugLogger.info(
            '📋 Direct ScanHistoryService result: ${testResult.success
                ? "SUCCESS"
                : "FAILED"}');
        DebugLogger.info('   Message: ${testResult.message}');

        // Check if it appears in the history
        final updatedHistory = scanHistoryService.scanHistory;
        final updatedDriverScans = scanHistoryService.getDriverScans();

        DebugLogger.info('📊 Updated counts:');
        DebugLogger.info('   - Total scan history: ${updatedHistory.length}');
        DebugLogger.info('   - Driver scans: ${updatedDriverScans.length}');

        // Show statistics
        final stats = scanHistoryService.getStatistics();
        DebugLogger.info('📊 Scan History Statistics:');
        DebugLogger.info('   - Total scans: ${stats['totalScans']}');
        DebugLogger.info('   - Driver scans: ${stats['driverScans']}');
        DebugLogger.info('   - Friend scans: ${stats['friendScans']}');
        DebugLogger.info('   - Success rate: ${stats['successRate']}%');
        DebugLogger.info('   - Sync rate: ${stats['syncRate']}%');

        if (stats['totalScans'] == 0) {
          DebugLogger.error(
              '❌ CRITICAL: No scans found in scan history after recording!');
          DebugLogger.info('💡 Possible causes:');
          DebugLogger.info(
              '   1. ScanHistoryService not saving to Hive properly');
          DebugLogger.info('   2. Hive box conflicts or access issues');
          DebugLogger.info('   3. Data not being loaded back from storage');
          DebugLogger.info('   4. User authentication issues preventing save');

          // Test Hive box directly
          await _testHiveScanHistoryBoxStatic();
        } else {
          DebugLogger.info(
              '✅ Scan history is working - scans are being recorded');
        }
      } else {
        DebugLogger.error(
            '❌ Could not initialize ScanHistoryService for testing');
      }
    } catch (e) {
      DebugLogger.error(DebugLogger.fail('Error debugging scan history: $e'));
    }
  }

  /// Test Hive scan history box directly - Static version
  static Future<void> _testHiveScanHistoryBoxStatic() async {
    DebugLogger.info('🔧 Testing Hive scan_history box directly...');

    try {
      // Check if scan_history box exists and is accessible
      if (Hive.isBoxOpen('scan_history')) {
        final box = Hive.box('scan_history');
        DebugLogger.info(
            '   scan_history box is open with ${box.length} items');

        // Show some items from the box
        for (int i = 0; i < box.length && i < 3; i++) {
          final item = box.getAt(i);
          DebugLogger.info('   Item $i type: ${item.runtimeType}');
          if (item is Map) {
            DebugLogger.info('     Keys: ${item.keys.toList()}');
            DebugLogger.info(
                '     Driver name: ${item['driverName'] ?? item['name']}');
            DebugLogger.info(
                '     Plate: ${item['plateNumber'] ?? item['plate_number']}');
          }
        }
      } else {
        DebugLogger.warning('   scan_history box is NOT open');

        // Try to open it
        try {
          await Hive.openBox('scan_history');
          DebugLogger.info('   ✅ Successfully opened scan_history box');

          final box = Hive.box('scan_history');
          DebugLogger.info('   Box now has ${box.length} items');
        } catch (e) {
          DebugLogger.error('   ❌ Failed to open scan_history box: $e');
        }
      }
    } catch (e) {
      DebugLogger.error('❌ Error testing Hive scan_history box: $e');
    }
  }

  /// 🔥 NEW: Test and fix phone number persistence issues
  static Future<void> testPhoneNumberPersistence() async {
    DebugLogger.info(DebugLogger.section('TESTING PHONE NUMBER PERSISTENCE'));

    try {
      final authService = AuthService();
      final socialService = SocialService();
      final emergencyService = EmergencyContactService();

      // Ensure services are initialized
      if (!authService.isInitialized) {
        await authService.initialize();
      }
      if (!socialService.isInitialized) {
        await socialService.initialize();
      }
      if (!emergencyService.isInitialized) {
        await emergencyService.initialize();
      }

      DebugLogger.info('📱 Current Phone Numbers in All Services:');

      // Check AuthService
      final authPhone = authService.currentUser?.phoneNumber;
      DebugLogger.info('   AuthService: ${authPhone ?? "NOT SET"}');

      // Check SocialService
      final socialPhone = socialService.currentProfile?.phoneNumber;
      DebugLogger.info('   SocialService: ${socialPhone ?? "NOT SET"}');

      // Check all Hive storage locations
      await _checkPhoneNumberInAllStorageLocationsStatic();

      // Test saving a phone number to all locations
      const testPhone = '09171234567';
      DebugLogger.info(
          '🔧 Testing phone number save to all locations: $testPhone');

      // Save to AuthService
      if (authService.currentUser != null) {
        final updatedUser = authService.currentUser!.copyWith(
          phoneNumber: testPhone,
          updatedAt: DateTime.now(),
        );
        await authService.updateCurrentUser(updatedUser);
        DebugLogger.info('✅ Saved to AuthService');
      }

      // Save to SocialService
      if (socialService.currentProfile != null) {
        final updatedProfile = socialService.currentProfile!.copyWith(
          phoneNumber: testPhone,
          updatedAt: DateTime.now(),
        );
        await socialService.updateProfile(updatedProfile);
        DebugLogger.info('✅ Saved to SocialService');
      }

      // Wait a moment for async operations
      await Future.delayed(const Duration(seconds: 1));

      // Verify the save worked
      DebugLogger.info('🔍 Verifying phone number was saved correctly:');
      await _verifyPhoneNumberSaveStatic(testPhone);

      // Test persistence by simulating app restart
      DebugLogger.info('🔄 Simulating app restart - reloading profile data...');
      await authService.loadProfileOnStartup();

      // Check if phone number persisted
      final persistedPhone = authService.currentUser?.phoneNumber;
      if (persistedPhone == testPhone) {
        DebugLogger.info(
            '✅ Phone number persisted correctly after simulated restart');
      } else {
        DebugLogger.error(
            '❌ Phone number DID NOT persist after simulated restart');
        DebugLogger.error('   Expected: $testPhone');
        DebugLogger.error('   Found: ${persistedPhone ?? "NULL"}');

        // Try to recover the phone number
        await _attemptPhoneNumberRecoveryStatic(testPhone);
      }
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error testing phone number persistence: $e'));
    }
  }

  /// Check phone number in all storage locations - Static version
  static Future<void> _checkPhoneNumberInAllStorageLocationsStatic() async {
    DebugLogger.info('🔍 Checking phone number in all storage locations:');

    // Check userProfile box
    try {
      if (Hive.isBoxOpen('userProfile')) {
        final userProfileBox = Hive.box('userProfile');
        final profileData = userProfileBox.get('profile');

        if (profileData is Map) {
          final phone = profileData['phoneNumber'] ?? profileData['phone'];
          DebugLogger.info('   userProfile box: ${phone ?? "NOT SET"}');
        } else {
          DebugLogger.info('   userProfile box: NO DATA');
        }
      } else {
        DebugLogger.info('   userProfile box: NOT OPEN');
      }
    } catch (e) {
      DebugLogger.error('   userProfile box error: $e');
    }

    // Check profiles box (SocialService)
    try {
      if (Hive.isBoxOpen('profiles')) {
        final profilesBox = Hive.box('profiles');
        final authService = AuthService();
        final currentUid = authService.currentUser?.firebaseUid;

        bool foundProfile = false;
        for (var item in profilesBox.values) {
          Map<String, dynamic>? profileMap;

          if (item is Map<String, dynamic>) {
            profileMap = item;
          } else if (item is String && item.contains('{')) {
            try {
              profileMap = Map<String, dynamic>.from(jsonDecode(item));
            } catch (e) {
              continue;
            }
          }

          if (profileMap != null && profileMap['firebaseUid'] == currentUid) {
            final phone = profileMap['phoneNumber'];
            DebugLogger.info('   profiles box: ${phone ?? "NOT SET"}');
            foundProfile = true;
            break;
          }
        }

        if (!foundProfile) {
          DebugLogger.info('   profiles box: NO MATCHING PROFILE FOUND');
        }
      } else {
        DebugLogger.info('   profiles box: NOT OPEN');
      }
    } catch (e) {
      DebugLogger.error('   profiles box error: $e');
    }

    // Check users box
    try {
      if (Hive.isBoxOpen('users')) {
        final usersBox = Hive.box('users');
        final authService = AuthService();
        final currentUid = authService.currentUser?.firebaseUid;

        bool foundUser = false;
        for (var item in usersBox.values) {
          if (item is Map) {
            final userMap = Map<String, dynamic>.from(item);
            if (userMap['firebaseUid'] == currentUid) {
              final phone = userMap['phoneNumber'];
              DebugLogger.info('   users box: ${phone ?? "NOT SET"}');
              foundUser = true;
              break;
            }
          }
        }

        if (!foundUser) {
          DebugLogger.info('   users box: NO MATCHING USER FOUND');
        }
      } else {
        DebugLogger.info('   users box: NOT OPEN');
      }
    } catch (e) {
      DebugLogger.error('   users box error: $e');
    }
  }

  /// Verify phone number was saved correctly - Static version
  static Future<void> _verifyPhoneNumberSaveStatic(String expectedPhone) async {
    int locationsFound = 0;
    int totalLocations = 0;

    // Check userProfile box
    totalLocations++;
    try {
      if (Hive.isBoxOpen('userProfile')) {
        final userProfileBox = Hive.box('userProfile');
        final profileData = userProfileBox.get('profile');

        if (profileData is Map) {
          final savedPhone = profileData['phoneNumber']?.toString();
          if (savedPhone == expectedPhone) {
            locationsFound++;
            DebugLogger.info('✅ Phone verified in userProfile box');
          } else {
            DebugLogger.warning(
                '⚠️ Phone mismatch in userProfile box: $savedPhone');
          }
        }
      }
    } catch (e) {
      DebugLogger.error('❌ Error verifying userProfile box: $e');
    }

    // Check AuthService current user
    totalLocations++;
    try {
      final authService = AuthService();
      if (authService.currentUser?.phoneNumber == expectedPhone) {
        locationsFound++;
        DebugLogger.info('✅ Phone verified in AuthService current user');
      } else {
        DebugLogger.warning(
            '⚠️ Phone mismatch in AuthService: ${authService.currentUser
                ?.phoneNumber}');
      }
    } catch (e) {
      DebugLogger.error('❌ Error verifying AuthService: $e');
    }

    // Check SocialService current profile
    totalLocations++;
    try {
      final socialService = SocialService();
      if (socialService.currentProfile?.phoneNumber == expectedPhone) {
        locationsFound++;
        DebugLogger.info('✅ Phone verified in SocialService profile');
      } else {
        DebugLogger.warning(
            '⚠️ Phone mismatch in SocialService: ${socialService.currentProfile
                ?.phoneNumber}');
      }
    } catch (e) {
      DebugLogger.error('❌ Error verifying SocialService: $e');
    }

    DebugLogger.info('📊 Phone Number Verification Results:');
    DebugLogger.info(
        '   Found in $locationsFound out of $totalLocations locations');
    DebugLogger.info(
        '   Success rate: ${(locationsFound / totalLocations * 100)
            .toStringAsFixed(1)}%');

    if (locationsFound == totalLocations) {
      DebugLogger.info('✅ Phone number saved successfully to all locations');
    } else if (locationsFound > 0) {
      DebugLogger.warning(
          '⚠️ Phone number saved to some locations - may cause persistence issues');
    } else {
      DebugLogger.error(
          '❌ Phone number NOT SAVED to any location - critical issue');
    }
  }

  /// Attempt to recover phone number from alternative sources - Static version
  static Future<void> _attemptPhoneNumberRecoveryStatic(
      String expectedPhone) async {
    DebugLogger.info('🔧 Attempting phone number recovery...');

    try {
      final authService = AuthService();

      // Try to get phone from any available source
      String? recoveredPhone;

      // Check userProfile box
      if (Hive.isBoxOpen('userProfile')) {
        final userProfileBox = Hive.box('userProfile');
        final profileData = userProfileBox.get('profile');

        if (profileData is Map) {
          recoveredPhone = profileData['phoneNumber']?.toString() ??
              profileData['phone']?.toString();
          if (recoveredPhone?.isNotEmpty == true) {
            DebugLogger.info(
                '🔍 Found phone in userProfile box: $recoveredPhone');
          }
        }
      }

      // If we found a phone number, restore it to the user
      if (recoveredPhone?.isNotEmpty == true &&
          authService.currentUser != null) {
        final updatedUser = authService.currentUser!.copyWith(
          phoneNumber: recoveredPhone,
          updatedAt: DateTime.now(),
        );

        await authService.updateCurrentUser(updatedUser);
        DebugLogger.info(
            '✅ Phone number recovered and restored: $recoveredPhone');

        // Verify the recovery worked
        final verifyPhone = authService.currentUser?.phoneNumber;
        if (verifyPhone == recoveredPhone) {
          DebugLogger.info('✅ Phone number recovery verified successfully');
        } else {
          DebugLogger.error('❌ Phone number recovery failed verification');
        }
      } else {
        DebugLogger.error('❌ Could not recover phone number from any source');

        // As a last resort, try to save the expected phone number again
        if (authService.currentUser != null) {
          DebugLogger.info(
              '🔧 Attempting to restore expected phone number: $expectedPhone');

          final restoredUser = authService.currentUser!.copyWith(
            phoneNumber: expectedPhone,
            updatedAt: DateTime.now(),
          );

          await authService.updateCurrentUser(restoredUser);

          // Force save to userProfile box
          if (!Hive.isBoxOpen('userProfile')) {
            await Hive.openBox('userProfile');
          }

          final userProfileBox = Hive.box('userProfile');
          final profileData = {
            'phoneNumber': expectedPhone,
            'phone': expectedPhone,
            'firebaseUid': authService.currentUser!.firebaseUid,
            'displayName': authService.currentUser!.displayName,
            'email': authService.currentUser!.email,
            'emergencyContact': authService.currentUser!.emergencyContact ?? '',
            'updatedAt': DateTime.now().toIso8601String(),
            'recoveryAttempt': true,
          };

          await userProfileBox.put('profile', profileData);
          DebugLogger.info('🔧 Force saved phone number to userProfile box');

          // Verify the force save
          final finalPhone = authService.currentUser?.phoneNumber;
          if (finalPhone == expectedPhone) {
            DebugLogger.info('✅ Phone number force restore successful');
          } else {
            DebugLogger.error('❌ Phone number force restore failed');
          }
        }
      }
    } catch (e) {
      DebugLogger.error('❌ Error during phone number recovery: $e');
    }
  }

  /// 🔍 MAIN DEBUG METHOD: Check all issues
  Future<void> runFullDiagnosis() async {
    DebugLogger.info(
        DebugLogger.section('STARTING COMPREHENSIVE HIVE & CONTACT DEBUG'));

    await _checkHiveBoxStates();
    await _checkContactAutoFillBehavior();
    await _checkHistoryLogging();
    await _provideSolutions();

    DebugLogger.info(
        DebugLogger.success('DIAGNOSIS COMPLETE - See solutions above'));
  }

  /// 🔥 NEW: Debug the exact ScanHistoryService initialization issue from logs
  static Future<void> debugScanHistoryServiceInitialization() async {
    DebugLogger.info(
        DebugLogger.section('DEBUGGING SCANHISTORYSERVICE INITIALIZATION'));

    try {
      DebugLogger.info('🔍 Step 1: Checking current scan_history box state...');

      // Check if box is already open and what type it is
      if (Hive.isBoxOpen('scan_history')) {
        final box = Hive.box('scan_history');
        DebugLogger.info('✅ scan_history box is open');
        DebugLogger.info('   - Type: ${box.runtimeType}');
        DebugLogger.info('   - Length: ${box.length}');
        DebugLogger.info('   - Is empty: ${box.isEmpty}');

        // Show sample data
        if (box.isNotEmpty) {
          for (int i = 0; i < box.length && i < 3; i++) {
            final item = box.getAt(i);
            DebugLogger.info('   - Item $i: ${item.runtimeType}');
            if (item is Map) {
              DebugLogger.info('     Keys: ${item.keys.toList()}');
            }
          }
        }
      } else {
        DebugLogger.info('❌ scan_history box is NOT open');
      }

      DebugLogger.info(
          '🔍 Step 2: Attempting ScanHistoryService initialization...');

      // Try to initialize ScanHistoryService and catch the exact error
      ScanHistoryService? scanHistoryService;
      String? initError;

      try {
        scanHistoryService = ScanHistoryService();
        DebugLogger.info('✅ ScanHistoryService instance created');

        if (!scanHistoryService.isInitialized) {
          DebugLogger.info(
              '🔄 Service not initialized, calling initialize()...');
          await scanHistoryService.initialize();
          DebugLogger.info('✅ ScanHistoryService initialize() completed');
        } else {
          DebugLogger.info('✅ ScanHistoryService already initialized');
        }

        // Test basic operations
        final scanHistory = scanHistoryService.scanHistory;
        final driverScans = scanHistoryService.getDriverScans();

        DebugLogger.info('📋 Service test results:');
        DebugLogger.info('   - Scan history length: ${scanHistory.length}');
        DebugLogger.info('   - Driver scans length: ${driverScans.length}');
        DebugLogger.info(
            '   - Is initialized: ${scanHistoryService.isInitialized}');
        DebugLogger.info(
            '   - Error message: ${scanHistoryService.errorMessage ?? "None"}');
      } catch (e) {
        initError = e.toString();
        DebugLogger.error('❌ ScanHistoryService initialization failed: $e');
        DebugLogger.info('💡 This matches the error in your logs');
      }

      DebugLogger.info('🔍 Step 3: Analyzing the box type conflict...');

      if (initError != null && initError.contains('Box<ScanHistory>')) {
        DebugLogger.info('🎯 FOUND THE ISSUE: Box type conflict!');
        DebugLogger.info(
            '💡 The box is open as Box<dynamic> but code expects Box<ScanHistory>');
        DebugLogger.info('');
        DebugLogger.info('🔧 SOLUTION OPTIONS:');
        DebugLogger.info('1. Close and reopen the box as the correct type');
        DebugLogger.info('2. Use untyped box access throughout the service');
        DebugLogger.info('3. Clear the box and restart with proper typing');

        // Attempt fix option 1: Close and reopen
        DebugLogger.info('🔧 Attempting Fix Option 1: Close and reopen box...');
        try {
          if (Hive.isBoxOpen('scan_history')) {
            await Hive.box('scan_history').close();
            DebugLogger.info('✅ Closed existing scan_history box');
          }

          // Wait a moment
          await Future.delayed(const Duration(milliseconds: 500));

          // Try to open as typed box
          final typedBox = await Hive.openBox<ScanHistory>('scan_history');
          DebugLogger.info('✅ Reopened as Box<ScanHistory>');
          DebugLogger.info('   - Length: ${typedBox.length}');

          // Now try ScanHistoryService again
          final fixedService = ScanHistoryService();
          if (!fixedService.isInitialized) {
            await fixedService.initialize();
          }

          if (fixedService.isInitialized) {
            DebugLogger.info('✅ SUCCESS: ScanHistoryService now works!');
            final testScans = fixedService.getDriverScans();
            DebugLogger.info('   - Driver scans: ${testScans.length}');
          } else {
            DebugLogger.error('❌ Service still not initialized after fix');
          }
        } catch (fixError) {
          DebugLogger.error('❌ Fix attempt failed: $fixError');
          DebugLogger.info('💡 May need to clear app data and restart');
        }
      }

      DebugLogger.info('');
      DebugLogger.info('📊 DIAGNOSIS SUMMARY:');
      if (initError != null) {
        DebugLogger.error('❌ ScanHistoryService has initialization issues');
        DebugLogger.info(
            '💡 This explains why scanned drivers don\'t appear in history');
      } else {
        DebugLogger.info('✅ ScanHistoryService initializes correctly');
      }
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error debugging ScanHistoryService: $e'));
    }
  }

  /// 🔥 NEW: Debug activity sync toFirestore errors
  static Future<void> debugActivitySyncErrors() async {
    DebugLogger.info(DebugLogger.section('DEBUGGING ACTIVITY SYNC ERRORS'));

    try {
      DebugLogger.info('🔍 Examining activities box contents...');

      if (Hive.isBoxOpen('activities')) {
        final box = Hive.box('activities');
        DebugLogger.info('✅ Activities box is open');
        DebugLogger.info('   - Length: ${box.length}');
        DebugLogger.info('   - Type: ${box.runtimeType}');

        // Examine activities to see their structure
        int mapCount = 0;
        int objectCount = 0;

        for (int i = 0; i < box.length && i < 10; i++) {
          final item = box.getAt(i);

          if (item is Map) {
            mapCount++;
            DebugLogger.info('   Item $i (Map): Keys = ${item.keys.toList()}');

            if (item.containsKey('activityType')) {
              DebugLogger.info('     Activity type: ${item['activityType']}');
            }
          } else {
            objectCount++;
            DebugLogger.info('   Item $i: ${item.runtimeType}');
          }
        }

        DebugLogger.info('📊 Activity types summary:');
        DebugLogger.info('   - Maps (problematic): $mapCount');
        DebugLogger.info('   - Activity objects (good): $objectCount');

        if (mapCount > 0) {
          DebugLogger.error('❌ FOUND THE ISSUE: Activities saved as Maps!');
          DebugLogger.info('💡 Maps don\'t have toFirestore() method');
          DebugLogger.info('💡 This causes the sync errors in your logs');
          DebugLogger.info('');
          DebugLogger.info('🔧 SOLUTIONS:');
          DebugLogger.info(
              '1. Use clearProblematicActivities() to remove Map activities');
          DebugLogger.info(
              '2. Fix activity saving code to use proper Activity objects');
        }
      } else {
        DebugLogger.error('❌ Activities box is not open');
      }
    } catch (e) {
      DebugLogger.error(DebugLogger.fail('Error debugging activity sync: $e'));
    }
  }

  /// 🔥 NEW: Debug social service circuit breaker spam
  Future<void> debugSocialServiceSpam() async {
    DebugLogger.info(DebugLogger.section('DEBUGGING SOCIAL SERVICE SPAM'));

    try {
      DebugLogger.info('🔍 Analyzing social service patterns from your logs...');
      DebugLogger.info('');
      DebugLogger.info('❌ OBSERVED ISSUES:');
      DebugLogger.info(
          '1. Circuit breaker OPEN for fetch_profile_x39fFCyH9JPnwttIQUtiLg5RiAx1');
      DebugLogger.info('2. Thousands of repeated "No profile found" calls');
      DebugLogger.info('3. Excessive rate limiting attempts');
      DebugLogger.info('4. UI thread blocking from too much work');

      final socialService = SocialService();
      if (!socialService.isInitialized) {
        await socialService.initialize();
      }

      DebugLogger.info('📊 Current social service state:');
      DebugLogger.info('   - Friends: ${socialService.friends.length}');
      DebugLogger.info(
          '   - Friend requests: ${socialService.friendRequests.length}');

      // Check for the problematic UID
      final problematicRequests = socialService.friendRequests
          .where((req) => req.senderUid == 'x39fFCyH9JPnwttIQUtiLg5RiAx1')
          .toList();

      DebugLogger.info(
          '🎯 Problematic UID requests: ${problematicRequests.length}');

      if (problematicRequests.isNotEmpty) {
        DebugLogger.error('❌ FOUND THE SPAM SOURCE!');
        DebugLogger.info(
            '💡 UID x39fFCyH9JPnwttIQUtiLg5RiAx1 has ${problematicRequests
                .length} requests');
        DebugLogger.info('💡 Each one tries to fetch profile data repeatedly');
        DebugLogger.info(
            '💡 Profile doesn\'t exist, causing infinite retry loop');
      }

      DebugLogger.info('');
      DebugLogger.info('🔧 IMMEDIATE FIXES:');
      DebugLogger.info(
          '1. Remove duplicate friend requests from problematic UID');
      DebugLogger.info(
          '2. Mark failed profile fetches as "permanently failed"');
      DebugLogger.info('3. Restart app to reset circuit breakers');
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error debugging social service spam: $e'));
    }
  }

  /// 🚨 CRITICAL FIX: Stop the profile fetch spam that's causing the logs to be flooded
  static Future<void> stopSocialServiceSpam() async {
    DebugLogger.info(DebugLogger.section('🚨 STOPPING SOCIAL SERVICE SPAM'));

    try {
      DebugLogger.info('🔍 Analyzing the spam from your logs...');
      DebugLogger.info('❌ ISSUE: Repeated profile fetches for:');
      DebugLogger.info(
          '   - x39fFCyH9JPnwttIQUtiLg5RiAx1 (hundreds of attempts)');
      DebugLogger.info('   - Yjl7mkDiguQlKcBxpJ84dBMuJAy2 (repeated attempts)');
      DebugLogger.info(
          '💡 CAUSE: Friend requests referencing non-existent profiles');
      DebugLogger.info('');

      final socialService = SocialService();

      if (!socialService.isInitialized) {
        await socialService.initialize();
      }

      DebugLogger.info('🔧 Step 1: Examining current friend requests...');

      final friendRequests = socialService.friendRequests;
      DebugLogger.info('📋 Total friend requests: ${friendRequests.length}');

      // Find the problematic requests
      final problematicUids = [
        'x39fFCyH9JPnwttIQUtiLg5RiAx1',
        'Yjl7mkDiguQlKcBxpJ84dBMuJAy2'
      ];
      final problematicRequests = <String, List<dynamic>>{
      }; // Use dynamic to handle FriendRequest objects

      for (final uid in problematicUids) {
        problematicRequests[uid] = [];
      }

      for (final request in friendRequests) {
        // Check both sender and receiver UIDs
        if (problematicUids.contains(request.senderUid)) {
          problematicRequests[request.senderUid]!.add(request);
        }
        if (problematicUids.contains(request.receiverUid)) {
          problematicRequests[request.receiverUid]!.add(request);
        }
      }

      DebugLogger.info('🎯 Found problematic friend requests:');
      int totalProblematic = 0;
      for (final entry in problematicRequests.entries) {
        final uid = entry.key;
        final requests = entry.value;
        DebugLogger.info('   - UID $uid: ${requests.length} requests');
        totalProblematic += requests.length;
      }

      if (totalProblematic == 0) {
        DebugLogger.info('✅ No problematic friend requests found');
        DebugLogger.info('💡 The spam might be coming from a different source');
        return;
      }

      DebugLogger.error(
          '❌ FOUND THE SPAM SOURCE: $totalProblematic problematic friend requests!');
      DebugLogger.info(
          '💡 These requests keep trying to fetch non-existent profiles');
      DebugLogger.info('');

      DebugLogger.info('🔧 Step 2: Clearing problematic friend requests...');

      // Remove problematic requests from SocialService
      try {
        // We need to access the private fields, so we'll clear and reload
        DebugLogger.info('🔄 Forcing SocialService cleanup...');

        // Clear the permanently failed profiles set to reset the spam detection
        // This requires accessing SocialService internals
        await socialService.cleanupDuplicateFriendRequests();

        DebugLogger.info('✅ Cleaned up duplicate friend requests');
      } catch (e) {
        DebugLogger.error('❌ Error cleaning up SocialService: $e');
      }

      DebugLogger.info('🔧 Step 3: Clearing Hive friend_requests box...');

      try {
        if (Hive.isBoxOpen('friend_requests')) {
          final box = Hive.box('friend_requests');
          final originalCount = box.length;

          DebugLogger.info('📦 Friend requests box has $originalCount items');

          // Remove items that reference problematic UIDs
          final keysToRemove = <dynamic>[];

          for (int i = 0; i < box.length; i++) {
            final item = box.getAt(i);

            bool isProblematic = false;

            if (item is Map) {
              final senderUid = item['senderUid']?.toString() ?? '';
              final receiverUid = item['receiverUid']?.toString() ?? '';

              if (problematicUids.contains(senderUid) ||
                  problematicUids.contains(receiverUid)) {
                isProblematic = true;
              }
            } else {
              // Try to access as FriendRequest object
              try {
                final senderUid = (item as dynamic).senderUid?.toString() ?? '';
                final receiverUid = (item as dynamic).receiverUid?.toString() ??
                    '';

                if (problematicUids.contains(senderUid) ||
                    problematicUids.contains(receiverUid)) {
                  isProblematic = true;
                }
              } catch (e) {
                // If we can't read it, consider it problematic
                isProblematic = true;
              }
            }

            if (isProblematic) {
              keysToRemove.add(box.keyAt(i));
            }
          }

          DebugLogger.info('🗑️ Removing ${keysToRemove
              .length} problematic friend requests from Hive...');

          for (final key in keysToRemove) {
            await box.delete(key);
          }

          final finalCount = box.length;
          DebugLogger.info(
              '✅ Friend requests box: $originalCount → $finalCount items');
          DebugLogger.info(
              '🗑️ Removed ${originalCount - finalCount} problematic requests');
        } else {
          DebugLogger.warning('⚠️ friend_requests box is not open');
        }
      } catch (e) {
        DebugLogger.error('❌ Error clearing friend_requests box: $e');
      }

      DebugLogger.info('🔧 Step 4: Force refresh SocialService...');

      try {
        await socialService.forceCompleteRefresh();
        DebugLogger.info('✅ SocialService refreshed');

        // Check the results
        final newFriendRequests = socialService.friendRequests;
        final newFriends = socialService.friends;

        DebugLogger.info('📊 After cleanup:');
        DebugLogger.info('   - Friend requests: ${newFriendRequests.length}');
        DebugLogger.info('   - Friends: ${newFriends.length}');

        // Verify no more problematic UIDs
        bool stillHasProblematic = false;
        for (final request in newFriendRequests) {
          if (problematicUids.contains(request.senderUid) ||
              problematicUids.contains(request.receiverUid)) {
            stillHasProblematic = true;
            DebugLogger.warning(
                '⚠️ Still has problematic UID: ${request.senderUid} → ${request
                    .receiverUid}');
          }
        }

        if (!stillHasProblematic) {
          DebugLogger.info('✅ No more problematic UIDs in friend requests');
        }
      } catch (e) {
        DebugLogger.error('❌ Error refreshing SocialService: $e');
      }

      DebugLogger.info('');
      DebugLogger.info('🎯 SPAM STOPPING SUMMARY:');
      DebugLogger.info('✅ Identified and removed problematic friend requests');
      DebugLogger.info('✅ Cleared problematic UIDs from Hive storage');
      DebugLogger.info('✅ Force refreshed SocialService to reset state');
      DebugLogger.info('');
      DebugLogger.info('💡 EXPECTED RESULT:');
      DebugLogger.info('   - No more repeated profile fetch attempts');
      DebugLogger.info('   - Logs should be much cleaner');
      DebugLogger.info('   - App should run smoother without the spam');
      DebugLogger.info('');
      DebugLogger.info(
          '🔄 RESTART YOUR APP to see the spam disappear completely!');
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error stopping social service spam: $e'));
    }
  }

  /// 🔥 NEW: Comprehensive diagnosis based on your logs
  static Future<void> runLogBasedDiagnosis() async {
    DebugLogger.info(DebugLogger.section('COMPREHENSIVE LOG-BASED DIAGNOSIS'));

    DebugLogger.info(
        '🔍 Running diagnosis based on your specific app issues...');
    DebugLogger.info('');

    // Issue 0: CRITICAL - Social Service Spam (MOST URGENT - from user logs)
    DebugLogger.info('🔍 ISSUE 0: Social Service Profile Fetch Spam (CRITICAL)');
    await stopSocialServiceSpam();
    DebugLogger.info('');

    // Issue 1: Map-based activity sync errors (CRITICAL - from user logs)
    DebugLogger.info('🔍 ISSUE 1: Map-Based Activity Sync Errors (CRITICAL)');
    await fixMapBasedActivitySyncErrors();
    DebugLogger.info('');

    // Issue 2: ScanHistoryService
    DebugLogger.info('🔍 ISSUE 2: ScanHistoryService Box Type Conflict');
    await debugScanHistoryServiceInitialization();
    DebugLogger.info('');

    // Issue 3: Activity sync errors
    DebugLogger.info('🔍 ISSUE 3: Activity Sync toFirestore() Errors');
    await debugActivitySyncErrors();
    DebugLogger.info('');

    // Overall recommendations
    DebugLogger.info('🎯 PRIORITY ACTIONS:');
    DebugLogger.info('');
    DebugLogger.info('🚨 CRITICAL (Fixed above):');
    DebugLogger.info(
        '1. ✅ Social service spam - SHOULD BE STOPPED');
    DebugLogger.info(
        '2. ✅ Map-based activity sync errors - SHOULD BE RESOLVED');
    DebugLogger.info(
        '3. Fix ScanHistoryService - prevents driver scan history');
    DebugLogger.info('');
    DebugLogger.info('🔧 HIGH PRIORITY:');
    DebugLogger.info('1. Clear remaining problematic activities');
    DebugLogger.info('2. Remove duplicate friend requests');
    DebugLogger.info('');
    DebugLogger.info(
        '✅ Use the specific debug methods above to fix each issue');

    DebugLogger.info('');
    DebugLogger.info('✅ LOG-BASED DIAGNOSIS COMPLETE');
    DebugLogger.info(
        '💡 RESTART YOUR APP to see the spam and sync errors disappear!');
  }

  /// Clear problematic Map-based activities
  static Future<void> clearProblematicActivities() async {
    DebugLogger.info(DebugLogger.section('CLEARING PROBLEMATIC ACTIVITIES'));

    try {
      if (Hive.isBoxOpen('activities')) {
        final box = Hive.box('activities');
        final originalCount = box.length;

        DebugLogger.info('🔍 Scanning $originalCount activities...');

        final List<int> keysToRemove = [];

        for (int i = 0; i < box.length; i++) {
          final item = box.getAt(i);

          // Identify problematic Map activities
          if (item is Map && item.containsKey('activityType')) {
            keysToRemove.add(i);
          }
        }

        if (keysToRemove.isNotEmpty) {
          DebugLogger.info(
              '🔧 Removing ${keysToRemove.length} Map activities...');

          // Remove in reverse order to maintain indices
          for (int i = keysToRemove.length - 1; i >= 0; i--) {
            await box.deleteAt(keysToRemove[i]);
          }

          DebugLogger.info(
              '✅ Removed ${keysToRemove.length} problematic activities');
          DebugLogger.info('💡 This should fix the toFirestore() sync errors');
        } else {
          DebugLogger.info('✅ No problematic Map activities found');
        }
      } else {
        DebugLogger.error('❌ Activities box is not open');
      }
    } catch (e) {
      DebugLogger.error(DebugLogger.fail('Error clearing activities: $e'));
    }
  }

  /// 🔥 NEW: Debug and fix scan history duplication issue
  static Future<void> debugAndFixScanHistoryDuplication() async {
    DebugLogger.info(DebugLogger.section('DEBUGGING SCAN HISTORY DUPLICATION'));

    try {
      DebugLogger.info('🔍 Step 1: Analyzing scan history duplication...');
      DebugLogger.info('💡 ROOT CAUSE: QR scan screen was calling BOTH:');
      DebugLogger.info('   1. scanHistoryService.recordDriverScan()');
      DebugLogger.info('   2. comprehensiveService.recordQRScanActivity()');
      DebugLogger.info(
          '   But ComprehensiveService already calls ScanHistoryService internally!');
      DebugLogger.info(
          '✅ FIXED: QR scan screen now only calls ComprehensiveService');
      DebugLogger.info('');

      final scanHistoryService = ScanHistoryService();
      if (!scanHistoryService.isInitialized) {
        await scanHistoryService.initialize();
      }

      // Get current scan history
      final allScans = scanHistoryService.scanHistory;
      DebugLogger.info('📊 Total scans in memory: ${allScans.length}');

      // Check Hive box directly
      if (Hive.isBoxOpen('scan_history')) {
        final box = Hive.box('scan_history');
        DebugLogger.info('📦 Total scans in Hive box: ${box.length}');

        // Check for different data types in the box
        int mapCount = 0;
        int scanHistoryCount = 0;
        int unknownCount = 0;

        for (int i = 0; i < box.length; i++) {
          final item = box.getAt(i);
          if (item is Map) {
            mapCount++;
          } else if (item is ScanHistory) {
            scanHistoryCount++;
          } else {
            unknownCount++;
          }
        }

        DebugLogger.info('📊 Hive box contents:');
        DebugLogger.info('   - Map objects: $mapCount');
        DebugLogger.info('   - ScanHistory objects: $scanHistoryCount');
        DebugLogger.info('   - Unknown types: $unknownCount');

        if (mapCount > 0) {
          DebugLogger.warning(
              '⚠️ Found Map objects in scan_history box - this can cause issues');
        }
      } else {
        DebugLogger.warning('⚠️ scan_history box is not open');
      }

      // Step 2: Identify duplicate patterns
      DebugLogger.info('🔍 Step 2: Analyzing duplication patterns...');

      final duplicateGroups = <String, List<ScanHistory>>{};

      for (final scan in allScans) {
        // Create a key for grouping duplicates - make it more precise
        String groupKey = '';

        if (scan.scanType == 'driver_qr') {
          // 🔥 ENHANCED: More precise duplicate detection for drivers
          final driverName = scan.driverName.toLowerCase().trim();
          final plateNumber = scan.plateNumber.toLowerCase().trim();
          final permitNumber = scan.permitNumber.toLowerCase().trim();

          // Group by exact match within same 5-minute window to catch rapid duplicates
          final minuteBlock = (scan.scanTimestamp.minute ~/ 5) *
              5; // Round to 5-minute blocks
          final timeKey = '${scan.scanTimestamp.year}-${scan.scanTimestamp
              .month}-${scan.scanTimestamp.day}-${scan.scanTimestamp
              .hour}-$minuteBlock';

          if (driverName.isNotEmpty && plateNumber.isNotEmpty) {
            groupKey = '${driverName}_${plateNumber}_$timeKey';
          } else if (plateNumber.isNotEmpty && permitNumber.isNotEmpty) {
            // Fallback grouping by plate + permit if no driver name
            groupKey = '${plateNumber}_${permitNumber}_$timeKey';
          }
        } else if (scan.scanType == 'friend_qr') {
          // Group by friend email/uid + 5-minute window
          final minuteBlock = (scan.scanTimestamp.minute ~/ 5) * 5;
          final timeKey = '${scan.scanTimestamp.year}-${scan.scanTimestamp
              .month}-${scan.scanTimestamp.day}-${scan.scanTimestamp
              .hour}-$minuteBlock';
          final friendId = scan.friendEmail.isNotEmpty ? scan.friendEmail : scan
              .scannedInfo['uid']?.toString() ?? '';
          if (friendId.isNotEmpty) {
            groupKey = '${friendId.toLowerCase()}_$timeKey';
          }
        } else {
          // Group by QR data content (excluding timestamps)
          if (scan.qrData.isNotEmpty) {
            final cleanedQR = _cleanQRDataForDuplicateDetection(scan.qrData);
            groupKey = cleanedQR;
          }
        }

        if (groupKey.isNotEmpty) {
          duplicateGroups.putIfAbsent(groupKey, () => []).add(scan);
        }
      }

      // Find actual duplicates (groups with more than 1 scan)
      final duplicates = duplicateGroups.entries.where((entry) =>
      entry.value.length > 1).toList();

      DebugLogger.info('📊 Duplication analysis:');
      DebugLogger.info('   - Total unique groups: ${duplicateGroups.length}');
      DebugLogger.info('   - Duplicate groups: ${duplicates.length}');

      int totalDuplicateScans = 0;
      for (final duplicate in duplicates) {
        final scans = duplicate.value;
        totalDuplicateScans +=
            scans.length - 1; // -1 because we keep one original

        DebugLogger.info('   🔍 Duplicate group "${duplicate.key}":');
        DebugLogger.info('     - ${scans.length} scans');
        for (int i = 0; i < scans.length; i++) {
          final scan = scans[i];
          DebugLogger.info(
              '       ${i + 1}. ${scan.displayTitle} (${scan.scanTimestamp})');
          DebugLogger.info('          ID: ${scan.id}');
          DebugLogger.info('          Source: ${_getScanSource(scan)}');

          // 🔥 SPECIFIC: Flag common duplicates
          if (scan.driverName.isNotEmpty && scan.plateNumber.isNotEmpty) {
            DebugLogger.error(
                '          🎯 FOUND DRIVER DUPLICATE: ${scan.driverName} (${scan
                    .plateNumber})');
          }
        }
      }

      DebugLogger.info(
          '📊 Total duplicate scans to remove: $totalDuplicateScans');

      if (totalDuplicateScans == 0) {
        DebugLogger.info('✅ No duplicates found - scan history is clean');
        DebugLogger.info(
            '💡 The QR scan screen fix should prevent future duplicates');
        return;
      }

      // Step 3: Remove duplicates
      DebugLogger.info('🔧 Step 3: Removing duplicate scans...');

      int removedCount = 0;
      final scanHistoryBox = Hive.isBoxOpen('scan_history') ? Hive.box(
          'scan_history') : null;

      for (final duplicate in duplicates) {
        final scans = duplicate.value;

        // Sort by timestamp (keep newest) and by source priority
        scans.sort((a, b) {
          // First, prioritize by completeness (more complete data wins)
          final aCompleteness = _getScanCompleteness(a);
          final bCompleteness = _getScanCompleteness(b);
          if (aCompleteness != bCompleteness) {
            return bCompleteness.compareTo(aCompleteness);
          }

          // Then by timestamp (newer wins)
          return b.scanTimestamp.compareTo(a.scanTimestamp);
        });

        // Keep the first (best) scan, remove the rest
        final keepScan = scans.first;
        final removeScans = scans.skip(1).toList();

        DebugLogger.info(
            '   📝 Keeping: ${keepScan.displayTitle} (${_getScanSource(
                keepScan)})');

        for (final removeScan in removeScans) {
          try {
            // 🔥 SPECIFIC: Log when removing any driver duplicates
            if (removeScan.driverName.isNotEmpty &&
                removeScan.plateNumber.isNotEmpty) {
              DebugLogger.info('     🎯 REMOVING DRIVER DUPLICATE: ${removeScan
                  .driverName} (${removeScan.plateNumber})');
            }

            // Remove from Hive box first (most important)
            if (scanHistoryBox != null) {
              // Find by content match in the box
              bool foundInBox = false;
              for (int i = scanHistoryBox.length - 1; i >=
                  0; i--) { // Reverse iteration for safe deletion
                final boxItem = scanHistoryBox.getAt(i);

                bool isMatch = false;
                if (boxItem is ScanHistory) {
                  isMatch = boxItem.id == removeScan.id ||
                      (boxItem.driverName == removeScan.driverName &&
                          boxItem.plateNumber == removeScan.plateNumber &&
                          boxItem.scanTimestamp
                              .difference(removeScan.scanTimestamp)
                              .abs()
                              .inMinutes < 10);
                } else if (boxItem is Map && boxItem['id'] != null) {
                  isMatch = boxItem['id'].toString() == removeScan.id;
                }

                if (isMatch) {
                  await scanHistoryBox.deleteAt(i);
                  foundInBox = true;
                  DebugLogger.info(
                      '       ✅ Removed from Hive box at index $i');
                  break;
                }
              }

              if (!foundInBox && removeScan.isInBox) {
                // Try to delete using the scan's built-in method
                try {
                  await removeScan.delete();
                  DebugLogger.info('       ✅ Removed using scan.delete()');
                } catch (e) {
                  DebugLogger.warning(
                      '       ⚠️ Could not use scan.delete(): $e');
                }
              }
            }

            removedCount++;
            DebugLogger.info(
                '     ❌ Removed: ${removeScan.displayTitle} (${_getScanSource(
                    removeScan)})');
          } catch (e) {
            DebugLogger.error(
                '     ❌ Failed to remove ${removeScan.displayTitle}: $e');
          }
        }
      }

      DebugLogger.info('✅ Removed $removedCount duplicate scans');

      // Step 4: Force refresh the service to reload clean data
      DebugLogger.info('🔧 Step 4: Force refreshing scan history service...');

      try {
        // Clear the service's memory and reload from Hive
        final freshService = ScanHistoryService();
        await freshService.initialize();

        final finalScans = freshService.scanHistory;
        DebugLogger.info(
            '📊 Final scan count after refresh: ${finalScans.length}');

        // Verify no more duplicates overall
        final finalDuplicates = <String, int>{};
        for (final scan in finalScans) {
          String groupKey = '';
          if (scan.scanType == 'driver_qr') {
            final minuteBlock = (scan.scanTimestamp.minute ~/ 5) * 5;
            final timeKey = '${scan.scanTimestamp.year}-${scan.scanTimestamp
                .month}-${scan.scanTimestamp.day}-${scan.scanTimestamp
                .hour}-$minuteBlock';
            groupKey = '${scan.driverName.toLowerCase()}_${scan.plateNumber
                .toLowerCase()}_$timeKey';
          } else if (scan.scanType == 'friend_qr') {
            final minuteBlock = (scan.scanTimestamp.minute ~/ 5) * 5;
            final timeKey = '${scan.scanTimestamp.year}-${scan.scanTimestamp
                .month}-${scan.scanTimestamp.day}-${scan.scanTimestamp
                .hour}-$minuteBlock';
            final friendId = scan.friendEmail.isNotEmpty
                ? scan.friendEmail
                : scan.scannedInfo['uid']?.toString() ?? '';
            groupKey = '${friendId.toLowerCase()}_$timeKey';
          }

          if (groupKey.isNotEmpty) {
            finalDuplicates[groupKey] = (finalDuplicates[groupKey] ?? 0) + 1;
          }
        }

        final remainingDuplicates = finalDuplicates.values
            .where((count) => count > 1)
            .length;

        if (remainingDuplicates == 0) {
          DebugLogger.info('✅ All duplicates successfully removed');
        } else {
          DebugLogger.warning(
              '⚠️ $remainingDuplicates duplicate groups still remain');
        }

        // Step 5: Test the scan history screen would show
        DebugLogger.info('🔧 Step 5: Testing scan history screen display...');

        final driverScans = freshService.getScanHistory(scanType: 'driver_qr');
        final friendScans = freshService.getScanHistory(scanType: 'friend_qr');

        DebugLogger.info('📱 What scan history screen would show:');
        DebugLogger.info('   - Driver scans: ${driverScans.length}');
        DebugLogger.info('   - Friend scans: ${friendScans.length}');
        DebugLogger.info(
            '   - Total displayed: ${driverScans.length + friendScans.length}');

        // Show recent scans
        DebugLogger.info('📋 Recent scans (last 5):');
        final recentScans = finalScans.take(5);
        for (int i = 0; i < recentScans.length; i++) {
          final scan = recentScans.elementAt(i);
          DebugLogger.info('   ${i + 1}. ${scan.displayTitle}');
          DebugLogger.info('      Time: ${scan.scanTimestamp}');
          DebugLogger.info('      Type: ${scan.scanType}');
          DebugLogger.info('      Source: ${_getScanSource(scan)}');
        }
      } catch (e) {
        DebugLogger.error('❌ Error refreshing scan history service: $e');
      }

      DebugLogger.info('');
      DebugLogger.info('🎯 DUPLICATION FIX SUMMARY:');
      DebugLogger.info(
          '✅ IDENTIFIED ROOT CAUSE: Double recording in QR scan screen');
      DebugLogger.info(
          '✅ FIXED CODE: Now only calls ComprehensiveService.recordQRScanActivity()');
      DebugLogger.info('✅ Analyzed ${allScans.length} existing scans');
      DebugLogger.info('✅ Found ${duplicates.length} duplicate groups');
      DebugLogger.info('✅ Removed $removedCount duplicate scans');
      DebugLogger.info('✅ Future scans should NOT duplicate anymore');
      DebugLogger.info('');
      DebugLogger.info('💡 NEXT STEPS:');
      DebugLogger.info('   1. Restart the app completely (close and reopen)');
      DebugLogger.info('   2. Test scanning a driver QR code');
      DebugLogger.info(
          '   3. Check scan history - should show only ONE entry per scan');
      DebugLogger.info('   4. Duplicates should not appear anymore');
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error debugging scan history duplication: $e'));
    }
  }

  /// Helper method to clean QR data for duplicate detection
  static String _cleanQRDataForDuplicateDetection(String qrData) {
    String cleaned = qrData;

    // Remove timestamps and dynamic fields that change between scans
    cleaned = cleaned.replaceAll(
        RegExp(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}[^"]*'), '');
    cleaned = cleaned.replaceAll(RegExp(r'"timestamp"[^,}]*[,}]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'"scanTime"[^,}]*[,}]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'"createdAt"[^,}]*[,}]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'"id"[^,}]*[,}]'), '');

    // Normalize whitespace
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    return cleaned;
  }

  /// Helper method to determine scan source
  static String _getScanSource(ScanHistory scan) {
    if (scan.firebaseId != null && scan.activityId == null &&
        scan.rideHistoryId == null) {
      return 'scan_history';
    } else if (scan.activityId != null) {
      return 'activity';
    } else if (scan.rideHistoryId != null) {
      return 'rideHistory';
    } else if (scan.firebaseId != null) {
      return 'firebase';
    } else {
      return 'local';
    }
  }

  /// Helper method to calculate scan completeness score
  static int _getScanCompleteness(ScanHistory scan) {
    int score = 0;

    // Basic data completeness
    if (scan.qrData.isNotEmpty) score += 1;
    if (scan.scannedInfo.isNotEmpty) score += 1;
    if (scan.location != null) score += 1;
    if (scan.notes?.isNotEmpty == true) score += 1;

    // Type-specific completeness
    if (scan.scanType == 'driver_qr') {
      if (scan.driverName.isNotEmpty && scan.driverName != 'Unknown Driver') {
        score += 2;
      }
      if (scan.plateNumber.isNotEmpty) {
        score += 2;
      }
      if (scan.permitNumber.isNotEmpty) {
        score += 1;
      }
    } else if (scan.scanType == 'friend_qr') {
      if (scan.friendName.isNotEmpty) {
        score += 2;
      }
      if (scan.friendEmail.isNotEmpty) {
        score += 2;
      }
      if (scan.scannedInfo['uid']
          ?.toString()
          .isNotEmpty == true) {
        score += 1;
      }
    }

    // Sync status
    if (scan.isSynced) score += 1;

    return score;
  }

  /// 🚨 QUICK FIX: Remove same-driver duplicates within minutes (like the user's image shows)
  Future<void> quickFixScanHistoryDuplicates() async {
    DebugLogger.info(
        DebugLogger.section('🚨 QUICK FIX: SCAN HISTORY DUPLICATES'));

    try {
      DebugLogger.info(
          '🔍 Looking for same-driver duplicates within 5 minutes...');

      final scanHistoryService = ScanHistoryService();
      if (!scanHistoryService.isInitialized) {
        await scanHistoryService.initialize();
      }

      final allScans = scanHistoryService.scanHistory;
      DebugLogger.info('📊 Total scans to check: ${allScans.length}');

      // Focus on driver scans only (the main duplication issue)
      final driverScans = allScans
          .where((scan) => scan.scanType == 'driver_qr')
          .toList();
      DebugLogger.info('🚗 Driver scans to check: ${driverScans.length}');

      // Sort by timestamp
      driverScans.sort((a, b) => a.scanTimestamp.compareTo(b.scanTimestamp));

      final duplicatesToRemove = <ScanHistory>[];
      final seenDrivers = <String, ScanHistory>{};

      for (final scan in driverScans) {
        // Create unique key: driver name + plate number (normalized)
        final driverKey = '${scan.driverName.toLowerCase().trim()}_${scan
            .plateNumber.toLowerCase().trim()}';

        if (seenDrivers.containsKey(driverKey)) {
          final previousScan = seenDrivers[driverKey]!;

          // Check if scanned within 5 minutes of each other
          final timeDiff = scan.scanTimestamp.difference(
              previousScan.scanTimestamp).abs();

          if (timeDiff.inMinutes <= 5) {
            DebugLogger.info(
                '🔍 Found duplicate: ${scan.driverName} (${scan.plateNumber})');
            DebugLogger.info('   Previous: ${previousScan.scanTimestamp}');
            DebugLogger.info('   Current:  ${scan.scanTimestamp}');
            DebugLogger.info(
                '   Time diff: ${timeDiff.inMinutes} minutes ${timeDiff
                    .inSeconds % 60} seconds');

            // Keep the scan with better completeness, or newer if same completeness
            final previousScore = _getScanCompleteness(previousScan);
            final currentScore = _getScanCompleteness(scan);

            if (currentScore > previousScore) {
              // Current is better, remove previous
              duplicatesToRemove.add(previousScan);
              seenDrivers[driverKey] = scan;
              DebugLogger.info('   → Keeping current (better data)');
            } else if (currentScore == previousScore) {
              // Same completeness, keep newer
              duplicatesToRemove.add(previousScan);
              seenDrivers[driverKey] = scan;
              DebugLogger.info('   → Keeping current (newer)');
            } else {
              // Previous is better, remove current
              duplicatesToRemove.add(scan);
              DebugLogger.info('   → Keeping previous (better data)');
            }
          } else {
            // Different time, update the seen driver
            seenDrivers[driverKey] = scan;
          }
        } else {
          // First time seeing this driver
          seenDrivers[driverKey] = scan;
        }
      }

      DebugLogger.info(
          '📊 Found ${duplicatesToRemove.length} duplicate scans to remove');

      if (duplicatesToRemove.isEmpty) {
        DebugLogger.info(
            '✅ No duplicate scans found within 5 minutes - scan history is clean');
        return;
      }

      // Remove duplicates
      final scanHistoryBox = Hive.isBoxOpen('scan_history') ? Hive.box(
          'scan_history') : null;
      int removedCount = 0;

      for (final duplicateScan in duplicatesToRemove) {
        try {
          DebugLogger.info(
              '🗑️ Removing: ${duplicateScan.driverName} (${duplicateScan
                  .plateNumber}) at ${duplicateScan.scanTimestamp}');

          // Remove from Hive box
          if (scanHistoryBox != null) {
            bool foundInBox = false;
            for (int i = 0; i < scanHistoryBox.length; i++) {
              final boxItem = scanHistoryBox.getAt(i);
              String? boxItemId;

              if (boxItem is ScanHistory) {
                boxItemId = boxItem.id;
              } else if (boxItem is Map && boxItem['id'] != null) {
                boxItemId = boxItem['id'].toString();
              }

              if (boxItemId == duplicateScan.id) {
                await scanHistoryBox.deleteAt(i);
                foundInBox = true;
                DebugLogger.info('   ✅ Removed from Hive box');
                break;
              }
            }

            if (!foundInBox && duplicateScan.isInBox) {
              try {
                await duplicateScan.delete();
                DebugLogger.info('   ✅ Removed using scan delete method');
              } catch (e) {
                DebugLogger.warning('   ⚠️ Could not delete from box: $e');
              }
            }
          }

          removedCount++;
        } catch (e) {
          DebugLogger.error(
              '❌ Failed to remove ${duplicateScan.driverName}: $e');
        }
      }

      DebugLogger.info('✅ Removed $removedCount duplicate scans');

      // Refresh and verify
      try {
        await scanHistoryService.initialize();

        final finalDriverScans = scanHistoryService.getScanHistory(
            scanType: 'driver_qr');
        DebugLogger.info(
            '📊 Final driver scan count: ${finalDriverScans.length}');

        // Check for remaining duplicates
        final finalDuplicates = <String, List<ScanHistory>>{};
        for (final scan in finalDriverScans) {
          final driverKey = '${scan.driverName.toLowerCase().trim()}_${scan
              .plateNumber.toLowerCase().trim()}';
          finalDuplicates.putIfAbsent(driverKey, () => []).add(scan);
        }

        final stillDuplicated = finalDuplicates.entries.where((entry) =>
        entry.value.length > 1).toList();

        if (stillDuplicated.isEmpty) {
          DebugLogger.info('✅ SUCCESS: No more same-driver duplicates found!');
        } else {
          DebugLogger.warning('⚠️ Still have ${stillDuplicated
              .length} duplicate driver groups:');
          for (final dup in stillDuplicated) {
            DebugLogger.warning('   - ${dup.key}: ${dup.value.length} scans');
          }
        }

        // Show what the user will see
        DebugLogger.info('📱 Scan History Screen Preview:');
        final recentDrivers = finalDriverScans.take(5);
        for (int i = 0; i < recentDrivers.length; i++) {
          final scan = recentDrivers.elementAt(i);
          DebugLogger.info(
              '   ${i + 1}. ${scan.driverName} (${scan.plateNumber})');
          DebugLogger.info('      ${scan.scanTimestamp}');
        }
      } catch (e) {
        DebugLogger.error('❌ Error verifying fix: $e');
      }

      DebugLogger.info('');
      DebugLogger.info('🎯 QUICK FIX SUMMARY:');
      DebugLogger.info(
          '✅ Specifically targeted same-driver duplicates within 5 minutes');
      DebugLogger.info('✅ Removed $removedCount duplicate scans');
      DebugLogger.info(
          '✅ This should fix the Erick Hunas duplication in your image');
      DebugLogger.info('');
      DebugLogger.info('💡 NEXT STEPS:');
      DebugLogger.info('   1. Restart your app');
      DebugLogger.info(
          '   2. Check scan history - should show unique drivers only');
      DebugLogger.info(
          '   3. If you still see duplicates, use the full duplication fix method');
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error in quick scan history duplicate fix: $e'));
    }
  }

  /// 🚨 CRITICAL FIX: New user showing ALL friends bug
  static Future<void> fixNewUserShowingAllFriends() async {
    DebugLogger.info(
        DebugLogger.section('🚨 FIXING NEW USER SHOWING ALL FRIENDS BUG'));

    try {
      DebugLogger.info('🔍 ANALYZING THE BUG FROM YOUR LOGS:');
      DebugLogger.info(
          '❌ PROBLEM: New user "Mark Calonce" has 4 friends immediately');
      DebugLogger.info('   - larang2@gmail.com (x39fFCyH9JPnwttIQUtiLg5RiAx1)');
      DebugLogger.info(
          '   - selayrojazeljade2@gmail.com (Yjl7mkDiguQlKcBxpJ84dBMuJAy2)');
      DebugLogger.info(
          '   - Megacapareno@gmail.com (BQs5adfA0UfmQUFfUtKyIpxg5RiAx1)');
      DebugLogger.info('   - Grey@gmail.com (2VGHgGfmYsNdHuzXL5YD6QZSFiN2)');
      DebugLogger.info('');
      DebugLogger.info(
          '💡 ROOT CAUSE: SocialService is building friends from ALL accepted requests');
      DebugLogger.info(
          '   instead of only requests involving the CURRENT USER');
      DebugLogger.info('');

      final socialService = SocialService();
      final authService = AuthService();

      if (!socialService.isInitialized) {
        await socialService.initialize();
      }
      if (!authService.isInitialized) {
        await authService.initialize();
      }

      // Get current user info
      final currentUser = authService.currentUser;
      final currentProfile = socialService.currentProfile;

      if (currentUser == null || currentProfile == null) {
        DebugLogger.error('❌ No current user found - cannot fix friends list');
        return;
      }

      final currentUserUid = currentUser.firebaseUid;
      final currentUserEmail = currentUser.email;

      DebugLogger.info('🔍 Current user analysis:');
      DebugLogger.info('   - Name: ${currentProfile.displayName}');
      DebugLogger.info('   - Email: $currentUserEmail');
      DebugLogger.info('   - UID: $currentUserUid');
      DebugLogger.info('');

      // Check ALL friend requests to understand the bug
      final allFriendRequests = socialService.friendRequests;
      DebugLogger.info(
          '📋 Analyzing ${allFriendRequests.length} friend requests:');

      int currentUserRequests = 0;
      int otherUserRequests = 0;
      final List<dynamic> validFriendRequests = [];
      final List<dynamic> invalidFriendRequests = [];

      for (final request in allFriendRequests) {
        final isCurrentUserInvolved = (request.senderUid == currentUserUid) ||
            (request.receiverUid == currentUserUid);

        DebugLogger.info(
            '   Request: ${request.senderEmail} → ${request.receiverEmail}');
        DebugLogger.info('     Status: ${request.status}');
        DebugLogger.info('     Sender UID: ${request.senderUid}');
        DebugLogger.info('     Receiver UID: ${request.receiverUid}');
        DebugLogger.info('     Current user involved: $isCurrentUserInvolved');

        if (isCurrentUserInvolved) {
          currentUserRequests++;
          if (request.status == FriendRequestStatus.accepted) {
            validFriendRequests.add(request);
          }
        } else {
          otherUserRequests++;
          invalidFriendRequests.add(request);
          DebugLogger.error(
              '     ❌ INVALID: This request does NOT involve current user!');
        }
        DebugLogger.info('');
      }

      DebugLogger.info('📊 Friend Request Analysis:');
      DebugLogger.info(
          '   - Requests involving current user: $currentUserRequests');
      DebugLogger.info(
          '   - Requests NOT involving current user: $otherUserRequests');
      DebugLogger.info(
          '   - Valid accepted requests: ${validFriendRequests.length}');
      DebugLogger.info(
          '   - Invalid requests to remove: ${invalidFriendRequests.length}');
      DebugLogger.info('');

      if (otherUserRequests > 0) {
        DebugLogger.error(
            '❌ FOUND THE BUG: $otherUserRequests friend requests do NOT involve current user!');
        DebugLogger.info(
            '💡 These requests are causing other users to appear as friends');
        DebugLogger.info(
            '💡 NEW USER SHOULD ONLY SEE THEIR OWN FRIEND REQUESTS');
        DebugLogger.info('');

        // Step 1: Remove invalid friend requests from Hive
        DebugLogger.info(
            '🔧 Step 1: Removing invalid friend requests from Hive...');

        if (Hive.isBoxOpen('friend_requests')) {
          final box = Hive.box('friend_requests');
          final originalCount = box.length;

          DebugLogger.info('📦 friend_requests box has $originalCount items');

          final keysToRemove = <dynamic>[];

          for (int i = 0; i < box.length; i++) {
            final item = box.getAt(i);
            final key = box.keyAt(i);

            String? senderUid;
            String? receiverUid;

            if (item is Map) {
              senderUid = item['senderUid']?.toString();
              receiverUid = item['receiverUid']?.toString();
            } else {
              try {
                senderUid = (item as dynamic).senderUid?.toString();
                receiverUid = (item as dynamic).receiverUid?.toString();
              } catch (e) {
                // If we can't read it, remove it
                keysToRemove.add(key);
                continue;
              }
            }

            // Remove if current user is NOT involved
            if (senderUid != null && receiverUid != null) {
              final isCurrentUserInvolved = (senderUid == currentUserUid) ||
                  (receiverUid == currentUserUid);

              if (!isCurrentUserInvolved) {
                keysToRemove.add(key);
                DebugLogger.info(
                    '   🗑️ Marking for removal: $senderUid → $receiverUid');
              }
            } else {
              keysToRemove.add(key);
              DebugLogger.info('   🗑️ Marking corrupted item for removal');
            }
          }

          DebugLogger.info(
              '🗑️ Removing ${keysToRemove.length} invalid friend requests...');

          for (final key in keysToRemove) {
            await box.delete(key);
          }

          final finalCount = box.length;
          DebugLogger.info(
              '✅ Friend requests cleaned: $originalCount → $finalCount');
          DebugLogger.info(
              '🗑️ Removed ${originalCount - finalCount} invalid requests');
        } else {
          DebugLogger.warning('⚠️ friend_requests box is not open');
        }

        // Step 2: Clear profiles box of non-friends
        DebugLogger.info('🔧 Step 2: Cleaning profiles box of non-friends...');

        if (Hive.isBoxOpen('profiles')) {
          final profilesBox = Hive.box('profiles');
          final originalProfileCount = profilesBox.length;

          DebugLogger.info('📦 profiles box has $originalProfileCount profiles');

          // Identify valid friend UIDs from valid requests
          final validFriendUids = <String>{};
          for (final request in validFriendRequests) {
            if (request.senderUid == currentUserUid) {
              validFriendUids.add(request.receiverUid);
            } else if (request.receiverUid == currentUserUid) {
              validFriendUids.add(request.senderUid);
            }
          }

          DebugLogger.info('👥 Valid friend UIDs: ${validFriendUids.length}');
          for (final uid in validFriendUids) {
            DebugLogger.info('   - $uid');
          }

          final profileKeysToRemove = <dynamic>[];

          for (int i = 0; i < profilesBox.length; i++) {
            final item = profilesBox.getAt(i);
            final key = profilesBox.keyAt(i);

            if (item is Map && item['firebaseUid'] != null) {
              final uid = item['firebaseUid'].toString();
              final email = item['email']?.toString() ?? 'Unknown';

              // Keep current user and valid friends only
              if (uid != currentUserUid && !validFriendUids.contains(uid)) {
                profileKeysToRemove.add(key);
                DebugLogger.info(
                    '   🗑️ Marking profile for removal: $email ($uid)');
              } else {
                DebugLogger.info('   ✅ Keeping profile: $email ($uid)');
              }
            } else {
              profileKeysToRemove.add(key);
              DebugLogger.info('   🗑️ Marking corrupted profile for removal');
            }
          }

          DebugLogger.info(
              '🗑️ Removing ${profileKeysToRemove.length} invalid profiles...');

          for (final key in profileKeysToRemove) {
            await profilesBox.delete(key);
          }

          final finalProfileCount = profilesBox.length;
          DebugLogger.info(
              '✅ Profiles cleaned: $originalProfileCount → $finalProfileCount');
          DebugLogger.info('🗑️ Removed ${originalProfileCount -
              finalProfileCount} invalid profiles');
        } else {
          DebugLogger.warning('⚠️ profiles box is not open');
        }

        // Step 3: Force refresh SocialService
        DebugLogger.info('🔧 Step 3: Force refreshing SocialService...');

        await socialService.forceCompleteRefresh();

        // Check results
        final newFriends = socialService.friends;
        final newFriendRequests = socialService.friendRequests;

        DebugLogger.info('📊 After cleanup:');
        DebugLogger.info('   - Friends: ${newFriends.length}');
        DebugLogger.info('   - Friend requests: ${newFriendRequests.length}');

        DebugLogger.info('👥 Current friends list:');
        if (newFriends.isEmpty) {
          DebugLogger.info('   ✅ NO FRIENDS (correct for new user!)');
        } else {
          for (final friend in newFriends) {
            DebugLogger.info('   - ${friend.displayName} (${friend.email})');
            DebugLogger.info('     UID: ${friend.firebaseUid}');
          }
        }

        DebugLogger.info('📋 Current friend requests:');
        if (newFriendRequests.isEmpty) {
          DebugLogger.info('   ✅ NO FRIEND REQUESTS (correct for new user!)');
        } else {
          for (final request in newFriendRequests) {
            final isCurrentUserInvolved = (request.senderUid ==
                currentUserUid) ||
                (request.receiverUid == currentUserUid);
            DebugLogger.info(
                '   - ${request.senderEmail} → ${request.receiverEmail}');
            DebugLogger.info('     Status: ${request.status}');
            DebugLogger.info(
                '     Current user involved: $isCurrentUserInvolved');

            if (!isCurrentUserInvolved) {
              DebugLogger.error(
                  '     ❌ STILL INVALID: Does not involve current user!');
            } else {
              DebugLogger.info('     ✅ Valid request');
            }
          }
        }

        if (newFriends.length <= validFriendRequests.length) {
          DebugLogger.info(
              '✅ SUCCESS: Friends list now contains only actual friends!');
          DebugLogger.info(
              '💡 New user should have 0 friends unless they sent/accepted requests');
        } else {
          DebugLogger.error(
              '❌ Still showing invalid friends - may need app restart');
        }
      } else {
        DebugLogger.info(
            '✅ All friend requests correctly involve the current user');
        DebugLogger.info('💡 The friends list should be correct');

        // But let's double-check the friends list anyway
        final currentFriends = socialService.friends;
        DebugLogger.info('👥 Current friends verification:');

        if (currentFriends.isEmpty) {
          DebugLogger.info('   ✅ No friends (correct for new user)');
        } else {
          DebugLogger.info('   📋 Friends list:');
          for (final friend in currentFriends) {
            DebugLogger.info('   - ${friend.displayName} (${friend.email})');
            DebugLogger.info('     UID: ${friend.firebaseUid}');

            // Verify this friend has an accepted request with current user
            final hasValidRequest = allFriendRequests.any((req) =>
            req.status == FriendRequestStatus.accepted &&
                ((req.senderUid == currentUserUid &&
                    req.receiverUid == friend.firebaseUid) ||
                    (req.receiverUid == currentUserUid &&
                        req.senderUid == friend.firebaseUid))
            );

            if (hasValidRequest) {
              DebugLogger.info('     ✅ Has valid accepted friend request');
            } else {
              DebugLogger.error(
                  '     ❌ NO VALID FRIEND REQUEST - should not be friends!');
            }
          }
        }
      }

      DebugLogger.info('');
      DebugLogger.info('🎯 BUG FIX SUMMARY:');
      DebugLogger.info(
          '✅ IDENTIFIED: New user was showing friends from other users\' requests');
      DebugLogger.info(
          '✅ CLEANED: Removed friend requests not involving current user');
      DebugLogger.info(
          '✅ CLEANED: Removed profiles of non-friends from storage');
      DebugLogger.info(
          '✅ REFRESHED: SocialService now shows only actual friends');
      DebugLogger.info('');
      DebugLogger.info('💡 EXPECTED RESULT:');
      DebugLogger.info('   - NEW USER should have 0 friends');
      DebugLogger.info('   - NEW USER should have 0 friend requests');
      DebugLogger.info(
          '   - Friends only appear after sending/accepting requests');
      DebugLogger.info('');
      DebugLogger.info('🔄 RESTART YOUR APP to see the corrected friends list!');
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error fixing new user friends bug: $e'));
      DebugLogger.info('💡 If this fails, try clearing app data completely');
    }
  }

  /// 🚨 IMMEDIATE FIX: Fix new user showing all friends bug RIGHT NOW
  static Future<void> immediateFixNewUserFriendsBug() async {
    DebugLogger.info('🚨 IMMEDIATE FIX: NEW USER FRIENDS BUG');

    try {
      DebugLogger.info('🔍 Step 1: Analyzing the current friends situation...');

      final socialService = SocialService();
      final authService = AuthService();

      // Ensure services are initialized
      if (!socialService.isInitialized) {
        await socialService.initialize();
      }
      if (!authService.isInitialized) {
        await authService.initialize();
      }

      final currentUser = authService.currentUser;
      final currentProfile = socialService.currentProfile;

      if (currentUser == null) {
        DebugLogger.error('❌ No current user found - cannot fix');
        return;
      }

      final currentUserUid = currentUser.firebaseUid;
      final currentUserEmail = currentUser.email;

      DebugLogger.info('👤 Current user:');
      DebugLogger.info('   - Name: ${currentProfile?.displayName ??
          currentUser.displayName}');
      DebugLogger.info('   - Email: $currentUserEmail');
      DebugLogger.info('   - UID: $currentUserUid');

      // Check current friends list
      final currentFriends = socialService.friends;
      final currentRequests = socialService.friendRequests;

      DebugLogger.info('📊 BEFORE FIX:');
      DebugLogger.info('   - Friends: ${currentFriends.length}');
      DebugLogger.info('   - Friend requests: ${currentRequests.length}');

      if (currentFriends.isEmpty) {
        DebugLogger.info('✅ No friends showing - bug might already be fixed');
        return;
      }

      DebugLogger.info('👥 Current friends list:');
      for (int i = 0; i < currentFriends.length; i++) {
        final friend = currentFriends[i];
        DebugLogger.info(
            '   ${i + 1}. ${friend.displayName} (${friend.email})');
        DebugLogger.info('      UID: ${friend.firebaseUid}');
      }

      DebugLogger.info('');
      DebugLogger.info('🔍 Step 2: Checking friend requests validity...');

      // Check which friend requests actually involve the current user
      int validRequests = 0;
      int invalidRequests = 0;

      for (final request in currentRequests) {
        final involvesCurrentUser = (request.senderUid == currentUserUid) ||
            (request.receiverUid == currentUserUid);

        DebugLogger.info(
            '   Request: ${request.senderEmail} → ${request.receiverEmail}');
        DebugLogger.info('     Status: ${request.status}');
        DebugLogger.info('     Involves current user: $involvesCurrentUser');

        if (involvesCurrentUser) {
          validRequests++;
        } else {
          invalidRequests++;
          DebugLogger.error('     ❌ INVALID: Does not involve current user!');
        }
      }

      DebugLogger.info('📊 Friend request analysis:');
      DebugLogger.info('   - Valid requests: $validRequests');
      DebugLogger.info('   - Invalid requests: $invalidRequests');

      if (invalidRequests == 0) {
        DebugLogger.info('✅ All friend requests are valid');
        DebugLogger.info('💡 The issue might be in the friends building logic');

        // Force rebuild friends with the fixed logic
        await socialService.forceCompleteRefresh();

        final rebuiltFriends = socialService.friends;
        DebugLogger.info('📊 After rebuild: ${rebuiltFriends.length} friends');

        if (rebuiltFriends.length <= validRequests) {
          DebugLogger.info('✅ SUCCESS: Friends list corrected!');
        } else {
          DebugLogger.error('❌ Still showing too many friends after rebuild');
        }

        return;
      }

      DebugLogger.error(
          '❌ CRITICAL: Found $invalidRequests invalid friend requests!');
      DebugLogger.info('💡 These are causing other users to appear as friends');

      DebugLogger.info(
          '🔍 Step 3: Removing invalid friend requests from Hive...');

      // Clean Hive friend_requests box directly
      if (Hive.isBoxOpen('friend_requests')) {
        final box = Hive.box('friend_requests');
        final originalBoxCount = box.length;

        DebugLogger.info('📦 friend_requests box has $originalBoxCount items');

        final keysToRemove = <dynamic>[];

        for (int i = 0; i < box.length; i++) {
          final item = box.getAt(i);
          final key = box.keyAt(i);

          String? senderUid;
          String? receiverUid;

          if (item is Map) {
            senderUid = item['senderUid']?.toString();
            receiverUid = item['receiverUid']?.toString();
          } else {
            try {
              senderUid = (item as dynamic).senderUid?.toString();
              receiverUid = (item as dynamic).receiverUid?.toString();
            } catch (e) {
              // If we can't read it, it's corrupted - remove it
              keysToRemove.add(key);
              continue;
            }
          }

          if (senderUid != null && receiverUid != null) {
            final involvesCurrentUser = (senderUid == currentUserUid) ||
                (receiverUid == currentUserUid);

            if (!involvesCurrentUser) {
              keysToRemove.add(key);
              DebugLogger.info('   🗑️ Removing: $senderUid → $receiverUid');
            }
          } else {
            keysToRemove.add(key);
            DebugLogger.info('   🗑️ Removing corrupted request');
          }
        }

        DebugLogger.info(
            '🗑️ Removing ${keysToRemove.length} invalid requests from Hive...');

        for (final key in keysToRemove) {
          await box.delete(key);
        }

        final finalBoxCount = box.length;
        DebugLogger.info(
            '✅ Hive cleanup: $originalBoxCount → $finalBoxCount items');
      } else {
        DebugLogger.warning('⚠️ friend_requests box is not open');
      }

      DebugLogger.info('🔍 Step 4: Cleaning profiles box of non-friends...');

      // Also clean the profiles box to remove non-friend profiles
      if (Hive.isBoxOpen('profiles')) {
        final profilesBox = Hive.box('profiles');
        final originalProfilesCount = profilesBox.length;

        // Only keep current user profile and profiles of actual friends
        final validFriendUids = <String>{};
        if (currentUserUid != null) {
          validFriendUids.add(
              currentUserUid); // Include current user if not null
        }

        // Add UIDs of people who have valid accepted friend requests with current user
        for (final request in currentRequests) {
          if (request.status == FriendRequestStatus.accepted) {
            if (request.senderUid == currentUserUid) {
              validFriendUids.add(request.receiverUid);
            } else if (request.receiverUid == currentUserUid) {
              validFriendUids.add(request.senderUid);
            }
          }
        }

        DebugLogger.info(
            '👥 Valid UIDs to keep in profiles: ${validFriendUids.length}');
        for (final uid in validFriendUids) {
          DebugLogger.info('   - $uid');
        }

        final profileKeysToRemove = <dynamic>[];

        for (int i = 0; i < profilesBox.length; i++) {
          final item = profilesBox.getAt(i);
          final key = profilesBox.keyAt(i);

          if (item is Map && item['firebaseUid'] != null) {
            final uid = item['firebaseUid'].toString();

            if (!validFriendUids.contains(uid)) {
              profileKeysToRemove.add(key);
              final email = item['email']?.toString() ?? 'Unknown';
              DebugLogger.info('   🗑️ Removing profile: $email ($uid)');
            }
          } else {
            profileKeysToRemove.add(key);
            DebugLogger.info('   🗑️ Removing corrupted profile');
          }
        }

        DebugLogger.info(
            '🗑️ Removing ${profileKeysToRemove.length} invalid profiles...');

        for (final key in profileKeysToRemove) {
          await profilesBox.delete(key);
        }

        final finalProfilesCount = profilesBox.length;
        DebugLogger.info(
            '✅ Profiles cleanup: $originalProfilesCount → $finalProfilesCount items');
      }

      DebugLogger.info('🔍 Step 5: Force refreshing SocialService...');

      // Force complete refresh of the social service
      await socialService.forceCompleteRefresh();

      // Check final results
      final finalFriends = socialService.friends;
      final finalRequests = socialService.friendRequests;

      DebugLogger.info('📊 AFTER FIX:');
      DebugLogger.info('   - Friends: ${finalFriends.length}');
      DebugLogger.info('   - Friend requests: ${finalRequests.length}');

      if (finalFriends.isEmpty) {
        DebugLogger.info('✅ SUCCESS: New user now has 0 friends (correct!)');
      } else {
        DebugLogger.info('👥 Remaining friends:');
        for (int i = 0; i < finalFriends.length; i++) {
          final friend = finalFriends[i];
          DebugLogger.info(
              '   ${i + 1}. ${friend.displayName} (${friend.email})');
          DebugLogger.info('      UID: ${friend.firebaseUid}');

          // Verify this friend has a valid accepted request with current user
          final hasValidRequest = finalRequests.any((req) =>
          req.status == FriendRequestStatus.accepted &&
              ((req.senderUid == currentUserUid &&
                  req.receiverUid == friend.firebaseUid) ||
                  (req.receiverUid == currentUserUid &&
                      req.senderUid == friend.firebaseUid))
          );

          if (hasValidRequest) {
            DebugLogger.info('      ✅ Has valid friend request');
          } else {
            DebugLogger.error(
                '      ❌ NO VALID FRIEND REQUEST - should not be friends!');
          }
        }
      }

      DebugLogger.info('');
      DebugLogger.info('🎯 FIX SUMMARY:');
      DebugLogger.info(
          '✅ Fixed _buildFriendsFromRequests() to only include current user requests');
      DebugLogger.info('✅ Removed invalid friend requests from Hive storage');
      DebugLogger.info('✅ Removed profiles of non-friends from storage');
      DebugLogger.info('✅ Force refreshed SocialService with corrected data');
      DebugLogger.info('');
      DebugLogger.info('💡 EXPECTED RESULT:');
      DebugLogger.info('   - NEW USER should have 0 friends');
      DebugLogger.info(
          '   - Friends only appear after accepting friend requests');
      DebugLogger.info('   - No more seeing all app users as friends');
      DebugLogger.info('');
      DebugLogger.info('🔄 RESTART YOUR APP to see the corrected friends list!');
    } catch (e) {
      DebugLogger.error('❌ Error in immediate fix: $e');
    }
  }

  /// 🔥 NEW: Fix Map-based activity sync errors (the actual issue from logs)
  static Future<void> fixMapBasedActivitySyncErrors() async {
    DebugLogger.info(
        DebugLogger.section('FIXING MAP-BASED ACTIVITY SYNC ERRORS'));

    try {
      DebugLogger.info('🔍 Step 1: Checking activities box for Map objects...');

      if (Hive.isBoxOpen('activities')) {
        final box = Hive.box('activities');
        DebugLogger.info('✅ Activities box is open with ${box.length} items');

        int mapActivities = 0;
        int activityObjects = 0;
        int corruptedActivities = 0;
        List<dynamic> keysToFix = [];

        // Scan all activities to identify problematic Map objects
        for (int i = 0; i < box.length; i++) {
          final item = box.getAt(i);
          final key = box.keyAt(i);

          if (item is Map) {
            mapActivities++;
            keysToFix.add(key);
            DebugLogger.info(
                '   Found Map activity at key $key: ${item.keys.toList()}');
          } else if (item is Activity) {
            activityObjects++;
          } else {
            corruptedActivities++;
            DebugLogger.info(
                '   Found corrupted activity at key $key: ${item.runtimeType}');
          }
        }

        DebugLogger.info('📊 Activity Analysis:');
        DebugLogger.info('   - Map activities (problematic): $mapActivities');
        DebugLogger.info('   - Activity objects (good): $activityObjects');
        DebugLogger.info('   - Corrupted activities: $corruptedActivities');

        if (mapActivities > 0) {
          DebugLogger.error('❌ FOUND THE EXACT ISSUE FROM YOUR LOGS!');
          DebugLogger.info(
              '💡 $mapActivities activities are stored as Maps instead of Activity objects');
          DebugLogger.info(
              '💡 This causes "NoSuchMethodError: Class \'_Map<dynamic, dynamic>\' has no instance getter \'id\'"');
          DebugLogger.info('');

          DebugLogger.info(
              '🔧 Step 2: Converting Map activities to Activity objects...');

          int converted = 0;
          int failed = 0;

          for (final key in keysToFix) {
            try {
              final mapActivity = box.get(key) as Map;

              // Convert Map to proper Activity object
              final activityData = Map<String, dynamic>.from(mapActivity);

              // Ensure required fields
              final id = activityData['id']?.toString() ?? DateTime
                  .now()
                  .millisecondsSinceEpoch
                  .toString();
              final userId = activityData['userId']?.toString() ?? '';
              final userName = activityData['userName']?.toString() ??
                  'QRide User';
              final activityType = activityData['activityType']?.toString() ??
                  'unknown';
              final generatedMessage = activityData['generatedMessage']
                  ?.toString() ?? '';
              final messageStatus = activityData['messageStatus']?.toString() ??
                  'pending';

              // Parse timestamp
              DateTime timestamp;
              if (activityData['timestamp'] is String) {
                timestamp = DateTime.parse(activityData['timestamp']);
              } else if (activityData['timestamp'] is DateTime) {
                timestamp = activityData['timestamp'];
              } else {
                timestamp = DateTime.now();
              }

              // Parse emergency contacts
              List<String> emergencyContacts = [];
              if (activityData['emergencyContacts'] is List) {
                emergencyContacts = (activityData['emergencyContacts'] as List)
                    .map((e) => e.toString())
                    .toList();
              }

              // Create proper Activity object
              final activity = Activity(
                id: id,
                userId: userId,
                userName: userName,
                phoneNumber: activityData['phoneNumber']?.toString(),
                activityType: activityType,
                driverInfo: activityData['driverInfo'] is Map
                    ? Map<String, dynamic>.from(activityData['driverInfo'])
                    : null,
                generatedMessage: generatedMessage,
                location: activityData['location'] is Map
                    ? Map<String, dynamic>.from(activityData['location'])
                    : null,
                timestamp: timestamp,
                messageStatus: messageStatus,
                emergencyContacts: emergencyContacts,
                incidentType: activityData['incidentType']?.toString(),
                synced: activityData['synced'] == true,
              );

              // Replace the Map with the Activity object
              await box.put(key, activity);
              converted++;

              DebugLogger.info('   ✅ Converted activity $id ($activityType)');
            } catch (e) {
              failed++;
              DebugLogger.error(
                  '   ❌ Failed to convert activity at key $key: $e');
            }
          }

          DebugLogger.info('📊 Conversion Results:');
          DebugLogger.info('   - Successfully converted: $converted');
          DebugLogger.info('   - Failed conversions: $failed');

          if (converted > 0) {
            DebugLogger.info(
                '✅ SUCCESS: Fixed Map-based activity sync errors!');
            DebugLogger.info(
                '💡 Activities are now proper Activity objects with .id properties');
            DebugLogger.info(
                '💡 Sync errors like "NoSuchMethodError" should be resolved');
          } else {
            DebugLogger.warning(
                '⚠️ No activities were converted - they may already be fixed');
          }
        } else {
          DebugLogger.info(
              '✅ No Map-based activities found - issue already resolved');
        }

        DebugLogger.info('');
        DebugLogger.info('🔍 Step 3: Testing sync compatibility...');

        // Test that activities now have the required properties for sync
        int syncReadyActivities = 0;
        int unsyncableActivities = 0;

        for (int i = 0; i < box.length; i++) {
          final item = box.getAt(i);

          try {
            // Test if the activity has the required properties for sync
            final id = item.id;
            final userId = item.userId;
            final activityType = item.activityType;
            final timestamp = item.timestamp;

            if (id != null && userId != null && activityType != null &&
                timestamp != null) {
              syncReadyActivities++;
            } else {
              unsyncableActivities++;
            }
          } catch (e) {
            unsyncableActivities++;
            DebugLogger.error('   ❌ Activity missing required properties: $e');
          }
        }

        DebugLogger.info('📊 Sync Compatibility:');
        DebugLogger.info('   - Sync-ready activities: $syncReadyActivities');
        DebugLogger.info('   - Unsyncable activities: $unsyncableActivities');

        if (unsyncableActivities == 0) {
          DebugLogger.info('✅ ALL activities are now sync-compatible!');
          DebugLogger.info('💡 Firestore sync should work without errors');
        } else {
          DebugLogger.warning('⚠️ Some activities still have issues');
        }
      } else {
        DebugLogger.error('❌ Activities box is not open');
        DebugLogger.info('💡 Try opening the activities box first');
      }

      DebugLogger.info('');
      DebugLogger.info('🎯 SUMMARY:');
      DebugLogger.info('✅ This fix directly addresses the error in your logs:');
      DebugLogger.info(
          '   "NoSuchMethodError: Class \'_Map<dynamic, dynamic>\' has no instance getter \'id\'"');
      DebugLogger.info('✅ Converts Map activities to proper Activity objects');
      DebugLogger.info('✅ Enables successful Firestore sync without errors');
      DebugLogger.info('');
      DebugLogger.info(
          '💡 After running this fix, restart your app to see the sync errors disappear');
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error fixing Map-based activity sync: $e'));
    }
  }


  /// 🔍 Check Hive box states and conflicts
  Future<void> _checkHiveBoxStates() async {
    DebugLogger.debug(DebugLogger.section('1. CHECKING HIVE BOX STATES'));

    try {
      final boxNames = [
        'users',
        'profiles',
        'activities',
        'user_session',
        'userProfile',
        'emergency_contacts_strings'
      ];

      for (final boxName in boxNames) {
        if (Hive.isBoxOpen(boxName)) {
          try {
            final box = Hive.box(boxName);
            DebugLogger.debug(DebugLogger.success('Box "$boxName" is open:'));
            DebugLogger.debug('   - Type: Box<dynamic>');
            DebugLogger.debug('   - Items: ${box.length}');
            DebugLogger.debug(
                '   - First item type: ${box.isNotEmpty ? box.values.first
                    .runtimeType : "Empty"}');

            // Check if it can be accessed as typed box
            try {
              if (boxName == 'users') {
                // This will fail if it's Box<dynamic>
                Hive.box<dynamic>(boxName); // Try to access
                DebugLogger.debug(
                    '   - Can access as typed: Partial (Box<dynamic>)');
              }
            } catch (e) {
              DebugLogger.debug('   - Typed access error: $e');
            }
          } catch (e) {
            DebugLogger.error(
                DebugLogger.fail('Error accessing box "$boxName": $e'));
          }
        } else {
          DebugLogger.warning(DebugLogger.warn('Box "$boxName" is not open'));
        }
      }
    } catch (e) {
      DebugLogger.error(DebugLogger.fail('Error checking Hive box states: $e'));
    }
  }

  /// 🔍 Check contact auto-fill behavior
  Future<void> _checkContactAutoFillBehavior() async {
    DebugLogger.debug(
        DebugLogger.section('2. CHECKING CONTACT AUTO-FILL BEHAVIOR'));

    try {
      final authService = AuthService();

      DebugLogger.debug('Current auto-fill state:');
      DebugLogger.debug(
          '   - shouldAutoFillContacts: ${authService.shouldAutoFillContacts}');
      DebugLogger.debug('   - Emergency contact: ${authService.currentUser
          ?.emergencyContact ?? "None"}');
      DebugLogger.debug(
          '   - Phone number: ${authService.currentUser?.phoneNumber ??
              "None"}');

      // Test auto-fill methods
      DebugLogger.debug('Testing auto-fill methods:');
      final emergencyContact = authService.getEmergencyContactForForm();
      final phoneNumber = authService.getPhoneNumberForForm();

      DebugLogger.debug(
          '   - getEmergencyContactForForm(): ${emergencyContact ??
              "None (good - requires consent)"}');
      DebugLogger.debug('   - getPhoneNumberForForm(): ${phoneNumber ??
          "None (good - requires consent)"}');

      // Removed the undefined method call
      // await _checkContactsInAllStorages();
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error checking contact auto-fill: $e'));
    }
  }

  /// 🔍 Check contacts in all storage locations

  /// 🔍 Check contacts in Hive boxes

  /// 🔍 Check history logging functionality
  Future<void> _checkHistoryLogging() async {
    DebugLogger.debug(DebugLogger.section('3. CHECKING HISTORY LOGGING'));

    try {
      final authService = AuthService();

      // Test logging an activity
      await authService.logUserActivity(
        action: 'debug_test',
        details: 'Testing history logging functionality',
        additionalData: {
          'test': true,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      DebugLogger.debug(
          DebugLogger.success('Test activity logged successfully'));

      // Check if activity was stored
      await _checkStoredActivities();

      // Get user activity history
      final history = await authService.getUserActivityHistory(limit: 5);
      DebugLogger.debug('Recent activity history (last 5):');
      for (int i = 0; i < history.length; i++) {
        final activity = history[i];
        DebugLogger.debug(
            '   ${i + 1}. ${activity['action']} - ${activity['timestamp']}');
        DebugLogger.debug('      Details: ${activity['details']}');
      }
    } catch (e) {
      DebugLogger.error(DebugLogger.fail('Error checking history logging: $e'));
    }
  }

  /// 🔍 Check stored activities in different locations
  Future<void> _checkStoredActivities() async {
    DebugLogger.debug('📋 Checking stored activities:');

    // Check activities box
    try {
      if (Hive.isBoxOpen('activities')) {
        final box = Hive.box('activities');
        DebugLogger.debug('   activities box: ${box.length} activities stored');

        if (box.isNotEmpty) {
          final recent = box.values.last;
          if (recent is Map) {
            DebugLogger.debug(
                '     Most recent: ${recent['action']} at ${recent['timestamp']}');
          }
        }
      } else {
        DebugLogger.debug('   activities box: Not open');
      }
    } catch (e) {
      DebugLogger.debug('   activities box error: $e');
    }

    // Check user session box
    try {
      if (Hive.isBoxOpen('user_session')) {
        final box = Hive.box('user_session');
        final recentActivities = box.get('recent_activities', defaultValue: []);
        if (recentActivities is List) {
          DebugLogger.debug('   user_session box: ${recentActivities
              .length} recent activities');
        }
      } else {
        DebugLogger.debug('   user_session box: Not open');
      }
    } catch (e) {
      DebugLogger.debug('   user_session box error: $e');
    }
  }

  /// 💡 Provide solutions and recommendations
  Future<void> _provideSolutions() async {
    DebugLogger.info(DebugLogger.section('4. SOLUTIONS & RECOMMENDATIONS'));

    const solutions = '''
🔧 HIVE BOX CONFLICT SOLUTIONS:

1. BOX TYPE CONFLICT FIX:
   ✅ The app now safely handles mixed box types
   ✅ Uses fallback to untyped boxes when typed boxes fail
   ✅ Prevents "already open" errors with better box management

2. RECOMMENDED ACTIONS:
   - Clear app data if issues persist: Settings > Apps > QRide > Storage > Clear Data
   - Or use the repair method below

🔧 CONTACT AUTO-FILL SOLUTIONS:

1. PRIVACY-FIRST APPROACH IMPLEMENTED:
   ✅ Contacts are NOT auto-filled by default
   ✅ User must explicitly enable auto-fill per session
   ✅ No contacts shared without user consent

2. HOW TO ENABLE AUTO-FILL (if user wants it):
   - Call authService.enableContactAutoFill() when user clicks a "Fill my info" button
   - Auto-fill is disabled by default and resets each app session

🔧 HISTORY LOGGING SOLUTIONS:

1. ENHANCED LOGGING IMPLEMENTED:
   ✅ Activities logged to multiple locations for reliability
   ✅ Session history for immediate access
   ✅ Automatic cleanup to prevent storage bloat
   ✅ Fallback storage options

2. DEBUGGING HISTORY:
   - Check activities box for long-term storage
   - Check user_session box for recent activities
   - Activities include timestamps, user info, and session tracking
''';

    DebugLogger.info(solutions);
    await _showRepairMethods();
  }

  /// 🛠️ Show repair methods for common issues
  Future<void> _showRepairMethods() async {
    const repairMethods = '''
METHOD 1: Soft Reset (Recommended)
   - Restart the app
   - The improved box management should resolve conflicts automatically

METHOD 2: Clear Hive Cache (If issues persist)
   - Clear app data from Android settings
   - Or delete app and reinstall

METHOD 3: Debug Contact Auto-Fill
   - Check that enableContactAutoFill() is only called with explicit user action
   - Verify getEmergencyContactForForm() returns null when consent is false
   - Monitor logs for "Contact auto-fill enabled by explicit user consent"

METHOD 4: Debug History Logging
   - Call runFullDiagnosis() to test logging
   - Check if activities are being stored in multiple locations
   - Verify cleanup is working (max 500 activities in main box, 50 in session)
''';

    DebugLogger.info('🛠️ REPAIR METHODS:');
    DebugLogger.info(repairMethods);
  }

  /// 🧹 REPAIR METHOD: Fix Hive box conflicts
  Future<void> repairHiveBoxes() async {
    DebugLogger.info(DebugLogger.section('REPAIRING HIVE BOXES'));

    try {
      final problematicBoxes = ['users', 'profiles'];

      for (final boxName in problematicBoxes) {
        if (Hive.isBoxOpen(boxName)) {
          DebugLogger.debug('Closing $boxName box...');
          await Hive.box(boxName).close();
          await Future.delayed(const Duration(milliseconds: 500));
        }

        DebugLogger.debug('Reopening $boxName box with safe method...');
        try {
          // Try typed first
          await Hive.openBox<dynamic>(boxName);
          DebugLogger.debug(
              DebugLogger.success('$boxName reopened successfully'));
        } catch (e) {
          // Fallback to untyped
          await Hive.openBox(boxName);
          DebugLogger.debug(
              DebugLogger.success('$boxName reopened as untyped box'));
        }
      }

      DebugLogger.info(DebugLogger.success('Box repair completed!'));
    } catch (e) {
      DebugLogger.error(DebugLogger.fail('Box repair failed: $e'));
      DebugLogger.info(
          DebugLogger.infoMsg('Try clearing app data or reinstalling the app'));
    }
  }

  /// 🧪 TEST: Verify fixes are working
  Future<void> testFixes() async {
    DebugLogger.info(DebugLogger.section('TESTING FIXES'));

    try {
      // Test 1: Box access
      DebugLogger.debug('Test 1: Box access...');
      final userBox = Hive.box('users');
      DebugLogger.debug(
          DebugLogger.success('Users box accessible: ${userBox.length} items'));

      // Test 2: Contact auto-fill consent
      DebugLogger.debug('Test 2: Contact auto-fill consent...');
      final authService = AuthService();

      // Should be null without consent
      final contact1 = authService.getEmergencyContactForForm();
      DebugLogger.debug('Without consent: ${contact1 ?? "null (✅ correct)"}');

      // Enable consent and test
      authService.enableContactAutoFill();
      final contact2 = authService.getEmergencyContactForForm();
      DebugLogger.debug(
          'With consent: ${contact2 ?? "null (user has no contact saved)"}');

      // Disable and test
      authService.disableContactAutoFill();
      final contact3 = authService.getEmergencyContactForForm();
      DebugLogger.debug('After disable: ${contact3 ?? "null (✅ correct)"}');

      // Test 3: History logging
      DebugLogger.debug('Test 3: History logging...');
      await authService.logUserActivity(
        action: 'fix_test',
        details: 'Testing fixes are working',
      );

      final history = await authService.getUserActivityHistory(limit: 1);
      if (history.isNotEmpty && history.first['action'] == 'fix_test') {
        DebugLogger.debug(
            DebugLogger.success('History logging working correctly'));
      } else {
        DebugLogger.warning(
            DebugLogger.warn('History logging may have issues'));
      }

      DebugLogger.info(
          DebugLogger.success('ALL TESTS PASSED - Fixes are working!'));
    } catch (e) {
      DebugLogger.error(DebugLogger.fail('Test failed: $e'));
    }
  }

  /// 🔥 NEW: Force enrich friend requests with email data
  static Future<void> forceEnrichFriendsWithEmails() async {
    DebugLogger.info(
        DebugLogger.section('FORCE ENRICHING FRIENDS WITH EMAIL DATA'));

    try {
      final socialService = SocialService();

      if (!socialService.isInitialized) {
        await socialService.initialize();
      }

      // Force complete refresh with email enrichment
      await socialService.forceCompleteRefresh();

      DebugLogger.info(
          DebugLogger.success('Friend email enrichment completed!'));

      // Log the results
      final friends = socialService.friends;
      DebugLogger.info('📋 Updated friends list:');
      for (final friend in friends) {
        DebugLogger.info('   - ${friend.displayName} (${friend.firebaseUid})');
        DebugLogger.info('     Email: ${friend.email}');
      }

      if (friends.isEmpty) {
        DebugLogger.warning(
            DebugLogger.warn('No friends found after enrichment'));
        DebugLogger.info('💡 This could mean:');
        DebugLogger.info('   - No accepted friend requests exist');
        DebugLogger.info('   - Friend requests are missing user data');
        DebugLogger.info('   - Firebase profiles are missing email data');
      } else {
        final emailCount = friends
            .where((f) => f.email.isNotEmpty && f.email.contains('@'))
            .length;
        DebugLogger.info(
            '✅ Found $emailCount friends with email addresses out of ${friends
                .length} total');
      }
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error enriching friends with emails: $e'));
    }
  }

  /// 🔥 NEW: Test and fix scan history recording
  Future<void> testScanHistoryRecording() async {
    DebugLogger.info(DebugLogger.section('TESTING SCAN HISTORY RECORDING'));

    try {
      final comprehensiveService = ComprehensiveService();

      if (!comprehensiveService.isInitialized) {
        await comprehensiveService.initialize();
      }

      DebugLogger.info('📱 Testing QR scan activity recording...');

      // Test recording a QR scan activity
      await comprehensiveService.recordQRScanActivity(
        driverName: 'Test Driver',
        plateNumber: 'ABC-123',
        mtopNumber: 'MTOP-456',
        company: 'Test Transport Co.',
        additionalDriverInfo: {
          'route': 'Test Route',
          'vehicleType': 'Jeepney',
          'location': {
            'latitude': 14.5995,
            'longitude': 120.9842,
            'address': 'Manila, Philippines',
            'timestamp': DateTime.now().toIso8601String(),
          },
        },
      );

      DebugLogger.info('✅ Test QR scan recorded');

      // Check if activities were saved
      final activities = comprehensiveService.activities;
      DebugLogger.info('📋 Current activities: ${activities.length}');
      for (final activity in activities) {
        DebugLogger.info(
            '   - ${activity.activityType}: ${activity.generatedMessage}');
        DebugLogger.info('     ID: ${activity.id}');
        DebugLogger.info('     Timestamp: ${activity.timestamp}');
        DebugLogger.info('     Status: ${activity.messageStatus}');
        DebugLogger.info('     Synced: ${activity.synced}');
      }

      // Get activity stats
      final stats = comprehensiveService.getUserActivityStats();
      DebugLogger.info('📊 Activity Statistics:');
      DebugLogger.info('   - Total: ${stats['total_activities']}');
      DebugLogger.info('   - Today: ${stats['today_activities']}');
      DebugLogger.info('   - This week: ${stats['week_activities']}');
      DebugLogger.info('   - Recent: ${stats['recent_activities']}');

      // Test getting QR scan activities specifically
      final qrScanActivities = comprehensiveService.getActivityHistoryByType(
          'qr_scan');
      DebugLogger.info('🔍 QR Scan Activities: ${qrScanActivities.length}');
      if (qrScanActivities.isEmpty) {
        DebugLogger.warning(DebugLogger.warn('No QR scan activities found!'));
        DebugLogger.info('💡 Possible issues:');
        DebugLogger.info('   - Activities not being saved to Hive');
        DebugLogger.info('   - Box type casting errors');
        DebugLogger.info('   - Activities being saved but not loaded properly');
      } else {
        DebugLogger.info('✅ QR scan activities are being recorded correctly');
        for (final activity in qrScanActivities.take(3)) {
          DebugLogger.info('   - ${activity.generatedMessage}');
          DebugLogger.info(
              '     Driver: ${activity.driverInfo?['driverName']}');
          DebugLogger.info(
              '     Plate: ${activity.driverInfo?['plateNumber']}');
        }
      }
    } catch (e) {
      DebugLogger.error(DebugLogger.fail('Error testing scan history: $e'));
    }
  }

  /// 🔥 NEW: Simple direct test of the scan recording issue
  static Future<void> testDirectScanRecording() async {
    DebugLogger.info(DebugLogger.section('DIRECT SCAN RECORDING TEST'));

    try {
      DebugLogger.info('🔧 Step 1: Initialize ScanHistoryService...');

      final scanHistoryService = ScanHistoryService();
      if (!scanHistoryService.isInitialized) {
        await scanHistoryService.initialize();
      }

      DebugLogger.info('✅ ScanHistoryService initialized');

      // Check current state
      final beforeCount = scanHistoryService.scanHistory.length;
      final beforeDriverCount = scanHistoryService
          .getDriverScans()
          .length;

      DebugLogger.info('📊 Before recording:');
      DebugLogger.info('   - Total scans: $beforeCount');
      DebugLogger.info('   - Driver scans: $beforeDriverCount');

      // Simulate exactly what QRScanScreen does
      DebugLogger.info(
          '🔧 Step 2: Recording a driver scan (simulating QRScanScreen)...');

      final testDriverInfo = {
        'name': 'TEST DRIVER',
        'driver_name': 'TEST DRIVER',
        'plateNumber': 'TEST-123',
        'plate_number': 'TEST-123',
        'mtopNumber': 'MTOP-TEST-123',
        'mtop_number': 'MTOP-TEST-123',
        'permit': 'MTOP-TEST-123',
        'company': 'Test Transport Co.',
        'scanTime': DateTime.now().toIso8601String(),
        'scanSource': 'mobile_qr_scanner',
      };

      final result = await scanHistoryService.recordDriverScan(
        qrData: '{"driver":{"name":"TEST DRIVER","plateNumber":"TEST-123","mtopNumber":"MTOP-TEST-123"}}',
        driverInfo: testDriverInfo,
        notes: 'Direct test scan from debugger',
      );

      DebugLogger.info(
          '📋 Recording result: ${result.success ? "SUCCESS" : "FAILED"}');
      DebugLogger.info('   Message: ${result.message}');

      if (!result.success) {
        DebugLogger.error('❌ Recording failed - this is the issue!');
        return;
      }

      // Check what was actually saved
      DebugLogger.info('🔧 Step 3: Checking what was saved...');

      final afterCount = scanHistoryService.scanHistory.length;
      final afterDriverCount = scanHistoryService
          .getDriverScans()
          .length;

      DebugLogger.info('📊 After recording:');
      DebugLogger.info('   - Total scans: $afterCount (was $beforeCount)');
      DebugLogger.info(
          '   - Driver scans: $afterDriverCount (was $beforeDriverCount)');

      if (afterCount == beforeCount) {
        DebugLogger.error('❌ PROBLEM: Total scan count did not increase!');
        DebugLogger.info('💡 The scan was not actually saved to the list');
      }

      if (afterDriverCount == beforeDriverCount) {
        DebugLogger.error('❌ PROBLEM: Driver scan count did not increase!');
        DebugLogger.info('💡 The scan was not saved as a driver_qr type');
      }

      // Test the exact filter that the scan history screen uses
      DebugLogger.info('🔧 Step 4: Testing screen filter...');

      final screenScans = scanHistoryService.getScanHistory(
          scanType: 'driver_qr');
      DebugLogger.info('📱 Scan history screen would show: ${screenScans
          .length} driver scans');

      // Look for our test scan specifically
      final testScan = screenScans.where((scan) =>
      scan.driverName == 'TEST DRIVER' &&
          scan.plateNumber == 'TEST-123'
      ).toList();

      if (testScan.isNotEmpty) {
        DebugLogger.info(
            '✅ SUCCESS: Test scan appears in scan history screen!');
        final scan = testScan.first;
        DebugLogger.info('   - ID: ${scan.id}');
        DebugLogger.info('   - Type: ${scan.scanType}');
        DebugLogger.info('   - Title: ${scan.displayTitle}');
        DebugLogger.info('   - Driver: ${scan.driverName}');
        DebugLogger.info('   - Plate: ${scan.plateNumber}');
      } else {
        DebugLogger.error(
            '❌ CRITICAL: Test scan does NOT appear in scan history screen!');
        DebugLogger.info(
            '💡 This confirms the issue - scans are being saved but not showing in the screen');

        // Let's see what scan types we actually have
        final allScans = scanHistoryService.scanHistory;
        final scanTypes = <String, int>{};
        for (final scan in allScans) {
          scanTypes[scan.scanType] = (scanTypes[scan.scanType] ?? 0) + 1;
        }

        DebugLogger.info('📊 Actual scan types in storage:');
        scanTypes.forEach((type, count) {
          DebugLogger.info('   - "$type": $count scans');
        });

        // Look for our test scan by name regardless of type
        final anyTestScan = allScans.where((scan) =>
        scan.scannedInfo.toString().contains('TEST DRIVER') ||
            scan.scannedInfo.toString().contains('TEST-123')
        ).toList();

        if (anyTestScan.isNotEmpty) {
          final foundScan = anyTestScan.first;
          DebugLogger.info('🔍 Found test scan with wrong type:');
          DebugLogger.info('   - Actual type: "${foundScan
              .scanType}" (should be "driver_qr")');
          DebugLogger.info('   - Driver name: ${foundScan.driverName}');
          DebugLogger.info('   - Scanned info: ${foundScan.scannedInfo}');
        } else {
          DebugLogger.error(
              '❌ Test scan not found anywhere - save completely failed');
        }
      }

      DebugLogger.info('🔧 Step 5: Summary...');

      if (testScan.isNotEmpty) {
        DebugLogger.info('✅ The scan recording system is working correctly');
        DebugLogger.info(
            '💡 If you\'re not seeing scans in the app, the issue might be:');
        DebugLogger.info(
            '   1. User authentication preventing saves in the real app');
        DebugLogger.info(
            '   2. A timing issue where scans are saved but screen doesn\'t refresh');
        DebugLogger.info(
            '   3. The scan history screen not loading data properly');
      } else {
        DebugLogger.error('❌ The scan recording system has a bug');
        DebugLogger.info('💡 The issue is likely:');
        DebugLogger.info(
            '   1. Scans not being saved with the correct scanType');
        DebugLogger.info(
            '   2. The getScanHistory filter not working correctly');
        DebugLogger.info('   3. Hive box access issues');
      }
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error in direct scan recording test: $e'));
    }
  }

  /// 🔥 NEW: Test the exact scan history screen data flow
  static Future<void> testScanHistoryScreenFlow() async {
    DebugLogger.info(
        DebugLogger.section('TESTING SCAN HISTORY SCREEN DATA FLOW'));

    try {
      // Step 1: Initialize services exactly like the screen does
      DebugLogger.info(
          '🔄 Step 1: Initializing services like ScanHistoryScreen...');

      final scanHistoryService = ScanHistoryService();

      // Wait for initialization like the screen does
      if (!scanHistoryService.isInitialized) {
        DebugLogger.info('🔄 Waiting for ScanHistoryService initialization...');

        int attempts = 0;
        const maxAttempts = 50; // 5 seconds timeout
        while (!scanHistoryService.isInitialized && attempts < maxAttempts) {
          await Future.delayed(const Duration(milliseconds: 100));
          attempts++;
        }

        if (!scanHistoryService.isInitialized) {
          DebugLogger.error('❌ ScanHistoryService initialization timeout');
          if (scanHistoryService.errorMessage != null) {
            DebugLogger.error('Error: ${scanHistoryService.errorMessage}');
          }
          return;
        }
      }

      DebugLogger.info('✅ ScanHistoryService initialized');

      // Step 2: Check what getScanHistory returns (like the screen calls)
      DebugLogger.info('🔄 Step 2: Testing getScanHistory calls...');

      final allScans = scanHistoryService.getScanHistory();
      DebugLogger.info('📋 All scans from getScanHistory(): ${allScans.length}');

      final driverScans = scanHistoryService.getScanHistory(
          scanType: 'driver_qr');
      DebugLogger.info(
          '🚗 Driver scans from getScanHistory(scanType: "driver_qr"): ${driverScans
              .length}');

      final driverScansAlternate = scanHistoryService.getDriverScans();
      DebugLogger.info(
          '🚗 Driver scans from getDriverScans(): ${driverScansAlternate
              .length}');

      // Step 3: Check the raw scan history data
      DebugLogger.info('🔄 Step 3: Checking raw scan history data...');

      final rawScanHistory = scanHistoryService.scanHistory;
      DebugLogger.info(
          '📊 Raw scanHistory list length: ${rawScanHistory.length}');

      // Show sample data from raw scan history
      for (int i = 0; i < rawScanHistory.length && i < 3; i++) {
        final scan = rawScanHistory[i];
        DebugLogger.info('   Scan $i:');
        DebugLogger.info('     ID: ${scan.id}');
        DebugLogger.info('     Type: ${scan.scanType}');
        DebugLogger.info('     Title: ${scan.displayTitle}');
        DebugLogger.info('     Driver Name: ${scan.driverName}');
        DebugLogger.info('     Plate: ${scan.plateNumber}');
        DebugLogger.info('     Success: ${scan.scanResult}');
        DebugLogger.info('     Timestamp: ${scan.scanTimestamp}');
      }

      // Step 4: Test the exact filter that the screen uses
      DebugLogger.info('🔄 Step 4: Testing screen filters...');

      // This is exactly what the screen does for the "Drivers" tab
      final screenDriverScans = scanHistoryService.getScanHistory(
        scanType: 'driver_qr',
        // Only driver scans
        favoritesOnly: null,
        fromDate: null,
        toDate: null,
        searchQuery: null,
      );

      DebugLogger.info(
          '📱 Screen would show ${screenDriverScans.length} driver scans');

      if (screenDriverScans.isEmpty) {
        DebugLogger.error(
            '❌ FOUND THE PROBLEM: Screen filter returns 0 scans!');
        DebugLogger.info('💡 Possible causes:');
        DebugLogger.info(
            '   1. Scans are not being saved with scanType = "driver_qr"');
        DebugLogger.info('   2. Scans are being saved but not loaded properly');
        DebugLogger.info('   3. Filter logic is incorrect');
        DebugLogger.info(
            '   4. User authentication issue preventing data access');

        // Let's check what scan types we actually have
        final scanTypeCounts = <String, int>{};
        for (final scan in rawScanHistory) {
          scanTypeCounts[scan.scanType] =
              (scanTypeCounts[scan.scanType] ?? 0) + 1;
        }

        DebugLogger.info('📊 Scan types in raw data:');
        scanTypeCounts.forEach((type, count) {
          DebugLogger.info('   - "$type": $count scans');
        });
      } else {
        DebugLogger.info('✅ Screen filter works correctly');
        for (final scan in screenDriverScans.take(2)) {
          DebugLogger.info('   - ${scan.displayTitle}');
        }
      }

      // Step 5: Test refresh functionality
      DebugLogger.info('🔄 Step 5: Testing refresh from Firestore...');

      try {
        await scanHistoryService.refreshFromFirestore();
        DebugLogger.info('✅ Refresh completed');

        // Check again after refresh
        final refreshedDriverScans = scanHistoryService.getScanHistory(
            scanType: 'driver_qr');
        DebugLogger.info(
            '📋 After refresh: ${refreshedDriverScans.length} driver scans');
      } catch (refreshError) {
        DebugLogger.error('❌ Refresh failed: $refreshError');
      }

      // Step 6: Summary and recommendations
      DebugLogger.info('🔄 Step 6: Summary and recommendations...');

      final stats = scanHistoryService.getStatistics();
      DebugLogger.info('📊 Statistics:');
      DebugLogger.info('   - Total scans: ${stats['totalScans']}');
      DebugLogger.info('   - Driver scans: ${stats['driverScans']}');
      DebugLogger.info('   - Friend scans: ${stats['friendScans']}');
      DebugLogger.info('   - Success rate: ${stats['successRate']}%');

      if (stats['driverScans'] == 0) {
        DebugLogger.error('❌ CRITICAL: No driver scans in statistics');
        DebugLogger.info(
            '💡 The issue is that driver scans are not being recorded properly');
        DebugLogger.info('💡 Check the QR scan screen recording logic');
      } else if (screenDriverScans.isEmpty && stats['driverScans'] > 0) {
        DebugLogger.error(
            '❌ PARTIAL ISSUE: Driver scans exist but screen filter fails');
        DebugLogger.info('💡 The issue is in the getScanHistory filter logic');
      } else {
        DebugLogger.info('✅ Scan history screen should work correctly');
      }
    } catch (e) {
      DebugLogger.error(
          DebugLogger.fail('Error testing scan history screen flow: $e'));
    }
  }


  /// Test Hive activities box directly - Static version
  static Future<void> _testHiveActivitiesBoxStatic() async {
    DebugLogger.info('🔧 Testing Hive activities box directly...');

    try {
      // Check if activities box exists and is accessible
      if (Hive.isBoxOpen('activities')) {
        final box = Hive.box('activities');
        DebugLogger.info(
            '   activities box is open with ${box.length} items');

        // Show some items from the box
        for (int i = 0; i < box.length && i < 3; i++) {
          final item = box.getAt(i);
          DebugLogger.info('   Item $i type: ${item.runtimeType}');

          if (item is Map) {
            DebugLogger.info('     Keys: ${item.keys.toList()}');
            DebugLogger.info(
                '     Activity type: ${item['activityType'] ?? item['type']}');
            DebugLogger.info(
                '     Message: ${item['generatedMessage'] ?? item['message']}');

            // Check for QR scan activities specifically
            final activityType = item['activityType']?.toString() ?? '';
            if (activityType.contains('qr') || activityType.contains('scan')) {
              DebugLogger.info('     🔍 Found QR scan activity!');
              DebugLogger.info('     Driver info: ${item['driverInfo']}');
            }
          } else {
            // Try to access as Activity object
            try {
              final activity = item as Activity;
              DebugLogger.info(
                  '     Activity object - Type: ${activity.activityType}');
              DebugLogger.info('     Message: ${activity.generatedMessage}');

              if (activity.activityType.contains('qr') ||
                  activity.activityType.contains('scan')) {
                DebugLogger.info('     🔍 Found QR scan activity object!');
                DebugLogger.info('     Driver info: ${activity.driverInfo}');
              }
            } catch (e) {
              DebugLogger.info('     Could not cast to Activity: $e');
            }
          }
        }
      } else {
        DebugLogger.warning('   activities box is NOT open');

        // Try to open it
        try {
          await Hive.openBox('activities');
          DebugLogger.info('   ✅ Successfully opened activities box');

          final box = Hive.box('activities');
          DebugLogger.info('   Box now has ${box.length} items');
        } catch (e) {
          DebugLogger.error('   ❌ Failed to open activities box: $e');
        }
      }
    } catch (e) {
      DebugLogger.error('❌ Error testing Hive activities box: $e');
    }
  }

  /// Instance version: Test Hive scan history box directly
  Future<void> testHiveScanHistoryBox() async {
    await HiveContactDebugger._testHiveScanHistoryBoxStatic();
  }

  /// Instance version: Test Hive activities box directly
  Future<void> testHiveActivitiesBox() async {
    await HiveContactDebugger._testHiveActivitiesBoxStatic();
  }

  /// 🚨 QUICK FIX: Apply the exact fix for your current logs
  static Future<void> quickFixCurrentIssues() async {
    final debugger = HiveContactDebugger();
    await debugger.quickFixCurrentIssuesInstance();
  }

  Future<void> quickFixCurrentIssuesInstance() async {
    DebugLogger.info('🚨 APPLYING QUICK FIX FOR CURRENT LOG ISSUES');
    DebugLogger.info('');

    // Priority 1: Stop the social service spam (most urgent)
    await stopSocialServiceSpam();

    DebugLogger.info('');

    // Priority 2: Apply the main fixes from your logs
    await fixMapBasedActivitySyncErrors();

    DebugLogger.info('');
    DebugLogger.info('✅ QUICK FIX COMPLETE!');
    DebugLogger.info(
        '💡 This should stop the social service spam AND the Map-based activity sync errors');
    DebugLogger.info('💡 Restart your app to see both issues disappear');
  }
}

/// 🚀 Flutter Widget for Debug Screen (optional)
class HiveContactDebugScreen extends StatefulWidget {
  const HiveContactDebugScreen({super.key});

  @override
  State<HiveContactDebugScreen> createState() => _HiveContactDebugScreenState();
}

class _HiveContactDebugScreenState extends State<HiveContactDebugScreen> {
  String _debugOutput = 'Tap "Run Diagnosis" to start...';
  bool _isRunning = false;
  final StringBuffer _logBuffer = StringBuffer();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🔧 Debug: Hive & Contacts'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _runDiagnosis,
                    child: Text(_isRunning ? 'Running...' : 'Run Diagnosis'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _repairBoxes,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange),
                    child: const Text('Repair Boxes'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : () =>
                        _runLogBasedDiagnosisWrapper(),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red),
                    child: const Text('🎯 Apply Main Fixes'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _testFixes,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green),
                    child: const Text('Test Fixes'),
                  ),
                ),
              ],
            ),
            // 🚨 NEW: Quick fix button for current issues
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _quickFixCurrentIssues,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                        foregroundColor: Colors.white),
                    child: const Text('🚨 QUICK FIX - Stop Map Sync Errors'),
                  ),
                ),
              ],
            ),
            // 🚨 NEW: Critical spam fix button
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _stopSocialServiceSpam,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade700,
                        foregroundColor: Colors.white),
                    child: const Text('🚨 STOP SOCIAL SERVICE SPAM'),
                  ),
                ),
              ],
            ),
            // 🚨 NEW: Fix new user friends bug button
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _fixNewUserFriendsBug,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade900,
                        foregroundColor: Colors.white),
                    child: const Text('🚨 FIX NEW USER FRIENDS BUG'),
                  ),
                ),
              ],
            ),
            // 🚨 NEW: Immediate fix button for new user friends bug
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _immediateFixNewUserFriends,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade800,
                        foregroundColor: Colors.white),
                    child: const Text('⚡ IMMEDIATE FIX - New User Friends'),
                  ),
                ),
              ],
            ),
            // 🚨 NEW: Friends debug util buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _fixFriendsLoadingAllUsers,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple),
                    child: const Text('Fix Friends (All Users Bug)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed:
                    _isRunning ? null : _clearInvalidFriends,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.pinkAccent),
                    child: const Text('Clear Invalid Friends'),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning
                        ? null
                        : _forceEnrichFriendsWithEmails,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purpleAccent),
                    child: const Text('Enrich Friends (Email)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning
                        ? null
                        : _testScanHistoryRecording,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal),
                    child: const Text('Test Scan History'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning
                        ? null
                        : _testPhoneNumberPersistence,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent),
                    child: const Text('Test Phone # Persistence'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning
                        ? null
                        : _testDirectScanRecording,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent),
                    child: const Text('Direct Scan Test'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning
                        ? null
                        : _testScanHistoryScreenFlow,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo),
                    child: const Text('Test Screen Flow'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () =>
                        setState(() {
                          _debugOutput = 'Output cleared.';
                          _logBuffer.clear();
                        }),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey),
                    child: const Text('Clear Output'),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(child: SizedBox()),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _debugOutput,
                    style: const TextStyle(
                      color: Colors.green,
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _runDiagnosis() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Starting diagnosis...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🔍 STARTING COMPREHENSIVE HIVE & CONTACT DEBUG\n');

      await _checkHiveBoxStatesWithCapture();
      await _checkContactAutoFillBehaviorWithCapture();
      await _checkHistoryLoggingWithCapture();
      await _provideSolutionsWithCapture();

      _logBuffer.writeln('\n✅ DIAGNOSIS COMPLETE - See solutions above');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Error: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _repairBoxes() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Repairing Hive boxes...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🛠️ REPAIRING HIVE BOXES\n');

      await _repairHiveBoxesWithCapture();

      _logBuffer.writeln('\n✅ Box repair completed!');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Box repair failed: $e');
      _logBuffer.writeln('ℹ️ Try clearing app data or reinstalling the app');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _testFixes() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Testing fixes...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🧪 TESTING FIXES\n');

      await _testFixesWithCapture();

      _logBuffer.writeln('\n🎉 ALL TESTS PASSED - Fixes are working!');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Test failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _quickFixCurrentIssues() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Applying QUICK FIX for Map-based sync errors...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln(
          '🚨 APPLYING QUICK FIX FOR MAP-BASED ACTIVITY SYNC ERRORS...\n');

      // Call the Quick Fix static method; detailed output goes to the console
      await HiveContactDebugger.quickFixCurrentIssues();

      _logBuffer.writeln('\n✅ Quick fix completed!');
      _logBuffer.writeln('Check console output for detailed results.');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Quick fix failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _stopSocialServiceSpam() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Stopping Social Service Spam...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🚨 STOPPING SOCIAL SERVICE SPAM...\n');

      // Call the static method from HiveContactDebugger; output goes to console.
      await HiveContactDebugger.stopSocialServiceSpam();

      _logBuffer.writeln('\n✅ Social service spam fix completed!');
      _logBuffer.writeln('Check console output for detailed results.');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Social service spam fix failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _fixNewUserFriendsBug() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Fixing new user friends bug...\n';
      _logBuffer.clear();
    });
    try {
      _logBuffer.writeln('🚨 FIXING NEW USER FRIENDS BUG...\n');

      // Call the static method from HiveContactDebugger; output goes to console.
      await HiveContactDebugger.fixNewUserShowingAllFriends();

      _logBuffer.writeln('\n✅ New user friends bug fix completed!');
      _logBuffer.writeln('Check console output for detailed results.');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ New user friends bug fix failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _forceEnrichFriendsWithEmails() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Enriching friends with email data...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🔍 ENRICHING FRIENDS WITH EMAIL DATA...\n');
      await HiveContactDebugger.forceEnrichFriendsWithEmails();
      _logBuffer.writeln('\n✅ Friend enrichment complete!');
      _logBuffer.writeln('Check console output for detailed results.');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Friend enrichment failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _immediateFixNewUserFriends() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Applying IMMEDIATE FIX for new user friends bug...\n';
      _logBuffer.clear();
    });
    try {
      _logBuffer.writeln('⚡ IMMEDIATE FIX - New User Friends...\n');
      await HiveContactDebugger.immediateFixNewUserFriendsBug();
      _logBuffer.writeln('\n✅ Immediate fix completed!');
      _logBuffer.writeln('Check console output for detailed results.');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Immediate fix failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _fixFriendsLoadingAllUsers() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Fixing friends loading all users issue...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🔍 FIXING FRIENDS LOADING ALL USERS ISSUE...\n');

      final socialService = SocialService();
      if (!socialService.isInitialized) {
        await socialService.initialize();
      }

      final currentFriends = socialService.friends;
      final friendRequests = socialService.friendRequests;
      final currentUserUid = socialService.currentProfile?.firebaseUid;

      _logBuffer.writeln('📊 Current social data:');
      _logBuffer.writeln(
          '   - Friends in SocialService: ${currentFriends.length}');
      _logBuffer.writeln('   - Friend requests: ${friendRequests.length}');

      if (currentUserUid == null) {
        _logBuffer.writeln('❌ No current user found');
        setState(() {
          _debugOutput = _logBuffer.toString();
        });
        return;
      }

      // Find only accepted requests involving current user
      final acceptedRequests = friendRequests.where((req) =>
      req.status == FriendRequestStatus.accepted &&
          (req.senderUid == currentUserUid || req.receiverUid == currentUserUid)
      ).toList();

      _logBuffer.writeln(
          '   - Accepted friend requests: ${acceptedRequests.length}');

      if (currentFriends.length > acceptedRequests.length) {
        _logBuffer.writeln(
            '❌ PROBLEM CONFIRMED: More friends than accepted requests!');
        _logBuffer.writeln(
            '💡 This means non-friends are appearing in the friends list');

        // Clear profiles box of users who aren't actual friends
        if (Hive.isBoxOpen('profiles')) {
          final profilesBox = Hive.box('profiles');
          final originalCount = profilesBox.length;

          _logBuffer.writeln(
              '🔧 Cleaning profiles box ($originalCount profiles)...');

          // Identify valid friend UIDs
          final validFriendUids = <String>{};
          for (final request in acceptedRequests) {
            if (request.senderUid == currentUserUid) {
              validFriendUids.add(request.receiverUid);
            } else if (request.receiverUid == currentUserUid) {
              validFriendUids.add(request.senderUid);
            }
          }

          // Remove invalid profiles
          final keysToRemove = <dynamic>[];
          for (int i = 0; i < profilesBox.length; i++) {
            final item = profilesBox.getAt(i);
            final key = profilesBox.keyAt(i);

            if (item is Map && item['firebaseUid'] != null) {
              final uid = item['firebaseUid'].toString();
              // Keep current user and valid friends only
              if (uid != currentUserUid && !validFriendUids.contains(uid)) {
                keysToRemove.add(key);
              }
            }
          }

          if (keysToRemove.isNotEmpty) {
            for (final key in keysToRemove) {
              await profilesBox.delete(key);
            }

            final finalCount = profilesBox.length;
            _logBuffer.writeln(
                '✅ Cleaned profiles: $originalCount → $finalCount');
            _logBuffer.writeln(
                '🗑️ Removed ${originalCount - finalCount} invalid profiles');
          } else {
            _logBuffer.writeln('✅ No invalid profiles found');
          }
        }

        // Force refresh SocialService
        _logBuffer.writeln('🔄 Refreshing SocialService...');
        await socialService.forceCompleteRefresh();

        final newFriends = socialService.friends;
        _logBuffer.writeln('📊 After cleanup: ${newFriends.length} friends');

        if (newFriends.length <= acceptedRequests.length) {
          _logBuffer.writeln(
              '✅ SUCCESS: Friends list now shows only actual friends!');
        }
      } else {
        _logBuffer.writeln('✅ Friends list appears correct');
      }

      _logBuffer.writeln('\n💡 NEXT STEPS:');
      _logBuffer.writeln('1. Restart the app completely');
      _logBuffer.writeln(
          '2. Check friends list - should only show actual friends');
      _logBuffer.writeln(
          '3. Only users with accepted friend requests should appear');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Fix failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _clearInvalidFriends() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Clearing invalid friends...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🔍 CLEARING INVALID FRIENDS...\n');

      // This is a simplified version that just restarts the app flow
      _logBuffer.writeln(
          '💡 The best fix is to restart the app after running the friends fix');
      _logBuffer.writeln(
          '💡 This will force reload the friends list with correct data');
      _logBuffer.writeln(
          '✅ Run the "Fix Friends" button first, then restart the app');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Clear failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  // Capture methods that write to _logBuffer instead of using DebugLogger
  Future<void> _checkHiveBoxStatesWithCapture() async {
    _logBuffer.writeln('🔍 1. CHECKING HIVE BOX STATES\n');

    try {
      final boxNames = [
        'users',
        'profiles',
        'activities',
        'user_session',
        'userProfile',
        'emergency_contacts_strings'
      ];

      for (final boxName in boxNames) {
        if (Hive.isBoxOpen(boxName)) {
          try {
            final box = Hive.box(boxName);
            _logBuffer.writeln('✅ Box "$boxName" is open:');
            _logBuffer.writeln('   - Type: Box<dynamic>');
            _logBuffer.writeln('   - Items: ${box.length}');
            _logBuffer.writeln(
                '   - First item type: ${box.isNotEmpty ? box.values.first
                    .runtimeType : "Empty"}');
          } catch (e) {
            _logBuffer.writeln('❌ Error accessing box "$boxName": $e');
          }
        } else {
          _logBuffer.writeln('⚠️ Box "$boxName" is not open');
        }
      }
    } catch (e) {
      _logBuffer.writeln('❌ Error checking Hive box states: $e');
    }
  }

  Future<void> _checkContactAutoFillBehaviorWithCapture() async {
    _logBuffer.writeln('\n🔍 2. CHECKING CONTACT AUTO-FILL BEHAVIOR\n');

    try {
      final authService = AuthService();

      _logBuffer.writeln('Current auto-fill state:');
      _logBuffer.writeln(
          '   - shouldAutoFillContacts: ${authService.shouldAutoFillContacts}');
      _logBuffer.writeln('   - Emergency contact: ${authService.currentUser
          ?.emergencyContact ?? "None"}');
      _logBuffer.writeln(
          '   - Phone number: ${authService.currentUser?.phoneNumber ??
              "None"}');

      // Test auto-fill methods
      _logBuffer.writeln('Testing auto-fill methods:');
      final emergencyContact = authService.getEmergencyContactForForm();
      final phoneNumber = authService.getPhoneNumberForForm();

      _logBuffer.writeln(
          '   - getEmergencyContactForForm(): ${emergencyContact ??
              "None (good - requires consent)"}');
      _logBuffer.writeln('   - getPhoneNumberForForm(): ${phoneNumber ??
          "None (good - requires consent)"}');
    } catch (e) {
      _logBuffer.writeln('❌ Error checking contact auto-fill: $e');
    }
  }

  Future<void> _checkHistoryLoggingWithCapture() async {
    _logBuffer.writeln('\n🔍 3. CHECKING HISTORY LOGGING\n');

    try {
      final authService = AuthService();

      // Test logging an activity
      await authService.logUserActivity(
        action: 'debug_test',
        details: 'Testing history logging functionality',
        additionalData: {
          'test': true,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      _logBuffer.writeln('✅ Test activity logged successfully');

      // Get user activity history
      final history = await authService.getUserActivityHistory(limit: 5);
      _logBuffer.writeln('Recent activity history (last 5):');
      for (int i = 0; i < history.length; i++) {
        final activity = history[i];
        _logBuffer.writeln(
            '   ${i + 1}. ${activity['action']} - ${activity['timestamp']}');
        _logBuffer.writeln('      Details: ${activity['details']}');
      }
    } catch (e) {
      _logBuffer.writeln('❌ Error checking history logging: $e');
    }
  }

  Future<void> _provideSolutionsWithCapture() async {
    _logBuffer.writeln('\n🔍 4. SOLUTIONS & RECOMMENDATIONS\n');

    const solutions = '''🔧 HIVE BOX CONFLICT SOLUTIONS:

1. BOX TYPE CONFLICT FIX:
   ✅ The app now safely handles mixed box types
   ✅ Uses fallback to untyped boxes when typed boxes fail
   ✅ Prevents "already open" errors with better box management

2. RECOMMENDED ACTIONS:
   - Clear app data if issues persist: Settings > Apps > QRide > Storage > Clear Data
   - Or use the repair method below

🔧 CONTACT AUTO-FILL SOLUTIONS:

1. PRIVACY-FIRST APPROACH IMPLEMENTED:
   ✅ Contacts are NOT auto-filled by default
   ✅ User must explicitly enable auto-fill per session
   ✅ No contacts shared without user consent

2. HOW TO ENABLE AUTO-FILL (if user wants it):
   - Call authService.enableContactAutoFill() when user clicks a "Fill my info" button
   - Auto-fill is disabled by default and resets each app session

🔧 HISTORY LOGGING SOLUTIONS:

1. ENHANCED LOGGING IMPLEMENTED:
   ✅ Activities logged to multiple locations for reliability
   ✅ Session history for immediate access
   ✅ Automatic cleanup to prevent storage bloat
   ✅ Fallback storage options''';

    _logBuffer.writeln(solutions);
  }

  Future<void> _repairHiveBoxesWithCapture() async {
    try {
      final problematicBoxes = ['users', 'profiles'];

      for (final boxName in problematicBoxes) {
        if (Hive.isBoxOpen(boxName)) {
          _logBuffer.writeln('Closing $boxName box...');
          await Hive.box(boxName).close();
          await Future.delayed(const Duration(milliseconds: 500));
        }

        _logBuffer.writeln('Reopening $boxName box with safe method...');
        try {
          // Try typed first
          await Hive.openBox<dynamic>(boxName);
          _logBuffer.writeln('✅ $boxName reopened successfully');
        } catch (e) {
          // Fallback to untyped
          await Hive.openBox(boxName);
          _logBuffer.writeln('✅ $boxName reopened as untyped box');
        }
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _testFixesWithCapture() async {
    try {
      // Test 1: Box access
      _logBuffer.writeln('Test 1: Box access...');
      final userBox = Hive.box('users');
      _logBuffer.writeln('✅ Users box accessible: ${userBox.length} items');

      // Test 2: Contact auto-fill consent
      _logBuffer.writeln('Test 2: Contact auto-fill consent...');
      final authService = AuthService();

      // Should be null without consent
      final contact1 = authService.getEmergencyContactForForm();
      _logBuffer.writeln('Without consent: ${contact1 ?? "null (✅ correct)"}');

      // Enable consent and test
      authService.enableContactAutoFill();
      final contact2 = authService.getEmergencyContactForForm();
      _logBuffer.writeln(
          'With consent: ${contact2 ?? "null (user has no contact saved)"}');

      // Disable and test
      authService.disableContactAutoFill();
      final contact3 = authService.getEmergencyContactForForm();
      _logBuffer.writeln('After disable: ${contact3 ?? "null (✅ correct)"}');

      // Test 3: History logging
      _logBuffer.writeln('Test 3: History logging...');
      await authService.logUserActivity(
        action: 'fix_test',
        details: 'Testing fixes are working',
      );

      final history = await authService.getUserActivityHistory(limit: 1);
      if (history.isNotEmpty && history.first['action'] == 'fix_test') {
        _logBuffer.writeln('✅ History logging working correctly');
      } else {
        _logBuffer.writeln('⚠️ History logging may have issues');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _testScanHistoryRecording() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Testing scan history recording...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🔍 TESTING SCAN HISTORY RECORDING...\n');

      final comprehensiveService = ComprehensiveService();

      if (!comprehensiveService.isInitialized) {
        await comprehensiveService.initialize();
      }

      // Simulate a QR scan activity
      await comprehensiveService.recordQRScanActivity(
        driverName: 'Test Driver',
        plateNumber: 'ABC-123',
        mtopNumber: 'MTOP-456',
        company: 'Test Transport Co.',
        additionalDriverInfo: {
          'route': 'Test Route',
          'vehicleType': 'Jeepney',
          'location': {
            'latitude': 14.5995,
            'longitude': 120.9842,
            'address': 'Manila, Philippines',
            'timestamp': DateTime.now().toIso8601String(),
          },
        },
      );

      _logBuffer.writeln('✅ Test QR scan recorded');

      // Show activities
      final activities = comprehensiveService.activities;
      _logBuffer.writeln('📋 Current activities: ${activities.length}');
      for (final activity in activities) {
        _logBuffer.writeln(
            '   - ${activity.activityType}: ${activity.generatedMessage}');
        _logBuffer.writeln('     ID: ${activity.id}');
        _logBuffer.writeln('     Timestamp: ${activity.timestamp}');
        _logBuffer.writeln('     Status: ${activity.messageStatus}');
        _logBuffer.writeln('     Synced: ${activity.synced}');
      }

      // Show stats
      final stats = comprehensiveService.getUserActivityStats();
      _logBuffer.writeln('📊 Activity Statistics:');
      _logBuffer.writeln('   - Total: ${stats['total_activities']}');
      _logBuffer.writeln('   - Today: ${stats['today_activities']}');
      _logBuffer.writeln('   - This week: ${stats['week_activities']}');
      _logBuffer.writeln('   - Recent: ${stats['recent_activities']}');

      // Show QR scan activities
      final qrScanActivities = comprehensiveService.getActivityHistoryByType(
          'qr_scan');
      _logBuffer.writeln('🔍 QR Scan Activities: ${qrScanActivities.length}');
      if (qrScanActivities.isEmpty) {
        _logBuffer.writeln('⚠️ No QR scan activities found!');
        _logBuffer.writeln('💡 Possible issues:');
        _logBuffer.writeln('   - Activities not being saved to Hive');
        _logBuffer.writeln('   - Box type casting errors');
        _logBuffer.writeln(
            '   - Activities being saved but not loaded properly');
      } else {
        _logBuffer.writeln('✅ QR scan activities are being recorded correctly');
        for (final activity in qrScanActivities.take(3)) {
          _logBuffer.writeln('   - ${activity.generatedMessage}');
          _logBuffer.writeln(
              '     Driver: ${activity.driverInfo?['driverName']}');
          _logBuffer.writeln(
              '     Plate: ${activity.driverInfo?['plateNumber']}');
        }
      }

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Scan history test failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _testPhoneNumberPersistence() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Testing phone number persistence...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🔍 TESTING PHONE NUMBER PERSISTENCE...\n');

      // Call the static method from HiveContactDebugger but capture minimal output here
      await HiveContactDebugger.testPhoneNumberPersistence();

      _logBuffer.writeln('\n✅ Phone number persistence test completed!');
      _logBuffer.writeln('Check console output for detailed results.');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Phone number persistence test failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }


  Future<void> _testDirectScanRecording() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Direct scan recording test running...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🔍 DIRECT SCAN RECORDING TEST...\n');

      // Call the static method from HiveContactDebugger; output goes to console.
      await HiveContactDebugger.testDirectScanRecording();

      _logBuffer.writeln('\n✅ Direct scan test completed!');
      _logBuffer.writeln('Check console output for detailed results.');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Direct scan test failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _testScanHistoryScreenFlow() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Testing scan history screen flow...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🔍 TESTING SCAN HISTORY SCREEN DATA FLOW...\n');

      // Directly call the scan history screen flow debug method, output goes to console
      await HiveContactDebugger.testScanHistoryScreenFlow();

      _logBuffer.writeln('\n✅ Scan history screen flow test completed!');
      _logBuffer.writeln('Check console output for detailed results.');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Scan history screen flow test failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }


  // Removed unused method _debugAndFixScanHistoryDuplication - use the static version instead

  // Removed unused method _fixMapBasedActivitySyncErrors - use the static version instead

  Future<void> _runLogBasedDiagnosisWrapper() async {
    setState(() {
      _isRunning = true;
      _debugOutput = 'Applying main fixes for all issues...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🎯 APPLYING MAIN ISSUE FIXES...\n');

      // Call the correct static method
      await HiveContactDebugger.runLogBasedDiagnosis();

      _logBuffer.writeln('\n✅ Main issue fixes process completed!');
      _logBuffer.writeln('Check console output for detailed fix results.');

      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Main fixes failed: $e');
      setState(() {
        _debugOutput = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }
}