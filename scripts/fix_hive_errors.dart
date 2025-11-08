#!/usr/bin/env dart

import 'dart:io';
import 'package:hive/hive.dart';
import 'package:flutter/foundation.dart';

void main() async {
  /// QRide Hive Error Fixer
  /// This script helps diagnose and fix Hive typeId errors
  /// Run with: dart run scripts/fix_hive_errors.dart
  debugPrint('🔧 QRide Hive Error Diagnosis and Fix Tool');
  debugPrint('=============================================');

  try {
    // Initialize Hive without Flutter
    Hive.init('./hive_boxes');
    debugPrint('✅ Hive initialized successfully');

    // List all existing boxes
    debugPrint('\n📦 Existing Hive Boxes:');
    await _listExistingBoxes();

    // Check for corrupted boxes
    debugPrint('\n🔍 Checking for corrupted boxes...');
    await _checkForCorruptedBoxes();

    // Option to clear all boxes
    debugPrint('\n🗑️ Clear All Hive Data? (y/N)');
    final input = stdin.readLineSync();
    if (input?.toLowerCase() == 'y') {
      await _clearAllHiveData();
    }

    debugPrint('\n✅ Hive diagnosis complete!');
  } catch (e) {
    debugPrint('❌ Error during Hive diagnosis: $e');
  }
}

/// List all existing Hive boxes
Future<void> _listExistingBoxes() async {
  try {
    final boxNames = [
      'users',
      'drivers_admin',
      'messages',
      'profiles',
      'friend_requests',
      'ride_logs',
      'activities',
      'emergency_contacts',
      'settings',
      'chat_messages',
      'pending_sms',
      'pending_app_messages'
    ];

    for (final boxName in boxNames) {
      try {
        if (await _boxExists(boxName)) {
          debugPrint('  ✅ $boxName - exists');

          // Try to open and check contents
          final box = await Hive.openBox(boxName);
          debugPrint('    📊 Items: ${box.length}');
          await box.close();
        } else {
          debugPrint('  ❌ $boxName - does not exist');
        }
      } catch (e) {
        debugPrint('  🔥 $boxName - CORRUPTED: $e');
      }
    }
  } catch (e) {
    debugPrint('❌ Error listing boxes: $e');
  }
}

/// Check for corrupted boxes that might have unknown typeIds
Future<void> _checkForCorruptedBoxes() async {
  final problematicBoxes = <String>[];

  final boxNames = [
    'users',
    'drivers_admin',
    'messages',
    'profiles',
    'friend_requests',
    'ride_logs',
    'activities',
    'emergency_contacts',
    'settings',
    'chat_messages',
    'pending_sms',
    'pending_app_messages'
  ];

  for (final boxName in boxNames) {
    try {
      if (await _boxExists(boxName)) {
        final box = await Hive.openBox(boxName);

        // Try to read all values to check for typeId errors
        for (final key in box.keys) {
          try {
            final value = box.get(key);
            // If we can read it, it's probably OK
            if (value != null) {
              // Success - box is readable
            }
          } catch (e) {
            if (e.toString().contains('unknown typeId') ||
                e.toString().contains('typeId: 43')) {
              debugPrint('  🔥 Found unknown typeId error in $boxName: $e');
              problematicBoxes.add(boxName);
              break;
            }
          }
        }

        await box.close();
      }
    } catch (e) {
      if (e.toString().contains('unknown typeId') ||
          e.toString().contains('typeId: 43')) {
        debugPrint('  🔥 Box $boxName has unknown typeId: $e');
        problematicBoxes.add(boxName);
      }
    }
  }

  if (problematicBoxes.isNotEmpty) {
    debugPrint('\n🚨 Found ${problematicBoxes.length} corrupted boxes:');
    for (final boxName in problematicBoxes) {
      debugPrint('  - $boxName');
    }

    debugPrint('\n🔧 Fix corrupted boxes? (y/N)');
    final input = stdin.readLineSync();
    if (input?.toLowerCase() == 'y') {
      await _fixCorruptedBoxes(problematicBoxes);
    }
  } else {
    debugPrint('✅ No corrupted boxes found');
  }
}

/// Fix corrupted boxes by deleting and recreating them
Future<void> _fixCorruptedBoxes(List<String> boxNames) async {
  for (final boxName in boxNames) {
    try {
      debugPrint('🔧 Fixing corrupted box: $boxName');

      // Delete the corrupted box
      await Hive.deleteBoxFromDisk(boxName);
      debugPrint('  🗑️ Deleted corrupted box: $boxName');

      // Try to recreate it
      final newBox = await Hive.openBox(boxName);
      await newBox.close();
      debugPrint('  ✅ Recreated box: $boxName');
    } catch (e) {
      debugPrint('  ❌ Failed to fix box $boxName: $e');
    }
  }
}

/// Clear all Hive data
Future<void> _clearAllHiveData() async {
  try {
    debugPrint('🗑️ Clearing all Hive data...');
    await Hive.deleteFromDisk();
    debugPrint('✅ All Hive data cleared successfully');
    debugPrint('📱 App will recreate all boxes on next startup');
  } catch (e) {
    debugPrint('❌ Error clearing Hive data: $e');
  }
}

/// Check if a box exists
Future<bool> _boxExists(String boxName) async {
  try {
    // Try to open the box - if it fails, it doesn't exist or is corrupted
    final box = await Hive.openBox(boxName);
    await box.close();
    return true;
  } catch (e) {
    return false;
  }
}