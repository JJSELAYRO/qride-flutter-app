import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import '../api/social_service.dart';
import '../api/auth_service.dart';

/// 🔥 NEW: Utility class to validate SocialService performance and health
class SocialServiceValidator {
  static final SocialServiceValidator _instance = SocialServiceValidator
      ._internal();

  factory SocialServiceValidator() => _instance;

  SocialServiceValidator._internal();

  /// Validate that SocialService is working correctly
  static Future<ValidationResult> validateSocialService() async {
    final stopwatch = Stopwatch()
      ..start();
    final issues = <String>[];
    final successes = <String>[];

    try {
      debugPrint('🔍 SocialServiceValidator: Starting validation...');

      // Test 1: Check if Hive adapters are registered
      if (!Hive.isAdapterRegistered(3) || !Hive.isAdapterRegistered(4)) {
        issues.add(
            'Required Hive adapters (Profile: 3, FriendRequest: 4) not registered');
      } else {
        successes.add('Hive adapters properly registered');
      }

      // Test 2: Check if essential boxes are available
      try {
        if (Hive.isBoxOpen('profiles')) {
          final profileBox = Hive.box('profiles');
          if (profileBox.isOpen) {
            successes.add('Profile box is open and accessible');
          }
        }
      } catch (e) {
        issues.add('Profile box issue: $e');
      }

      try {
        if (Hive.isBoxOpen('friend_requests')) {
          final friendRequestBox = Hive.box('friend_requests');
          if (friendRequestBox.isOpen) {
            successes.add('Friend request box is open and accessible');
          }
        }
      } catch (e) {
        issues.add('Friend request box issue: $e');
      }

      // Test 3: Check SocialService initialization
      final socialService = SocialService();
      if (!socialService.isInitialized) {
        issues.add('SocialService is not initialized');
      } else {
        successes.add('SocialService is initialized');
      }

      // Test 4: Check AuthService integration
      final authService = AuthService();
      if (authService.currentUser != null) {
        successes.add(
            'AuthService integration working (user: ${authService.currentUser
                ?.displayName})');
      } else {
        issues.add('AuthService integration issue - no current user');
      }

      // Test 5: Performance check
      stopwatch.stop();
      final validationTime = stopwatch.elapsedMilliseconds;

      if (validationTime > 1000) {
        issues.add(
            'Validation took too long: ${validationTime}ms (should be under 1000ms)');
      } else {
        successes.add('Validation completed quickly: ${validationTime}ms');
      }

      debugPrint(
          '✅ SocialServiceValidator: Validation completed in ${validationTime}ms');
      debugPrint('   Successes: ${successes.length}');
      debugPrint('   Issues: ${issues.length}');

      return ValidationResult(
        isHealthy: issues.isEmpty,
        validationTimeMs: validationTime,
        issues: issues,
        successes: successes,
      );
    } catch (e) {
      stopwatch.stop();
      debugPrint('❌ SocialServiceValidator: Validation failed: $e');

      return ValidationResult(
        isHealthy: false,
        validationTimeMs: stopwatch.elapsedMilliseconds,
        issues: ['Validation crashed: $e', ...issues],
        successes: successes,
      );
    }
  }

  /// Quick health check that can be called frequently
  static bool quickHealthCheck() {
    try {
      final socialService = SocialService();
      return socialService.isInitialized &&
          Hive.isBoxOpen('profiles') &&
          Hive.isBoxOpen('friend_requests');
    } catch (e) {
      debugPrint('⚠️ SocialServiceValidator: Quick health check failed: $e');
      return false;
    }
  }

  /// Get current service statistics
  static Map<String, dynamic> getServiceStats() {
    try {
      final socialService = SocialService();
      return {
        'initialized': socialService.isInitialized,
        'has_profile': socialService.currentProfile != null,
        'profile_name': socialService.currentProfile?.displayName ?? 'None',
        'friends_count': socialService.friends.length,
        'friend_requests_count': socialService.friendRequests.length,
        'profile_box_open': Hive.isBoxOpen('profiles'),
        'friend_request_box_open': Hive.isBoxOpen('friend_requests'),
        'scan_history_available': socialService.scanHistoryService
            .isInitialized,
      };
    } catch (e) {
      return {
        'error': e.toString(),
        'initialized': false,
      };
    }
  }
}

/// Result of SocialService validation
class ValidationResult {
  final bool isHealthy;
  final int validationTimeMs;
  final List<String> issues;
  final List<String> successes;

  const ValidationResult({
    required this.isHealthy,
    required this.validationTimeMs,
    required this.issues,
    required this.successes,
  });

  @override
  String toString() {
    return 'ValidationResult(healthy: $isHealthy, time: ${validationTimeMs}ms, issues: ${issues
        .length}, successes: ${successes.length})';
  }

  /// Get a detailed report
  String getDetailedReport() {
    final buffer = StringBuffer();
    buffer.writeln('=== SocialService Validation Report ===');
    buffer.writeln('Status: ${isHealthy ? "HEALTHY" : "UNHEALTHY"}');
    buffer.writeln('Validation Time: ${validationTimeMs}ms');
    buffer.writeln('');

    if (successes.isNotEmpty) {
      buffer.writeln('✅ Successes (${successes.length}):');
      for (final success in successes) {
        buffer.writeln('  - $success');
      }
      buffer.writeln('');
    }

    if (issues.isNotEmpty) {
      buffer.writeln('❌ Issues (${issues.length}):');
      for (final issue in issues) {
        buffer.writeln('  - $issue');
      }
      buffer.writeln('');
    }

    buffer.writeln('=== End Report ===');
    return buffer.toString();
  }
}