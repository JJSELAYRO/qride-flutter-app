import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// 🔥 Firebase Timeout Configuration
/// Manages Firebase timeouts to prevent 10-second hangs and improve app responsiveness
class FirebaseTimeoutConfig {
  static const Duration _defaultTimeout = Duration(seconds: 5);
  static const Duration _quickTimeout = Duration(seconds: 2);

  /// Configure Firestore settings to prevent timeouts
  static void configureFirestore() {
    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );

      debugPrint('✅ Firebase Firestore configured with optimized settings');
    } catch (e) {
      debugPrint('❌ Error configuring Firestore: $e');
    }
  }

  /// Get timeout duration based on operation type
  static Duration getTimeout(FirebaseOperationType type) {
    switch (type) {
      case FirebaseOperationType.critical:
        return _quickTimeout;
      case FirebaseOperationType.standard:
        return _defaultTimeout;
      case FirebaseOperationType.background:
        return const Duration(seconds: 8);
    }
  }

  /// Execute Firestore operation with appropriate timeout
  static Future<T> executeWithTimeout<T>(Future<T> operation,
      FirebaseOperationType type, {
        String? operationName,
      }) async {
    final timeout = getTimeout(type);
    final name = operationName ?? 'Firebase operation';

    try {
      debugPrint('🔧 Executing $name with ${timeout.inSeconds}s timeout');
      final result = await operation.timeout(timeout);
      debugPrint('✅ $name completed successfully');
      return result;
    } catch (e) {
      debugPrint('❌ $name failed: $e');
      rethrow;
    }
  }
}

/// Types of Firebase operations with different timeout requirements
enum FirebaseOperationType {
  /// Critical operations that should complete quickly (2s timeout)
  critical,

  /// Standard operations (5s timeout)
  standard,

  /// Background operations that can take longer (8s timeout)
  background,
}