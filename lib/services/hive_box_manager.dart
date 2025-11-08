import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

/// 🔥 COMPLETELY REWRITTEN: Centralized Hive Box Manager
/// Prevents "Box has already been closed" and "Box is already open" errors
/// Handles box lifecycle management safely with proper type handling
class HiveBoxManager {
  static final HiveBoxManager _instance = HiveBoxManager._internal();

  factory HiveBoxManager() => _instance;

  HiveBoxManager._internal();

  // Track box states - simplified approach
  final Map<String, bool> _boxStates = {};
  final Map<String, DateTime> _lastAccess = {};
  final Map<String, String> _boxTypes = {}; // Track expected box types

  // Box operation timeouts
  static const Duration _boxTimeout = Duration(seconds: 10);

  /// 🔥 CRITICAL FIX: Always use untyped box access to prevent type conflicts
  bool isBoxSafe(String boxName) {
    final now = DateTime.now();
    _lastAccess[boxName] = now;

    try {
      if (!Hive.isBoxOpen(boxName)) {
        debugPrint('⚠️ Box $boxName is not open');
        _boxStates[boxName] = false;
        return false;
      }

      // Always try untyped access first to avoid type conflicts
      final box = Hive.box(boxName);
      final isSafe = box.isOpen;
      _boxStates[boxName] = isSafe;

      if (isSafe) {
        debugPrint('✅ Box $boxName is safe and accessible');
      } else {
        debugPrint('❌ Box $boxName is not safe');
      }

      return isSafe;
    } catch (e) {
      debugPrint('❌ Box safety check failed for $boxName: $e');
      _boxStates[boxName] = false;
      return false;
    }
  }

  /// 🔥 CRITICAL FIX: Mark a box as open and safe
  void markBoxOpen(String boxName, {String? type}) {
    _boxStates[boxName] = true;
    _lastAccess[boxName] = DateTime.now();
    if (type != null) {
      _boxTypes[boxName] = type;
    }
    debugPrint('✅ Box marked as open: $boxName${type != null
        ? ' (type: $type)'
        : ''}');
  }

  /// 🔥 CRITICAL FIX: Mark a box as closed
  void markBoxClosed(String boxName) {
    _boxStates[boxName] = false;
    _boxTypes.remove(boxName);
    debugPrint('⚠️ Box marked as closed: $boxName');
  }

  /// 🔥 COMPLETELY REWRITTEN: Safely open a typed box with fallback to untyped
  Future<Box<T>?> openTypedBox<T>(String boxName) async {
    try {
      // First check if box is already open
      if (Hive.isBoxOpen(boxName)) {
        debugPrint('📦 Box $boxName is already open, attempting access...');

        // Try untyped access first (more flexible)
        try {
          final untypedBox = Hive.box(boxName);
          if (untypedBox.isOpen) {
            markBoxOpen(boxName, type: T.toString());
            debugPrint('✅ Using existing box as untyped: $boxName');
            return untypedBox as Box<T>;
          }
        } catch (untypedError) {
          debugPrint('⚠️ Untyped access failed for $boxName: $untypedError');
        }

        // If untyped failed, try typed access
        try {
          final typedBox = Hive.box<T>(boxName);
          if (typedBox.isOpen) {
            markBoxOpen(boxName, type: T.toString());
            debugPrint('✅ Using existing typed box: $boxName');
            return typedBox;
          }
        } catch (typedError) {
          debugPrint('⚠️ Typed access failed for $boxName: $typedError');
        }

        // If both failed, the box might be corrupted
        debugPrint(
            '❌ Box $boxName exists but is not accessible, will not attempt to close/reopen');
        return null;
      }

      // Box is not open, try to open it as untyped (safer)
      debugPrint('🔧 Opening box as untyped: $boxName');
      final box = await Hive.openBox(boxName).timeout(_boxTimeout);
      markBoxOpen(boxName, type: T.toString());
      debugPrint('✅ Opened untyped box successfully: $boxName');
      return box as Box<T>;
    } catch (e) {
      debugPrint('❌ Failed to open typed box $boxName: $e');
      markBoxClosed(boxName);
      return null;
    }
  }

  /// 🔥 COMPLETELY REWRITTEN: Safely open an untyped box
  Future<Box?> openBox(String boxName) async {
    try {
      // Check if box is already open
      if (Hive.isBoxOpen(boxName)) {
        try {
          final existingBox = Hive.box(boxName);
          if (existingBox.isOpen) {
            markBoxOpen(boxName);
            debugPrint('✅ Using existing untyped box: $boxName');
            return existingBox;
          }
        } catch (accessError) {
          debugPrint('⚠️ Box $boxName exists but cannot access: $accessError');
          // Don't try to close/recreate, just return null
          return null;
        }
      }

      debugPrint('🔧 Opening untyped box: $boxName');
      final box = await Hive.openBox(boxName).timeout(_boxTimeout);
      markBoxOpen(boxName);
      debugPrint('✅ Opened untyped box successfully: $boxName');
      return box;
    } catch (e) {
      debugPrint('❌ Failed to open untyped box $boxName: $e');
      markBoxClosed(boxName);
      return null;
    }
  }

  /// 🔥 NEW: Safely get an existing box without trying to open it
  Box? getExistingBox(String boxName, {bool allowUntypedFallback = true}) {
    try {
      if (!Hive.isBoxOpen(boxName)) {
        debugPrint('⚠️ Box $boxName is not open');
        return null;
      }

      // Always try untyped access first (more flexible)
      try {
        final untypedBox = Hive.box(boxName);
        if (untypedBox.isOpen) {
          debugPrint('✅ Retrieved untyped box: $boxName');
          return untypedBox;
        }
      } catch (e) {
        debugPrint('⚠️ Could not access $boxName as untyped: $e');
      }

      debugPrint('❌ Box $boxName not accessible');
      return null;
    } catch (e) {
      debugPrint('❌ Error getting existing box $boxName: $e');
      return null;
    }
  }

  /// 🔥 NEW: Safely get a typed box with fallback to untyped
  Box<T>? getExistingTypedBox<T>(String boxName) {
    try {
      if (!Hive.isBoxOpen(boxName)) {
        debugPrint('⚠️ Typed box $boxName is not open');
        return null;
      }

      // Try untyped access first (avoids type conflicts)
      try {
        final untypedBox = Hive.box(boxName);
        if (untypedBox.isOpen) {
          debugPrint('✅ Retrieved box as untyped for $boxName');
          return untypedBox as Box<T>;
        }
      } catch (untypedError) {
        debugPrint('⚠️ Untyped access failed for $boxName: $untypedError');
      }

      // Try typed access as fallback
      try {
        final typedBox = Hive.box<T>(boxName);
        if (typedBox.isOpen) {
          debugPrint('✅ Retrieved typed box: $boxName');
          return typedBox;
        }
      } catch (typedError) {
        debugPrint('⚠️ Typed access failed for $boxName: $typedError');
      }

      debugPrint('❌ Box $boxName not accessible with either method');
      return null;
    } catch (e) {
      debugPrint('❌ Error getting typed box $boxName: $e');
      return null;
    }
  }

  /// 🔥 COMPLETELY REWRITTEN: Perform a safe operation on a box
  Future<T?> safeBoxOperation<T>(String boxName, T Function(Box box) operation,
      {bool isTyped = false}) async {
    try {
      // Check if box is open before attempting operation
      if (!Hive.isBoxOpen(boxName)) {
        debugPrint('⚠️ Box $boxName is not open for operation');
        return null;
      }

      // Get the box using untyped access (safer)
      Box? box;
      try {
        box = Hive.box(boxName);
      } catch (e) {
        debugPrint('❌ Could not access box $boxName: $e');
        return null;
      }

      if (!box.isOpen) {
        debugPrint('❌ Box $boxName is closed');
        return null;
      }

      // Test box accessibility before operation
      try {
        box.length; // This will throw if box is corrupted or closed
      } catch (accessError) {
        debugPrint('❌ Box $boxName is not accessible: $accessError');
        if (accessError.toString().contains('closed')) {
          _boxStates[boxName] = false;
        }
        return null;
      }

      // Perform the operation
      final result = operation(box);

      // Update last access time
      _lastAccess[boxName] = DateTime.now();

      return result;
    } catch (e) {
      debugPrint('❌ Box operation failed for $boxName: $e');

      // Handle specific "Box has already been closed" error
      if (e.toString().contains('Box has already been closed') ||
          e.toString().contains('closed')) {
        debugPrint(
            '🔧 Box $boxName was closed during operation, marking as closed');
        _boxStates[boxName] = false;
      }

      return null;
    }
  }

  /// Get box health status for debugging
  Map<String, dynamic> getBoxHealthStatus() {
    final status = <String, dynamic>{};

    for (final boxName in _boxStates.keys) {
      try {
        final isHiveOpen = Hive.isBoxOpen(boxName);
        Box? actualBox;
        bool canAccess = false;

        if (isHiveOpen) {
          try {
            actualBox = Hive.box(boxName);
            canAccess = actualBox.isOpen;
          } catch (e) {
            canAccess = false;
          }
        }

        status[boxName] = {
          'isTracked': _boxStates[boxName] ?? false,
          'isHiveOpen': isHiveOpen,
          'canAccess': canAccess,
          'lastAccess': _lastAccess[boxName]?.toIso8601String(),
          'expectedType': _boxTypes[boxName],
        };
      } catch (e) {
        status[boxName] = {
          'error': e.toString(),
        };
      }
    }

    return {
      'timestamp': DateTime.now().toIso8601String(),
      'boxes': status,
      'totalBoxes': _boxStates.length,
    };
  }

  /// 🔥 IMPROVED: Close all boxes safely during app shutdown
  Future<void> closeAllBoxes() async {
    debugPrint('🧹 Closing all boxes safely during shutdown...');

    final boxesToClose = List<String>.from(_boxStates.keys);

    for (final boxName in boxesToClose) {
      try {
        if (Hive.isBoxOpen(boxName)) {
          try {
            final box = Hive.box(boxName);
            if (box.isOpen) {
              await box.close();
              debugPrint('✅ Box $boxName closed during shutdown');
            }
          } catch (e) {
            debugPrint('⚠️ Error closing box $boxName during shutdown: $e');
            // Continue with other boxes
          }
        }
        markBoxClosed(boxName);
      } catch (e) {
        debugPrint('⚠️ Error processing box $boxName during shutdown: $e');
      }
    }

    debugPrint('✅ All tracked boxes processed for shutdown');
  }

  /// Reset all tracking data
  void reset() {
    _boxStates.clear();
    _lastAccess.clear();
    _boxTypes.clear();
    debugPrint('🔄 HiveBoxManager reset');
  }

  /// 🔥 NEW: Get all tracked box names
  List<String> getTrackedBoxNames() {
    return List<String>.from(_boxStates.keys);
  }

  /// 🔥 NEW: Check if a specific box is being tracked
  bool isBoxTracked(String boxName) {
    return _boxStates.containsKey(boxName);
  }

  /// 🔥 NEW: Force refresh box state
  void refreshBoxState(String boxName) {
    try {
      if (Hive.isBoxOpen(boxName)) {
        final box = Hive.box(boxName);
        _boxStates[boxName] = box.isOpen;
        _lastAccess[boxName] = DateTime.now();
        debugPrint('🔄 Refreshed state for box: $boxName (open: ${box.isOpen})');
      } else {
        _boxStates[boxName] = false;
        debugPrint('🔄 Refreshed state for box: $boxName (closed)');
      }
    } catch (e) {
      debugPrint('❌ Error refreshing state for box $boxName: $e');
      _boxStates[boxName] = false;
    }
  }
}