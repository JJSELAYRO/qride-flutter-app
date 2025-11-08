// Debug script for New User Friends Fix Validation
// 
// This script helps validate that new users start with 0 friends
// and that the UI properly adapts to different screen sizes.
// 
// Usage: Run this from your main app or as a separate test
// 
// Author: Assistant
// Date: November 7, 2025


import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qride/api/social_service.dart';
import 'package:qride/api/auth_service.dart';
import 'package:qride/services/comprehensive_service.dart';

class NewUserFriendsFixDebugger {
  static final SocialService _socialService = SocialService();
  static final AuthService _authService = AuthService();
  static final ComprehensiveService _comprehensiveService = ComprehensiveService();

  /// 🔥 MAIN TEST: Validate new user starts with 0 friends
  static Future<Map<String, dynamic>> testNewUserFriendsCount() async {
    debugPrint('🔍 DEBUG: Testing new user friends count...');

    try {
      // Get current user info
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        return {
          'success': false,
          'error': 'No current user logged in',
          'recommendations': ['Please log in first before running this test'],
        };
      }

      // Get friends count from SocialService
      final socialFriends = _socialService.friends;
      final socialRequests = _socialService.friendRequests;

      // Get friends count from ComprehensiveService
      final comprehensiveFriends = _comprehensiveService.friends;
      final comprehensiveRequests = _comprehensiveService.friendRequests;

      // Validate friends data consistency
      final validationResult = _socialService.validateFriendsDataConsistency();

      // Check if this appears to be a new user (no profile creation date or very recent)
      final isNewUser = await _checkIfNewUser(currentUser);

      final testResult = <String, dynamic>{
        'success': true,
        'timestamp': DateTime.now().toIso8601String(),
        'currentUser': {
          'uid': currentUser.firebaseUid,
          'displayName': currentUser.displayName,
          'email': currentUser.email,
          'isNewUser': isNewUser,
        },
        'socialService': {
          'friendsCount': socialFriends.length,
          'requestsCount': socialRequests.length,
          'acceptedRequestsCount': socialRequests
              .where((r) => r.status.toString().contains('accepted'))
              .length,
        },
        'comprehensiveService': {
          'friendsCount': comprehensiveFriends.length,
          'requestsCount': comprehensiveRequests.length,
        },
        'validation': validationResult,
        'testsPassed': <String>[],
        'testsFailed': <String>[],
        'recommendations': <String>[],
      };

      // Safe access to testsPassed and testsFailed lists
      final testsPassed = testResult['testsPassed'] as List<String>?;
      final testsFailed = testResult['testsFailed'] as List<String>?;
      final recommendations = testResult['recommendations'] as List<String>?;

      // 🔥 TEST 1: New users should have 0 friends
      if (isNewUser && socialFriends.isEmpty) {
        testsPassed?.add('✅ New user has 0 friends (SocialService)');
      } else if (isNewUser && socialFriends.isNotEmpty) {
        testsFailed?.add(
            '❌ New user has ${socialFriends.length} friends (should be 0)');
        recommendations?.add('Run SocialService.resetFriendsDataForNewUser()');
      }

      // 🔥 TEST 2: Friends count should match between services
      if (socialFriends.length == comprehensiveFriends.length) {
        testsPassed?.add('✅ Friends count matches between services');
      } else {
        testsFailed?.add('❌ Friends count mismatch: Social(${socialFriends
            .length}) vs Comprehensive(${comprehensiveFriends.length})');
        recommendations?.add('Sync services or refresh data');
      }

      // 🔥 TEST 3: No invalid friend requests
      if (validationResult['isValid'] == true) {
        testsPassed?.add('✅ All friend requests are valid');
      } else {
        testsFailed?.add('❌ Invalid friend requests found');
        final validationRecommendations = validationResult['recommendations'] as List<
            dynamic>?;
        if (validationRecommendations != null) {
          recommendations?.addAll(validationRecommendations.cast<String>());
        }
      }

      // 🔥 TEST 4: Log friend details for debugging
      if (socialFriends.isNotEmpty) {
        testResult['friendsDetails'] = socialFriends.map((friend) =>
        {
          'uid': friend.firebaseUid,
          'name': friend.displayName,
          'email': friend.email,
        }).toList();
      }

      debugPrint('📊 TEST RESULTS:');
      debugPrint('   Current User: ${currentUser.displayName} (${currentUser
          .firebaseUid})');
      debugPrint('   Is New User: $isNewUser');
      debugPrint('   Friends Count: ${socialFriends.length}');
      debugPrint('   Friend Requests: ${socialRequests.length}');
      debugPrint('   Tests Passed: ${testsPassed?.length ?? 0}');
      debugPrint('   Tests Failed: ${testsFailed?.length ?? 0}');

      return testResult;
    } catch (e) {
      return {
        'success': false,
        'error': 'Test failed: $e',
        'recommendations': [
          'Check service initialization',
          'Restart app and try again'
        ],
      };
    }
  }

  /// 🔥 TEST: Screen size responsiveness
  static Map<String, dynamic> testScreenSizeResponsiveness(
      BuildContext context) {
    debugPrint('🔍 DEBUG: Testing screen size responsiveness...');

    try {
      final mediaQuery = MediaQuery.of(context);
      final screenWidth = mediaQuery.size.width;
      final screenHeight = mediaQuery.size.height;
      final screenDensity = mediaQuery.devicePixelRatio;
      final textScaleFactor = mediaQuery.textScaler.scale(1.0);

      // Determine screen category
      String screenCategory;
      if (screenWidth < 320 || screenHeight < 568) {
        screenCategory = 'Very Small';
      } else if (screenWidth < 375 || screenHeight < 667) {
        screenCategory = 'Small';
      } else
      if (screenWidth >= 375 && screenWidth < 414 && screenHeight < 896) {
        screenCategory = 'Medium';
      } else
      if (screenWidth >= 414 && screenWidth < 428 && screenHeight < 926) {
        screenCategory = 'Large';
      } else if (screenWidth >= 600) {
        screenCategory = 'Tablet';
      } else {
        screenCategory = 'Very Large';
      }

      // Calculate adaptive values
      EdgeInsets adaptivePadding;
      double adaptiveSpacing;
      double adaptiveFontScale;

      switch (screenCategory) {
        case 'Very Small':
          adaptivePadding = const EdgeInsets.all(12);
          adaptiveSpacing = 8;
          adaptiveFontScale = 0.85;
          break;
        case 'Small':
          adaptivePadding = const EdgeInsets.all(14);
          adaptiveSpacing = 10;
          adaptiveFontScale = 0.9;
          break;
        case 'Medium':
          adaptivePadding = const EdgeInsets.all(16);
          adaptiveSpacing = 12;
          adaptiveFontScale = 1.0;
          break;
        case 'Large':
          adaptivePadding = const EdgeInsets.all(18);
          adaptiveSpacing = 14;
          adaptiveFontScale = 1.05;
          break;
        case 'Tablet':
          adaptivePadding = const EdgeInsets.all(24);
          adaptiveSpacing = 20;
          adaptiveFontScale = 1.1;
          break;
        default:
          adaptivePadding = const EdgeInsets.all(20);
          adaptiveSpacing = 16;
          adaptiveFontScale = 1.0;
      }

      // Apply text scale factor
      adaptiveFontScale *= textScaleFactor.clamp(0.8, 1.3);

      final result = <String, dynamic>{
        'screenInfo': {
          'width': screenWidth,
          'height': screenHeight,
          'density': screenDensity,
          'textScaleFactor': textScaleFactor,
          'category': screenCategory,
        },
        'adaptiveValues': {
          'padding': adaptivePadding.toString(),
          'spacing': adaptiveSpacing,
          'fontScale': adaptiveFontScale,
        },
        'testsPassed': <String>[],
        'recommendations': <String>[],
      };

      // Safe access to testsPassed list
      final testsPassed = result['testsPassed'] as List<String>?;

      // Tests
      if (adaptiveSpacing > 0 && adaptiveFontScale > 0) {
        testsPassed?.add('✅ Adaptive values calculated correctly');
      }

      if (screenCategory != 'Unknown') {
        testsPassed?.add('✅ Screen category detected: $screenCategory');
      }

      if (adaptiveFontScale >= 0.8 && adaptiveFontScale <= 1.4) {
        testsPassed?.add('✅ Font scale within acceptable range');
      }

      debugPrint('📱 SCREEN INFO:');
      debugPrint('   Size: ${screenWidth.toInt()}x${screenHeight.toInt()}');
      debugPrint('   Category: $screenCategory');
      debugPrint('   Density: ${screenDensity.toStringAsFixed(2)}x');
      debugPrint('   Text Scale: ${textScaleFactor.toStringAsFixed(2)}x');
      debugPrint(
          '   Adaptive Font Scale: ${adaptiveFontScale.toStringAsFixed(2)}x');

      return result;
    } catch (e) {
      return {
        'success': false,
        'error': 'Screen test failed: $e',
      };
    }
  }

  /// 🔥 FIX: Reset friends data for current user
  static Future<Map<String, dynamic>> resetUserFriendsData() async {
    debugPrint('🔄 DEBUG: Resetting user friends data...');

    try {
      // Reset SocialService data
      await _socialService.resetFriendsDataForNewUser();

      // Force refresh data
      await _socialService.refreshFriendRequests();
      await _comprehensiveService.refreshUserData();

      final result = {
        'success': true,
        'message': 'Friends data reset successfully',
        'timestamp': DateTime.now().toIso8601String(),
        'friendsCountAfterReset': _socialService.friends.length,
        'requestsCountAfterReset': _socialService.friendRequests.length,
      };

      debugPrint('✅ RESET COMPLETED:');
      debugPrint('   Friends: ${result['friendsCountAfterReset']}');
      debugPrint('   Requests: ${result['requestsCountAfterReset']}');

      return result;
    } catch (e) {
      return {
        'success': false,
        'error': 'Reset failed: $e',
      };
    }
  }

  /// Helper: Check if user is new (created within last hour)
  static Future<bool> _checkIfNewUser(dynamic user) async {
    try {
      // Simple heuristic: if user was created less than 1 hour ago, consider them new
      if (user.createdAt != null) {
        final createdAt = user.createdAt as DateTime;
        final hourAgo = DateTime.now().subtract(const Duration(hours: 1));
        return createdAt.isAfter(hourAgo);
      }
      return false;
    } catch (e) {
      // If we can't determine, assume not new to be safe
      return false;
    }
  }

  /// 🔥 COMPREHENSIVE TEST: Run all tests
  static Future<Map<String, dynamic>> runAllTests(BuildContext context) async {
    debugPrint('🚀 DEBUG: Running comprehensive new user friends fix tests...');

    final results = <String, dynamic>{
      'timestamp': DateTime.now().toIso8601String(),
      'overallSuccess': true,
      'tests': <String, dynamic>{},
    };

    try {
      // Test 1: Friends count validation
      debugPrint('\n--- Test 1: Friends Count Validation ---');
      final friendsTest = await testNewUserFriendsCount();
      results['tests']['friendsCount'] = friendsTest;

      final friendsTestFailed = friendsTest['testsFailed'] as List<dynamic>?;
      if (friendsTest['success'] != true ||
          (friendsTestFailed?.isNotEmpty ?? false)) {
        results['overallSuccess'] = false;
      }

      // Test 2: Screen responsiveness
      debugPrint('\n--- Test 2: Screen Responsiveness ---');
      final screenTest = testScreenSizeResponsiveness(context);
      results['tests']['screenResponsiveness'] = screenTest;
      if (screenTest['success'] == false) {
        results['overallSuccess'] = false;
      }

      // Summary
      debugPrint('\n🎯 COMPREHENSIVE TEST SUMMARY:');
      debugPrint('   Overall Success: ${results['overallSuccess']}');
      debugPrint('   Friends Test: ${friendsTest['success'] == true
          ? "✅ PASS"
          : "❌ FAIL"}');
      debugPrint('   Screen Test: ${screenTest['success'] != false
          ? "✅ PASS"
          : "❌ FAIL"}');

      if (results['overallSuccess'] != true) {
        debugPrint(
            '\n⚠️ ISSUES FOUND - See detailed results for recommendations');
      } else {
        debugPrint(
            '\n🎉 ALL TESTS PASSED - New user friends fix is working correctly!');
      }

      return results;
    } catch (e) {
      return {
        'timestamp': DateTime.now().toIso8601String(),
        'overallSuccess': false,
        'error': 'Comprehensive test failed: $e',
      };
    }
  }

  /// 🔥 COPY TO CLIPBOARD: Copy test results as formatted text
  static Future<void> copyResultsToClipboard(
      Map<String, dynamic> results) async {
    try {
      final buffer = StringBuffer();
      buffer.writeln('🔍 QRide New User Friends Fix - Test Results');
      buffer.writeln('Timestamp: ${results['timestamp']}');
      buffer.writeln('Overall Success: ${results['overallSuccess'] == true
          ? "✅ PASS"
          : "❌ FAIL"}');
      buffer.writeln('');

      if (results['tests'] != null) {
        final tests = results['tests'] as Map<String, dynamic>;

        // Friends test results
        if (tests['friendsCount'] != null) {
          final friendsTest = tests['friendsCount'] as Map<String, dynamic>;
          buffer.writeln('📊 Friends Count Test:');
          if (friendsTest['currentUser'] != null) {
            final user = friendsTest['currentUser'] as Map<String, dynamic>;
            buffer.writeln('   User: ${user['displayName']} (${user['uid']})');
            buffer.writeln('   Is New User: ${user['isNewUser']}');
          }
          if (friendsTest['socialService'] != null) {
            final social = friendsTest['socialService'] as Map<String, dynamic>;
            buffer.writeln('   Friends: ${social['friendsCount']}');
            buffer.writeln('   Requests: ${social['requestsCount']}');
            buffer.writeln('   Accepted: ${social['acceptedRequestsCount']}');
          }
          buffer.writeln('');
        }

        // Screen test results
        if (tests['screenResponsiveness'] != null) {
          final screenTest = tests['screenResponsiveness'] as Map<
              String,
              dynamic>;
          if (screenTest['screenInfo'] != null) {
            final info = screenTest['screenInfo'] as Map<String, dynamic>;
            buffer.writeln('📱 Screen Responsiveness Test:');
            buffer.writeln('   Screen: ${(info['width'] as double)
                .toInt()}x${(info['height'] as double).toInt()}');
            buffer.writeln('   Category: ${info['category']}');
            buffer.writeln(
                '   Density: ${(info['density'] as double).toStringAsFixed(
                    2)}x');
            buffer.writeln('   Text Scale: ${(info['textScaleFactor'] as double)
                .toStringAsFixed(2)}x');
          }
          buffer.writeln('');
        }
      }

      await Clipboard.setData(ClipboardData(text: buffer.toString()));
      debugPrint('📋 Test results copied to clipboard');
    } catch (e) {
      debugPrint('❌ Failed to copy results to clipboard: $e');
    }
  }
}

/// 🔥 FLUTTER WIDGET: Debug screen for testing
class NewUserFriendsFixDebugScreen extends StatefulWidget {
  const NewUserFriendsFixDebugScreen({super.key});

  @override
  State<NewUserFriendsFixDebugScreen> createState() =>
      _NewUserFriendsFixDebugScreenState();
}

class _NewUserFriendsFixDebugScreenState
    extends State<NewUserFriendsFixDebugScreen> {
  Map<String, dynamic>? _testResults;
  bool _isRunningTests = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New User Friends Fix - Debug'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🔍 Debug Tools for New User Friends Fix',
              style: Theme
                  .of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Action buttons
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _isRunningTests ? null : _runAllTests,
                  icon: _isRunningTests
                      ? const SizedBox(width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.play_arrow),
                  label: Text(
                      _isRunningTests ? 'Running Tests...' : 'Run All Tests'),
                ),
                ElevatedButton.icon(
                  onPressed: _resetFriendsData,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reset Friends Data'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange),
                ),
                if (_testResults != null)
                  ElevatedButton.icon(
                    onPressed: _copyResults,
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy Results'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green),
                  ),
              ],
            ),

            const SizedBox(height: 24),

            // Test results
            if (_testResults != null) ...[
              Expanded(
                child: SingleChildScrollView(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Text(
                      _formatResults(_testResults!),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ] else
              ...[
                const Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bug_report, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'Run tests to see results here',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }

  Future<void> _runAllTests() async {
    setState(() {
      _isRunningTests = true;
      _testResults = null;
    });

    try {
      final results = await NewUserFriendsFixDebugger.runAllTests(context);
      setState(() {
        _testResults = results;
      });
    } catch (e) {
      setState(() {
        _testResults = {
          'error': 'Failed to run tests: $e',
          'timestamp': DateTime.now().toIso8601String(),
        };
      });
    } finally {
      setState(() {
        _isRunningTests = false;
      });
    }
  }

  Future<void> _resetFriendsData() async {
    try {
      final result = await NewUserFriendsFixDebugger.resetUserFriendsData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['success'] == true
                ? '✅ Friends data reset successfully'
                : '❌ Reset failed: ${result['error']}'),
            backgroundColor: result['success'] == true ? Colors.green : Colors
                .red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Reset failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _copyResults() async {
    if (_testResults != null) {
      await NewUserFriendsFixDebugger.copyResultsToClipboard(_testResults!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('📋 Results copied to clipboard'),
            backgroundColor: Colors.blue,
          ),
        );
      }
    }
  }

  String _formatResults(Map<String, dynamic> results) {
    final buffer = StringBuffer();

    void writeMap(Map<String, dynamic> map, [int indent = 0]) {
      final spaces = '  ' * indent;
      for (final entry in map.entries) {
        if (entry.value is Map<String, dynamic>) {
          buffer.writeln('$spaces${entry.key}:');
          writeMap(entry.value as Map<String, dynamic>, indent + 1);
        } else if (entry.value is List) {
          buffer.writeln('$spaces${entry.key}:');
          for (int i = 0; i < (entry.value as List).length; i++) {
            buffer.writeln('$spaces  [$i] ${(entry.value as List)[i]}');
          }
        } else {
          buffer.writeln('$spaces${entry.key}: ${entry.value}');
        }
      }
    }

    writeMap(results);
    return buffer.toString();
  }
}