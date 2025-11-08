import 'package:flutter/foundation.dart';
import 'dart:async';

/// 🔥 NEW: Firebase Rate Limiter
/// Prevents "RESOURCE_EXHAUSTED" and "Quota exceeded" errors
/// Implements exponential backoff and circuit breaker patterns
class FirebaseRateLimiter {
  static final FirebaseRateLimiter _instance = FirebaseRateLimiter._internal();

  factory FirebaseRateLimiter() => _instance;

  FirebaseRateLimiter._internal();

  // Rate limiting state
  final Map<String, DateTime> _lastCall = {};
  final Map<String, int> _failureCount = {};
  final Map<String, DateTime> _circuitBreakerUntil = {};

  // Configuration
  static const Duration _minInterval = Duration(seconds: 2);
  static const Duration _quotaBackoffDuration = Duration(minutes: 5);
  static const Duration _operationTimeout = Duration(
      seconds: 5); // 🔥 REDUCED from 10 to 5 seconds
  static const int _maxFailures = 3;

  // 🔥 NEW: Logging controls to reduce spam
  final Map<String, int> _loggedErrors = {};
  static const int _maxLoggedErrorsPerOperation = 3;

  /// Throttle a Firebase operation with rate limiting and circuit breaker
  Future<T?> throttledCall<T>(String operation, Future<T> Function() call, {
    Duration? customInterval,
    Duration? customTimeout,
  }) async {
    final interval = customInterval ?? _minInterval;
    final timeout = customTimeout ?? _operationTimeout;

    try {
      // Check circuit breaker
      if (_isCircuitBreakerOpen(operation)) {
        // 🔥 REDUCED LOGGING: Only log circuit breaker once per operation
        final loggedCount = _loggedErrors['circuit_breaker_$operation'] ?? 0;
        if (loggedCount < 1) {
          debugPrint('🚫 Circuit breaker OPEN for $operation - skipping call');
          _loggedErrors['circuit_breaker_$operation'] = loggedCount + 1;
        }
        return null;
      }

      // Apply rate limiting
      await _applyRateLimit(operation, interval);

      // Execute the operation with timeout
      final result = await call().timeout(timeout);

      // Reset failure count and error logging on success
      _failureCount[operation] = 0;
      _loggedErrors.remove('error_$operation');
      _loggedErrors.remove('circuit_breaker_$operation');
      _lastCall[operation] = DateTime.now();

      return result;
    } catch (e) {
      await _handleError(operation, e);
      return null;
    }
  }

  /// Specialized throttled call for social service initialization with shorter timeout
  Future<T?> socialServiceCall<T>(String operation,
      Future<T> Function() call) async {
    const socialTimeout = Duration(
        seconds: 3); // Very short timeout for social init
    const socialInterval = Duration(milliseconds: 500); // Shorter interval

    try {
      // Check circuit breaker
      if (_isCircuitBreakerOpen(operation)) {
        debugPrint(
            '🚫 Circuit breaker OPEN for $operation - skipping social call');
        return null;
      }

      // Apply rate limiting with shorter interval
      await _applyRateLimit(operation, socialInterval);

      // Execute with very short timeout for social operations
      final result = await call().timeout(socialTimeout);

      // Reset failure count on success
      _failureCount[operation] = 0;
      _lastCall[operation] = DateTime.now();

      debugPrint('✅ Social service call succeeded: $operation');
      return result;
    } on TimeoutException catch (e) {
      debugPrint('⏰ Social service timeout for $operation: ${e.message}');
      await _handleSocialTimeout(operation);
      return null;
    } catch (e) {
      debugPrint('❌ Social service error for $operation: $e');
      await _handleError(operation, e);
      return null;
    }
  }

  /// Handle timeout specifically for social service operations
  Future<void> _handleSocialTimeout(String operation) async {
    final failures = (_failureCount[operation] ?? 0) + 1;
    _failureCount[operation] = failures;

    debugPrint('⏰ Social service timeout #$failures for $operation');

    if (failures >= 2) {
      // Open circuit breaker after just 2 timeouts for social operations
      debugPrint('🚫 Opening circuit breaker for social operation: $operation');
      _circuitBreakerUntil[operation] =
          DateTime.now().add(const Duration(minutes: 1));
    } else {
      // Short backoff for social operations
      _lastCall[operation] = DateTime.now().add(const Duration(seconds: 10));
    }
  }

  /// Check if circuit breaker is open for an operation
  bool _isCircuitBreakerOpen(String operation) {
    final breakerUntil = _circuitBreakerUntil[operation];
    if (breakerUntil == null) return false;

    final now = DateTime.now();
    if (now.isAfter(breakerUntil)) {
      // Circuit breaker timeout expired, reset
      _circuitBreakerUntil.remove(operation);
      _failureCount[operation] = 0;
      debugPrint('🔓 Circuit breaker RESET for $operation');
      return false;
    }

    return true;
  }

  /// Apply rate limiting with exponential backoff
  Future<void> _applyRateLimit(String operation, Duration interval) async {
    final now = DateTime.now();
    final lastCall = _lastCall[operation];

    if (lastCall != null) {
      final timeSinceLastCall = now.difference(lastCall);
      final failures = _failureCount[operation] ?? 0;

      // Exponential backoff based on failure count
      final backoffMultiplier = failures > 0 ? (failures * failures) : 1;
      final adjustedInterval = Duration(
        milliseconds: interval.inMilliseconds * backoffMultiplier,
      );

      if (timeSinceLastCall < adjustedInterval) {
        final waitTime = adjustedInterval - timeSinceLastCall;
        debugPrint('🔄 Rate limiting $operation: waiting ${waitTime
            .inMilliseconds}ms (failures: $failures)');
        await Future.delayed(waitTime);
      }
    }
  }

  /// Handle Firebase operation errors
  Future<void> _handleError(String operation, dynamic error) async {
    final errorString = error.toString().toLowerCase();
    final failures = (_failureCount[operation] ?? 0) + 1;
    _failureCount[operation] = failures;

    // 🔥 REDUCED LOGGING: Only log errors up to max count per operation
    final errorLogKey = 'error_$operation';
    final loggedCount = _loggedErrors[errorLogKey] ?? 0;

    if (loggedCount < _maxLoggedErrorsPerOperation) {
      debugPrint(
          '❌ Firebase error for $operation (failure #$failures): $error');
      _loggedErrors[errorLogKey] = loggedCount + 1;

      if (loggedCount == _maxLoggedErrorsPerOperation - 1) {
        debugPrint(
            '🔇 Further errors for $operation will be suppressed to reduce log spam');
      }
    }

    if (errorString.contains('resource_exhausted') ||
        errorString.contains('quota exceeded')) {
      // Quota exceeded - long backoff
      if (loggedCount < _maxLoggedErrorsPerOperation) {
        debugPrint(
            '💰 Firebase quota exceeded for $operation - backing off for ${_quotaBackoffDuration
                .inMinutes} minutes');
      }
      _lastCall[operation] = DateTime.now().add(_quotaBackoffDuration);
      _circuitBreakerUntil[operation] =
          DateTime.now().add(_quotaBackoffDuration);
    } else if (errorString.contains('permission_denied') ||
        errorString.contains('permission-denied')) {
      // Permission denied - medium backoff
      if (loggedCount < _maxLoggedErrorsPerOperation) {
        debugPrint('🔒 Firebase permission denied for $operation - backing off');
      }
      _lastCall[operation] = DateTime.now().add(const Duration(minutes: 1));
    } else if (errorString.contains('unavailable') ||
        errorString.contains('network')) {
      // Network/availability issues - short backoff
      if (loggedCount < _maxLoggedErrorsPerOperation) {
        debugPrint('📡 Firebase network error for $operation - short backoff');
      }
      _lastCall[operation] = DateTime.now().add(const Duration(seconds: 30));
    } else if (failures >= _maxFailures) {
      // Too many failures - activate circuit breaker
      if (loggedCount < _maxLoggedErrorsPerOperation) {
        debugPrint(
            '🚫 Too many failures for $operation - activating circuit breaker');
      }
      _circuitBreakerUntil[operation] =
          DateTime.now().add(const Duration(minutes: 2));
    }
  }

  /// Execute a Firebase batch operation with rate limiting
  Future<List<T>> throttledBatch<T>(String operationPrefix,
      List<Future<T> Function()> operations, {
        int maxConcurrent = 3,
        Duration delayBetweenBatches = const Duration(milliseconds: 500),
      }) async {
    final results = <T>[];

    // Process operations in batches
    for (int i = 0; i < operations.length; i += maxConcurrent) {
      final batchEnd = (i + maxConcurrent).clamp(0, operations.length);
      final batch = operations.sublist(i, batchEnd);

      debugPrint(
          '🔄 Processing Firebase batch ${(i ~/ maxConcurrent) + 1}: ${batch
              .length} operations');

      // Execute batch operations concurrently
      final batchFutures = batch
          .asMap()
          .entries
          .map((entry) {
        final index = entry.key;
        final operation = entry.value;
        final operationName = '${operationPrefix}_batch_${i + index}';

        return throttledCall(operationName, operation);
      });

      final batchResults = await Future.wait(batchFutures);

      // Add non-null results
      for (final result in batchResults) {
        if (result != null) {
          results.add(result);
        }
      }

      // Delay between batches to avoid overwhelming Firebase
      if (i + maxConcurrent < operations.length) {
        await Future.delayed(delayBetweenBatches);
      }
    }

    debugPrint('✅ Firebase batch completed: ${results.length}/${operations
        .length} successful');
    return results;
  }

  /// Get rate limiter status for debugging
  Map<String, dynamic> getStatus() {
    final now = DateTime.now();
    final operations = <String, dynamic>{};

    final allOperations = <String>{
      ..._lastCall.keys,
      ..._failureCount.keys,
      ..._circuitBreakerUntil.keys,
    };

    for (final operation in allOperations) {
      final lastCall = _lastCall[operation];
      final failures = _failureCount[operation] ?? 0;
      final breakerUntil = _circuitBreakerUntil[operation];

      operations[operation] = {
        'lastCall': lastCall?.toIso8601String(),
        'failures': failures,
        'circuitBreakerOpen': breakerUntil != null &&
            now.isBefore(breakerUntil),
        'circuitBreakerUntil': breakerUntil?.toIso8601String(),
      };
    }

    return {
      'timestamp': now.toIso8601String(),
      'operations': operations,
      'totalOperations': allOperations.length,
    };
  }

  /// Reset rate limiter state
  void reset() {
    _lastCall.clear();
    _failureCount.clear();
    _circuitBreakerUntil.clear();
    debugPrint('🔄 Firebase rate limiter reset');
  }

  /// Reset specific operation
  void resetOperation(String operation) {
    _lastCall.remove(operation);
    _failureCount.remove(operation);
    _circuitBreakerUntil.remove(operation);
    debugPrint('🔄 Firebase rate limiter reset for operation: $operation');
  }

  /// Force close circuit breaker for an operation
  void forceResetCircuitBreaker(String operation) {
    _circuitBreakerUntil.remove(operation);
    _failureCount[operation] = 0;
    debugPrint('🔓 Circuit breaker force reset for: $operation');
  }
}