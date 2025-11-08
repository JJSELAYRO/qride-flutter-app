import 'package:flutter/foundation.dart';
import 'dart:async';

/// 🔥 NEW: Timeout Prevention Service
/// Prevents "MASTER TIMEOUT: Initialization took too long" errors
/// Manages service initialization with proper timeout handling
class TimeoutPreventionService {
  static final TimeoutPreventionService _instance = TimeoutPreventionService
      ._internal();

  factory TimeoutPreventionService() => _instance;

  TimeoutPreventionService._internal();

  // Timeout configurations
  static const Duration _masterTimeout = Duration(seconds: 45);
  static const Duration _serviceTimeout = Duration(seconds: 15);
  static const Duration _networkTimeout = Duration(seconds: 10);
  static const Duration _databaseTimeout = Duration(seconds: 20);

  // Operation tracking
  final Map<String, DateTime> _operationStartTimes = {};
  final Map<String, bool> _operationCompleted = {};
  final Map<String, String> _operationStatus = {};

  /// Execute operation with timeout protection
  Future<T?> withTimeout<T>(String operationName,
      Future<T> Function() operation, {
        Duration? customTimeout,
        T? fallbackValue,
      }) async {
    final timeout = customTimeout ?? _serviceTimeout;
    final startTime = DateTime.now();

    _operationStartTimes[operationName] = startTime;
    _operationCompleted[operationName] = false;
    _operationStatus[operationName] = 'RUNNING';

    try {
      debugPrint('⏱️ Starting operation: $operationName (timeout: ${timeout
          .inSeconds}s)');

      final result = await operation().timeout(
        timeout,
        onTimeout: () {
          debugPrint(
              '⏰ TIMEOUT: $operationName exceeded ${timeout.inSeconds}s');
          _operationStatus[operationName] = 'TIMEOUT';
          _operationCompleted[operationName] = true;

          if (fallbackValue != null) {
            debugPrint('🔄 Using fallback value for $operationName');
            // Cast fallbackValue to T to ensure correct type
            return fallbackValue as T;
          }

          throw TimeoutException('Operation $operationName timed out', timeout);
        },
      );

      final duration = DateTime.now().difference(startTime);
      _operationStatus[operationName] = 'COMPLETED';
      _operationCompleted[operationName] = true;

      debugPrint('✅ Operation completed: $operationName (${duration
          .inMilliseconds}ms)');
      return result;
    } catch (e) {
      final duration = DateTime.now().difference(startTime);
      _operationStatus[operationName] = 'FAILED';
      _operationCompleted[operationName] = true;

      debugPrint('❌ Operation failed: $operationName after ${duration
          .inMilliseconds}ms - $e');

      if (fallbackValue != null) {
        debugPrint(
            '🔄 Using fallback value for failed operation: $operationName');
        return fallbackValue;
      }

      return null;
    }
  }

  /// Execute multiple operations with master timeout
  Future<Map<String, dynamic>> executeWithMasterTimeout(
      String masterOperationName,
      Map<String, Future<dynamic> Function()> operations, {
        Duration? masterTimeout,
        bool failOnFirstError = false,
      }) async {
    final timeout = masterTimeout ?? _masterTimeout;
    final startTime = DateTime.now();
    final results = <String, dynamic>{};

    debugPrint('🚀 Starting master operation: $masterOperationName');
    debugPrint('   - ${operations.length} sub-operations');
    debugPrint('   - Master timeout: ${timeout.inSeconds}s');
    debugPrint('   - Fail on first error: $failOnFirstError');

    try {
      // Execute operations with individual timeouts
      final futures = operations.map((name, operation) {
        return MapEntry(
          name,
          withTimeout(name, operation, fallbackValue: null),
        );
      });

      // Wait for all operations with master timeout
      final completedResults = await Future.wait(
        futures.values,
        eagerError: failOnFirstError,
      ).timeout(
        timeout,
        onTimeout: () {
          debugPrint('⏰ MASTER TIMEOUT: $masterOperationName exceeded ${timeout
              .inSeconds}s');
          _handleMasterTimeout(masterOperationName, operations.keys.toList());
          return futures.values.map((f) => null).toList();
        },
      );

      // Map results back to operation names
      int index = 0;
      for (final operationName in operations.keys) {
        results[operationName] = completedResults[index];
        index++;
      }

      final duration = DateTime.now().difference(startTime);
      final successCount = results.values
          .where((v) => v != null)
          .length;

      debugPrint('🏁 Master operation completed: $masterOperationName');
      debugPrint('   - Duration: ${duration.inMilliseconds}ms');
      debugPrint('   - Success rate: $successCount/${operations.length}');

      return {
        'masterOperation': masterOperationName,
        'duration': duration.inMilliseconds,
        'successCount': successCount,
        'totalOperations': operations.length,
        'results': results,
        'status': successCount > 0 ? 'PARTIAL_SUCCESS' : 'FAILED',
      };
    } catch (e) {
      final duration = DateTime.now().difference(startTime);

      debugPrint(
          '❌ Master operation failed: $masterOperationName after ${duration
              .inMilliseconds}ms');
      debugPrint('   Error: $e');

      return {
        'masterOperation': masterOperationName,
        'duration': duration.inMilliseconds,
        'successCount': 0,
        'totalOperations': operations.length,
        'error': e.toString(),
        'results': results,
        'status': 'FAILED',
      };
    }
  }

  /// Handle master timeout by cancelling pending operations
  void _handleMasterTimeout(String masterOperation,
      List<String> operationNames) {
    debugPrint('🛑 Handling master timeout for: $masterOperation');

    for (final operationName in operationNames) {
      if (!(_operationCompleted[operationName] ?? false)) {
        _operationStatus[operationName] = 'CANCELLED_BY_MASTER_TIMEOUT';
        _operationCompleted[operationName] = true;
        debugPrint('⏹️ Cancelled operation: $operationName');
      }
    }
  }

  /// Execute database operations with database-specific timeout
  Future<T?> withDatabaseTimeout<T>(String operationName,
      Future<T> Function() operation, {
        T? fallbackValue,
      }) async {
    return withTimeout(
      'db_$operationName',
      operation,
      customTimeout: _databaseTimeout,
      fallbackValue: fallbackValue,
    );
  }

  /// Execute network operations with network-specific timeout
  Future<T?> withNetworkTimeout<T>(String operationName,
      Future<T> Function() operation, {
        T? fallbackValue,
      }) async {
    return withTimeout(
      'net_$operationName',
      operation,
      customTimeout: _networkTimeout,
      fallbackValue: fallbackValue,
    );
  }

  /// Get operation status for debugging
  Map<String, dynamic> getOperationStatus() {
    final now = DateTime.now();
    final operations = <String, dynamic>{};

    for (final operationName in _operationStartTimes.keys) {
      final startTime = _operationStartTimes[operationName];
      final completed = _operationCompleted[operationName] ?? false;
      final status = _operationStatus[operationName] ?? 'UNKNOWN';

      operations[operationName] = {
        'status': status,
        'completed': completed,
        'startTime': startTime?.toIso8601String(),
        'duration': startTime != null
            ? now
            .difference(startTime)
            .inMilliseconds
            : null,
      };
    }

    return {
      'timestamp': now.toIso8601String(),
      'operations': operations,
      'totalOperations': _operationStartTimes.length,
    };
  }

  /// Reset all operation tracking
  void reset() {
    _operationStartTimes.clear();
    _operationCompleted.clear();
    _operationStatus.clear();
    debugPrint('🔄 TimeoutPreventionService reset');
  }

  /// Get timeout configuration for debugging
  Map<String, int> getTimeoutConfiguration() {
    return {
      'masterTimeout': _masterTimeout.inSeconds,
      'serviceTimeout': _serviceTimeout.inSeconds,
      'networkTimeout': _networkTimeout.inSeconds,
      'databaseTimeout': _databaseTimeout.inSeconds,
    };
  }
}