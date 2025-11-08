// Emergency Reset Script for QRide App
// This script resets all local data and storage for troubleshooting

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

/// Emergency reset function for QRide app data
Future<void> emergencyReset() async {
  debugPrint('🚨 EMERGENCY RESET INITIATED');
  debugPrint('This will delete all local app data');
  debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  debugPrint('⚠️ WARNING: This action cannot be undone!');
  debugPrint('All profiles, friends, and messages will be lost');
  debugPrint('Firebase data will remain intact');
  debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  debugPrint('Starting emergency reset in 3 seconds...');
  debugPrint('Press Ctrl+C to cancel');

  // Wait 3 seconds for user to cancel
  await Future.delayed(const Duration(seconds: 3));

  try {
    debugPrint('🔥 STEP 1: Closing all Hive boxes...');

    // List of all known boxes in QRide
    final boxNames = [
      'users',
      'profiles',
      'friend_requests',
      'drivers_admin',
      'messages',
      'ride_logs',
      'activities',
      'emergency_contacts',
      'chat_messages',
      'pending_sms',
      'pending_app_messages',
      'settings',
      'json_profiles',
      'json_friend_requests',
    ];

    // Close all boxes if they're open
    for (final boxName in boxNames) {
      try {
        if (Hive.isBoxOpen(boxName)) {
          await Hive.box(boxName).close();
          debugPrint('✅ Closed $boxName box');
        }
      } catch (e) {
        debugPrint('⚠️ Error closing $boxName: $e');
      }
    }

    debugPrint('🗑️ STEP 2: Deleting all Hive data from disk...');

    // Delete all boxes from disk
    for (final boxName in boxNames) {
      try {
        await Hive.deleteBoxFromDisk(boxName);
        debugPrint('🗑️ Deleted $boxName from disk');
      } catch (e) {
        debugPrint('⚠️ Could not delete $boxName: $e (might not exist)');
      }
    }

    debugPrint('📁 STEP 3: Clearing application documents...');

    try {
      final directory = await getApplicationDocumentsDirectory();
      if (await directory.exists()) {
        final files = directory.listSync();
        for (final file in files) {
          try {
            if (file is File) {
              await file.delete();
              debugPrint('🗑️ Deleted file: ${file.path}');
            } else if (file is Directory) {
              await file.delete(recursive: true);
              debugPrint('🗑️ Deleted directory: ${file.path}');
            }
          } catch (e) {
            debugPrint('⚠️ Could not delete ${file.path}: $e');
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error accessing application documents: $e');
    }

    debugPrint('🧹 STEP 4: Clearing temporary files...');

    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        final files = tempDir.listSync();
        for (final file in files) {
          try {
            if (file.path.contains('qride') || file.path.contains('QRide')) {
              if (file is File) {
                await file.delete();
                debugPrint('🗑️ Deleted temp file: ${file.path}');
              } else if (file is Directory) {
                await file.delete(recursive: true);
                debugPrint('🗑️ Deleted temp directory: ${file.path}');
              }
            }
          } catch (e) {
            debugPrint('⚠️ Could not delete temp ${file.path}: $e');
          }
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error accessing temp directory: $e');
    }

    debugPrint('✅ EMERGENCY RESET COMPLETED SUCCESSFULLY!');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('🎉 All local data has been cleared');
    debugPrint('📱 Please restart the app');
    debugPrint('🔐 You will need to login again');
    debugPrint('👥 You can recreate your profile');
    debugPrint('🔄 Friend connections can be re-established');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  } catch (e) {
    debugPrint('❌ EMERGENCY RESET FAILED: $e');
    debugPrint('Please try manually deleting the app data or reinstalling');
  }
}

/// Quick diagnosis of current storage state
Future<void> diagnosisMode() async {
  debugPrint('🔍 DIAGNOSIS MODE - Checking QRide storage state...');
  debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

  final boxNames = [
    'users',
    'profiles',
    'friend_requests',
    'drivers_admin',
    'messages',
    'emergency_contacts'
  ];

  for (final boxName in boxNames) {
    try {
      if (Hive.isBoxOpen(boxName)) {
        final box = Hive.box(boxName);
        debugPrint('📦 $boxName: OPEN (${box.length} items)');

        if (box.length > 0) {
          debugPrint(
              '   Types: ${box.values.map((e) => e.runtimeType).toSet()}');
        }
      } else {
        debugPrint('📦 $boxName: CLOSED');
      }
    } catch (e) {
      debugPrint('📦 $boxName: ERROR - $e');
    }
  }

  debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
  debugPrint('✅ Diagnosis complete');
}

void main() async {
  // Initialize Hive
  Hive.init('.');

  debugPrint('QRide Emergency Reset Tool');
  debugPrint('Choose an option:');
  debugPrint('1. Run diagnosis');
  debugPrint('2. Emergency reset');

  // For script purposes, run diagnosis by default
  await diagnosisMode();
}