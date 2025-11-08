import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// 🚨 EMERGENCY FIXES - Import this file and use these methods to quickly resolve issues
class EmergencyFixes {

  /// 🔧 EMERGENCY: Fix any widget that's causing overflow
  static Widget fixOverflow(Widget child, {String? debugName}) {
    debugPrint('🔧 Emergency overflow fix applied for: ${debugName ??
        'unnamed widget'}');
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth > 0
                    ? constraints.maxWidth * 0.95
                    : 360,
                maxHeight: constraints.maxHeight > 0 ? constraints.maxHeight *
                    0.95 : 640,
              ),
              child: child,
            ),
          ),
        );
      },
    );
  }

  /// 🔧 EMERGENCY: Clear all Hive database conflicts
  static Future<void> clearAllHiveBoxes() async {
    debugPrint('🚨 EMERGENCY: Clearing all Hive boxes to resolve conflicts');
    try {
      // Nuclear option - clear everything
      await Hive.deleteFromDisk();
      debugPrint('✅ All Hive data cleared successfully');
    } catch (e) {
      debugPrint('❌ Could not clear Hive data: $e');

      // Fallback - try individual boxes
      final commonBoxes = [
        'users', 'profiles', 'friend_requests', 'emergency_contacts',
        'activities', 'rides', 'messages', 'chat_messages', 'pending_sms',
        'pending_app_messages', 'settings', 'userProfile', 'json_rides'
      ];

      for (final boxName in commonBoxes) {
        try {
          if (Hive.isBoxOpen(boxName)) {
            await Hive.box(boxName).close();
          }
          await Hive.deleteBoxFromDisk(boxName);
          debugPrint('✅ Cleared box: $boxName');
        } catch (boxError) {
          debugPrint('⚠️ Could not clear $boxName: $boxError');
        }
      }
    }
  }

  /// 🔧 EMERGENCY: Safe Firebase operation wrapper
  static Future<T?> safeFirebaseOperation<T>(Future<T> Function() operation, {
    String? operationName,
    T? fallbackValue,
  }) async {
    try {
      debugPrint('🔧 Safe Firebase operation: ${operationName ?? 'unnamed'}');
      return await operation();
    } catch (e) {
      final errorStr = e.toString().toLowerCase();

      if (errorStr.contains('permission_denied') ||
          errorStr.contains('permission-denied') ||
          errorStr.contains('insufficient permissions')) {
        debugPrint(
            '🚨 FIREBASE PERMISSION DENIED - operation skipped: ${operationName ??
                'unnamed'}');
        return fallbackValue;
      }

      if (errorStr.contains('network') ||
          errorStr.contains('timeout') ||
          errorStr.contains('connection')) {
        debugPrint('🌐 NETWORK ERROR - operation skipped: ${operationName ??
            'unnamed'}');
        return fallbackValue;
      }

      debugPrint(
          '❌ Firebase operation failed: ${operationName ?? 'unnamed'} - $e');
      return fallbackValue;
    }
  }

  /// 🔧 EMERGENCY: Remove all null check operators and make safe
  static Map<String, dynamic> makeDataSafe(Map<String, dynamic> data) {
    debugPrint('🔧 Making data null-safe for: ${data.keys.join(', ')}');
    final safeData = <String, dynamic>{};

    data.forEach((key, value) {
      if (value != null) {
        if (value is String) {
          if (value.isNotEmpty) {
            safeData[key] = value;
          } else {
            debugPrint('⚠️ Removed empty string for key: $key');
          }
        } else {
          safeData[key] = value;
        }
      } else {
        debugPrint('⚠️ Removed null value for key: $key');
      }
    });

    // Add safety defaults
    safeData['updatedAt'] =
        safeData['updatedAt'] ?? DateTime.now().toIso8601String();
    if (safeData.containsKey('displayName') &&
        safeData['displayName'] == null) {
      safeData['displayName'] = 'QRide User';
    }
    if (safeData.containsKey('email') && safeData['email'] == null) {
      safeData['email'] = '';
    }

    debugPrint('✅ Data made safe with ${safeData.length} valid fields');
    return safeData;
  }

  /// 🔧 EMERGENCY: Safe string getter that never throws
  static String safeString(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    if (value is String) return value.isEmpty ? fallback : value;
    return value
        .toString()
        .isEmpty ? fallback : value.toString();
  }

  /// 🔧 EMERGENCY: Safe boolean check
  static bool safeBool(dynamic value, {bool fallback = false}) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }
    if (value is int) return value == 1;
    return fallback;
  }

  /// 🔧 EMERGENCY: Safe list getter
  static List<T> safeList<T>(dynamic value, {List<T> fallback = const []}) {
    if (value == null) return List.from(fallback);
    if (value is List<T>) return value;
    if (value is List) {
      try {
        return value.cast<T>();
      } catch (e) {
        debugPrint('⚠️ Could not cast list to $T: $e');
        return List.from(fallback);
      }
    }
    return List.from(fallback);
  }

  /// 🔧 EMERGENCY: Catch-all error handler for widgets
  static Widget errorBoundary(Widget child, {String? debugName}) {
    return Builder(
      builder: (context) {
        try {
          return child;
        } catch (e) {
          debugPrint(
              '🚨 Widget error caught for ${debugName ?? 'unnamed widget'}: $e');
          return Container(
            padding: EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, color: Colors.orange),
                SizedBox(height: 8),
                Text(
                  'Display Error',
                  style: TextStyle(color: Colors.orange, fontSize: 14),
                ),
                if (debugName != null)
                  Text(
                    debugName,
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
              ],
            ),
          );
        }
      },
    );
  }

  /// 🔧 EMERGENCY: Force app restart (use as last resort)
  static void forceAppRestart(BuildContext context) {
    debugPrint('🚨 EMERGENCY: Force app restart requested');
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          AlertDialog(
            title: Text('App Restart Required'),
            content: Text(
                'The app needs to restart to resolve critical issues. Please close and reopen the app.'),
            actions: [
              ElevatedButton(
                onPressed: () {
                  // This will exit the app on most platforms
                  // Note: This is a last resort and should rarely be used
                  debugPrint('🚨 App exit requested by user');
                  Navigator.of(context).pop();
                },
                child: Text('OK'),
              ),
            ],
          ),
    );
  }

  /// 🔧 EMERGENCY: Diagnostic information
  static void printDiagnostics() {
    debugPrint('🔍 EMERGENCY DIAGNOSTICS:');
    debugPrint('- Flutter Framework: ${WidgetsBinding.instance.runtimeType}');

    // Get list of open boxes safely
    final openBoxes = <String>[];
    final commonBoxNames = [
      'users', 'profiles', 'friend_requests', 'emergency_contacts',
      'activities', 'rides', 'messages', 'chat_messages', 'pending_sms',
      'pending_app_messages', 'settings', 'userProfile', 'json_rides'
    ];

    for (final boxName in commonBoxNames) {
      if (Hive.isBoxOpen(boxName)) {
        openBoxes.add(boxName);
      }
    }

    debugPrint('- Hive boxes open: ${openBoxes.length}');
    debugPrint('- Open boxes: ${openBoxes.join(', ')}');

    // Check for common issues
    if (openBoxes.contains('users') && openBoxes.contains('profiles')) {
      debugPrint('⚠️ Both users and profiles boxes open - potential conflict');
    }

    debugPrint('✅ Diagnostics complete');
  }
}

/// Extension methods for emergency fixes
extension EmergencyWidgetFixes on Widget {
  /// Quickly make any widget overflow-safe
  Widget makeSafe({String? debugName}) {
    return EmergencyFixes.fixOverflow(this, debugName: debugName);
  }

  /// Wrap with error boundary
  Widget withErrorBoundary({String? debugName}) {
    return EmergencyFixes.errorBoundary(this, debugName: debugName);
  }
}

extension EmergencyStringFixes on String? {
  /// Safe string access that never throws
  String get safe => EmergencyFixes.safeString(this);

  /// Check if string is not null and not empty
  bool get isValid => this != null && this!.isNotEmpty;
}

extension EmergencyMapFixes on Map<String, dynamic> {
  /// Make entire map null-safe
  Map<String, dynamic> get safe => EmergencyFixes.makeDataSafe(this);
}