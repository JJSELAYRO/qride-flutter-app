import 'package:flutter/foundation.dart';
import 'dart:async';

/// 🛡️ Comprehensive Error Handler Service
/// Prevents microtask loops and handles Firestore permission errors gracefully
class ErrorHandlerService {
  static final ErrorHandlerService _instance = ErrorHandlerService._internal();

  factory ErrorHandlerService() => _instance;

  ErrorHandlerService._internal();

  static bool _isInitialized = false;
  static final Set<String> _handledErrors = <String>{};
  static Timer? _errorClearTimer;

  /// Initialize the error handler service
  static void initialize() {
    if (_isInitialized) return;

    _setupGlobalErrorHandling();
    _setupPeriodicErrorCleanup();
    _isInitialized = true;

    debugPrint('🛡️ ErrorHandlerService initialized');
  }

  /// Setup global error handling to prevent microtask loops
  static void _setupGlobalErrorHandling() {
    // Handle Flutter framework errors
    FlutterError.onError = (FlutterErrorDetails details) {
      final errorKey = _getErrorKey(details.exception.toString());

      if (_shouldSuppressError(details.exception.toString())) {
        if (!_handledErrors.contains(errorKey)) {
          debugPrint('🟡 Suppressed Error: ${details.exception}');
          _handledErrors.add(errorKey);
        }
        return;
      }

      // Let other errors through but prevent loops
      try {
        FlutterError.presentError(details);
      } catch (e) {
        debugPrint('⚠️ Error presenting error (loop prevented): $e');
      }
    };

    // Handle async errors that might cause microtask loops
    PlatformDispatcher.instance.onError = (error, stack) {
      final errorString = error.toString();
      final errorKey = _getErrorKey(errorString);

      // Always suppress microtask loop errors
      if (_isMicrotaskLoopError(errorString) ||
          _shouldSuppressError(errorString)) {
        if (!_handledErrors.contains(errorKey)) {
          debugPrint(
              '🟡 Microtask Loop Error Suppressed: $error');
          _handledErrors.add(errorKey);
        }
        return true; // Mark as handled
      }

      // Handle network errors gracefully
      if (_isNetworkError(errorString)) {
        if (!_handledErrors.contains(errorKey)) {
          debugPrint('🌐 Network Error Handled: $error');
          _handledErrors.add(errorKey);
        }
        return true;
      }

      // Log other errors normally but prevent loops
      debugPrint('❌ Unhandled async error: $error');
      return true; // Always mark as handled to prevent loops
    };
  }

  /// Check if error should be suppressed to prevent microtask loops
  static bool _shouldSuppressError(String errorString) {
    final suppressPatterns = [
      'PERMISSION_DENIED',
      'cloud_firestore/permission-denied',
      'Missing or insufficient permissions',
      'FirebaseException',
      'PlatformException',
      'throwWithStackTrace',
      'Cannot hit test a render box',
      'Null check operator used on a null value',
      'Bad state: Stream has already been listened to',
      'setState() called after dispose()',
      'Looking up a deactivated widget',
    ];

    return suppressPatterns.any((pattern) => errorString.contains(pattern));
  }

  /// Check if error is related to microtask loops
  static bool _isMicrotaskLoopError(String errorString) {
    final microtaskPatterns = [
      '_microtaskLoop',
      '_startMicrotaskLoop',
      '_rootHandleError',
      'Error._throw',
      'Error.throwWithStackTrace',
      'schedule_microtask.dart',
      'errors_patch.dart',
      'zone.dart',
      'Microtask',
      'microtask',
    ];

    return microtaskPatterns.any((pattern) => errorString.contains(pattern));
  }

  /// Check if error is network-related
  static bool _isNetworkError(String errorString) {
    final networkPatterns = [
      'SocketException',
      'HttpException',
      'TimeoutException',
      'Connection refused',
      'Network is unreachable',
      'No address associated with hostname',
      'Connection timed out',
      'Connection reset by peer',
    ];

    return networkPatterns.any((pattern) => errorString.contains(pattern));
  }

  /// Generate a unique key for error deduplication
  static String _getErrorKey(String errorString) {
    // Use first 100 characters and remove dynamic parts like timestamps
    final cleanError = errorString
        .replaceAll(RegExp(r'\d{4}-\d{2}-\d{2}'), 'DATE')
        .replaceAll(RegExp(r'\d{2}:\d{2}:\d{2}'), 'TIME')
        .replaceAll(RegExp(r'#\d+'), '#ID')
        .replaceAll(RegExp(r'0x[a-fA-F0-9]+'), '0xADDRESS');

    return cleanError.length > 100 ? cleanError.substring(0, 100) : cleanError;
  }

  /// Setup periodic cleanup of handled errors to prevent memory leaks
  static void _setupPeriodicErrorCleanup() {
    _errorClearTimer = Timer.periodic(Duration(minutes: 5), (timer) {
      final count = _handledErrors.length;
      _handledErrors.clear();
      if (count > 0) {
        debugPrint('🧹 Cleared $count handled error entries');
      }
    });
  }

  /// Safely execute a function with error handling
  static Future<T?> safeExecute<T>(Future<T> Function() operation, {
    String? operationName,
    T? fallbackValue,
  }) async {
    try {
      return await operation();
    } catch (error, stackTrace) {
      final errorString = error.toString();
      final errorKey = _getErrorKey(errorString);

      if (_shouldSuppressError(errorString)) {
        if (!_handledErrors.contains(errorKey)) {
          debugPrint('🟡 Safe Execute: Suppressed error in ${operationName ??
              'operation'}: $error');
          _handledErrors.add(errorKey);
        }
        return fallbackValue;
      }

      if (_isNetworkError(errorString)) {
        if (!_handledErrors.contains(errorKey)) {
          debugPrint('🌐 Safe Execute: Network error in ${operationName ??
              'operation'}: $error');
          _handledErrors.add(errorKey);
        }
        return fallbackValue;
      }

      // For other errors, log and rethrow
      debugPrint(
          '❌ Safe Execute: Error in ${operationName ?? 'operation'}: $error');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Safely execute a synchronous function with error handling
  static T? safeExecuteSync<T>(T Function() operation, {
    String? operationName,
    T? fallbackValue,
  }) {
    try {
      return operation();
    } catch (error, stackTrace) {
      final errorString = error.toString();
      final errorKey = _getErrorKey(errorString);

      if (_shouldSuppressError(errorString)) {
        if (!_handledErrors.contains(errorKey)) {
          debugPrint(
              '🟡 Safe Execute Sync: Suppressed error in ${operationName ??
                  'operation'}: $error');
          _handledErrors.add(errorKey);
        }
        return fallbackValue;
      }

      // For other errors, log and rethrow
      debugPrint('❌ Safe Execute Sync: Error in ${operationName ??
          'operation'}: $error');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get error handler statistics
  static Map<String, dynamic> getStatistics() {
    return {
      'isInitialized': _isInitialized,
      'handledErrorsCount': _handledErrors.length,
      'handledErrors': _handledErrors.toList(),
    };
  }

  /// Dispose the error handler service
  static void dispose() {
    _errorClearTimer?.cancel();
    _errorClearTimer = null;
    _handledErrors.clear();
    _isInitialized = false;
    debugPrint('🛡️ ErrorHandlerService disposed');
  }

  /// Handle widget-specific errors (like BuildContext across async gaps)
  static void handleWidgetError(Object error, StackTrace stackTrace,
      String widgetName) {
    final errorString = error.toString();
    final errorKey = _getErrorKey('$widgetName: $errorString');

    if (_shouldSuppressError(errorString) ||
        errorString.contains('BuildContext') ||
        errorString.contains('mounted')) {
      if (!_handledErrors.contains(errorKey)) {
        debugPrint('🟡 Widget Error Handled ($widgetName): $error');
        _handledErrors.add(errorKey);
      }
      return;
    }

    debugPrint('❌ Widget Error ($widgetName): $error');
    debugPrint('Stack trace: $stackTrace');
  }

  /// Create a safe zone for running code that might cause microtask loops
  static T runInSafeZone<T>(T Function() operation, {
    String? zoneName,
    T? fallbackValue,
  }) {
    return runZoned(
          () {
        try {
          return operation();
        } catch (error, stackTrace) {
          handleWidgetError(error, stackTrace, zoneName ?? 'SafeZone');
          return fallbackValue ?? (null as T);
        }
      },
      onError: (error, stackTrace) {
        handleWidgetError(error, stackTrace, zoneName ?? 'SafeZone');
      },
    ) ?? fallbackValue ?? (null as T);
  }
}