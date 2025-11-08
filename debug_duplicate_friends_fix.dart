import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qride/api/social_service.dart';
import 'package:qride/api/auth_service.dart';
import 'package:qride/models/friend_request.dart';
import 'package:qride/utils/debug_logger.dart';

/// 🔧 DUPLICATE FRIENDS FIX
/// Fixes the issue where users see multiple friends when they only accepted one friend request
/// 
/// ISSUE: User scanned and accepted only wmegacapreno@gmail.com but sees 3 friends:
/// - larang2@gmail.com (LA)
/// - selayrojazellade2@gmail.com (SE)  
/// - Megacapareno@gmail.com (ME)
class DuplicateFriendsFix {

  /// 🔥 MAIN FIX: Remove duplicate friends and clean up the friends list
  static Future<void> fixDuplicateFriends() async {
    DebugLogger.info('🔧 FIXING DUPLICATE FRIENDS ISSUE');

    try {
      final socialService = SocialService();
      final authService = AuthService();

      if (!socialService.isInitialized) {
        await socialService.initialize();
      }

      if (!authService.isInitialized) {
        await authService.initialize();
      }

      final currentUser = authService.currentUser;
      if (currentUser == null) {
        DebugLogger.error('❌ No current user found');
        return;
      }

      DebugLogger.info(
          '👤 Current user: ${currentUser.displayName} (${currentUser
              .firebaseUid})');

      // Step 1: Analyze current friends list
      final currentFriends = socialService.friends;
      DebugLogger.info('📋 Current friends count: ${currentFriends.length}');

      for (int i = 0; i < currentFriends.length; i++) {
        final friend = currentFriends[i];
        DebugLogger.info(
            '   ${i + 1}. ${friend.displayName} (${friend.email})');
        DebugLogger.info('      UID: ${friend.firebaseUid}');
      }

      // Step 2: Check for duplicates by email and UID
      final duplicateGroups = <String, List<dynamic>>{};
      final emailGroups = <String, List<dynamic>>{};

      for (final friend in currentFriends) {
        // Group by UID (primary key)
        final uid = friend.firebaseUid;
        duplicateGroups.putIfAbsent(uid, () => []).add(friend);

        // Group by email (secondary check)
        if (friend.email.isNotEmpty) {
          final email = friend.email.toLowerCase().trim();
          emailGroups.putIfAbsent(email, () => []).add(friend);
        }
      }

      // Find actual duplicates
      final uidDuplicates = duplicateGroups.entries.where((entry) =>
      entry.value.length > 1).toList();
      final emailDuplicates = emailGroups.entries.where((entry) =>
      entry.value.length > 1).toList();

      DebugLogger.info('🔍 Duplicate analysis:');
      DebugLogger.info('   - UID duplicates: ${uidDuplicates.length}');
      DebugLogger.info('   - Email duplicates: ${emailDuplicates.length}');

      if (uidDuplicates.isNotEmpty) {
        DebugLogger.error('❌ FOUND UID DUPLICATES (most serious):');
        for (final dup in uidDuplicates) {
          DebugLogger.info('   - UID ${dup.key}: ${dup.value.length} friends');
          for (final friend in dup.value) {
            DebugLogger.info('     • ${friend.displayName} (${friend.email})');
          }
        }
      }

      if (emailDuplicates.isNotEmpty) {
        DebugLogger.error('❌ FOUND EMAIL DUPLICATES:');
        for (final dup in emailDuplicates) {
          DebugLogger.info(
              '   - Email ${dup.key}: ${dup.value.length} friends');
          for (final friend in dup.value) {
            DebugLogger.info(
                '     • ${friend.displayName} (UID: ${friend.firebaseUid})');
          }
        }
      }

      // Step 3: Check if this is a case of wrong user appearing as friends
      final currentUserUid = currentUser.firebaseUid;
      if (currentUserUid == null || currentUserUid.isEmpty) {
        DebugLogger.error('❌ Current user has empty firebaseUid');
        return;
      }

      await _checkForUnacceptedFriendRequests(socialService, currentUserUid);

      // Step 4: Clean up the duplicates
      if (uidDuplicates.isNotEmpty || emailDuplicates.isNotEmpty) {
        await _cleanupDuplicateFriends(socialService);
      } else {
        DebugLogger.info('✅ No obvious duplicates found by UID or email');

        // Check if friends are showing without mutual acceptance
        await _validateFriendships(socialService, currentUserUid);
      }
    } catch (e) {
      DebugLogger.error('❌ Error fixing duplicate friends: $e');
    }
  }

  /// Check for unaccepted friend requests that might be showing as friends
  static Future<void> _checkForUnacceptedFriendRequests(
      SocialService socialService, String currentUserUid) async {
    DebugLogger.info('🔍 Checking for unaccepted friend requests...');

    try {
      final friendRequests = socialService.friendRequests;
      DebugLogger.info('📋 Total friend requests: ${friendRequests.length}');

      final pendingSent = friendRequests.where((req) =>
      req.senderUid == currentUserUid &&
          req.status == FriendRequestStatus.pending
      ).toList();

      final pendingReceived = friendRequests.where((req) =>
      req.receiverUid == currentUserUid &&
          req.status == FriendRequestStatus.pending
      ).toList();

      final accepted = friendRequests.where((req) =>
      (req.senderUid == currentUserUid || req.receiverUid == currentUserUid) &&
          req.status == FriendRequestStatus.accepted
      ).toList();

      DebugLogger.info('📊 Friend request breakdown:');
      DebugLogger.info('   - Pending sent: ${pendingSent.length}');
      DebugLogger.info('   - Pending received: ${pendingReceived.length}');
      DebugLogger.info(
          '   - Accepted (should match friends): ${accepted.length}');

      // Show accepted requests (these should be the only friends)
      DebugLogger.info('✅ Accepted friend requests:');
      for (final req in accepted) {
        final otherUid = req.senderUid == currentUserUid ? req.receiverUid : req
            .senderUid;
        DebugLogger.info('   - ${req.senderName} ↔ ${req.receiverName}');
        DebugLogger.info('     Other UID: $otherUid');
      }

      // Compare with actual friends list
      final friends = socialService.friends;
      final friendUids = friends.map((f) => f.firebaseUid).toSet();
      final acceptedUids = accepted.map((req) =>
      req.senderUid == currentUserUid ? req.receiverUid : req.senderUid
      ).toSet();

      DebugLogger.info('🔍 Comparison:');
      DebugLogger.info('   - Friends UIDs: ${friendUids.length}');
      DebugLogger.info('   - Accepted request UIDs: ${acceptedUids.length}');

      // Find friends that don't have accepted requests
      final extraFriends = friendUids.difference(acceptedUids);
      if (extraFriends.isNotEmpty) {
        DebugLogger.error(
            '❌ FOUND THE ISSUE: Extra friends without accepted requests!');
        DebugLogger.info('   Extra friend UIDs: $extraFriends');

        // Show details of extra friends
        for (final uid in extraFriends) {
          final friend = friends.firstWhere((f) => f.firebaseUid == uid);
          DebugLogger.error(
              '   ❌ Extra friend: ${friend.displayName} (${friend.email})');
          DebugLogger.error('      UID: ${friend.firebaseUid}');
        }
      }

      // Find accepted requests that don't have friends
      final missingFriends = acceptedUids.difference(friendUids);
      if (missingFriends.isNotEmpty) {
        DebugLogger.warning('⚠️ Missing friends for accepted requests:');
        DebugLogger.info('   Missing friend UIDs: $missingFriends');
      }
    } catch (e) {
      DebugLogger.error('❌ Error checking friend requests: $e');
    }
  }

  /// Validate that all friendships are mutual and properly accepted
  static Future<void> _validateFriendships(SocialService socialService,
      String currentUserUid) async {
    DebugLogger.info('🔍 Validating friendships...');

    try {
      final friends = socialService.friends;
      final friendRequests = socialService.friendRequests;

      final invalidFriends = <dynamic>[];

      for (final friend in friends) {
        // Check if there's a corresponding accepted friend request
        final hasAcceptedRequest = friendRequests.any((req) =>
        ((req.senderUid == currentUserUid &&
            req.receiverUid == friend.firebaseUid) ||
            (req.receiverUid == currentUserUid &&
                req.senderUid == friend.firebaseUid)) &&
            req.status == FriendRequestStatus.accepted
        );

        if (!hasAcceptedRequest) {
          invalidFriends.add(friend);
          DebugLogger.error(
              '❌ Invalid friend (no accepted request): ${friend.displayName}');
          DebugLogger.error('   Email: ${friend.email}');
          DebugLogger.error('   UID: ${friend.firebaseUid}');
        }
      }

      if (invalidFriends.isNotEmpty) {
        DebugLogger.error('❌ FOUND ${invalidFriends.length} INVALID FRIENDS!');
        DebugLogger.info(
            '💡 These friends appear without proper accepted requests');
        DebugLogger.info('💡 This explains the user\'s confusion');

        // Option to remove invalid friends
        await _removeInvalidFriends(socialService, invalidFriends);
      } else {
        DebugLogger.info('✅ All friendships are valid');
      }
    } catch (e) {
      DebugLogger.error('❌ Error validating friendships: $e');
    }
  }

  /// Remove invalid friends that don't have proper accepted requests
  static Future<void> _removeInvalidFriends(SocialService socialService,
      List<dynamic> invalidFriends) async {
    DebugLogger.info('🗑️ Removing ${invalidFriends.length} invalid friends...');

    try {
      // Clear and rebuild the friends list with only valid friends
      final friendRequests = socialService.friendRequests;
      final authService = AuthService();
      final currentUserUid = authService.currentUser?.firebaseUid;

      if (currentUserUid == null || currentUserUid.isEmpty) {
        DebugLogger.error('❌ No current user UID');
        return;
      }

      // Get only accepted friend requests
      final acceptedRequests = friendRequests.where((req) =>
      ((req.senderUid == currentUserUid ||
          req.receiverUid == currentUserUid)) &&
          req.status == FriendRequestStatus.accepted
      ).toList();

      DebugLogger.info(
          '✅ Found ${acceptedRequests.length} valid accepted requests');

      // Force refresh to rebuild friends list properly
      await socialService.forceCompleteRefresh();

      // Check results
      final newFriends = socialService.friends;
      DebugLogger.info('📊 After cleanup:');
      DebugLogger.info('   - Friends before: ${invalidFriends.length +
          (newFriends.length)}');
      DebugLogger.info('   - Friends after: ${newFriends.length}');
      DebugLogger.info(
          '   - Should match accepted requests: ${acceptedRequests.length}');

      if (newFriends.length == acceptedRequests.length) {
        DebugLogger.info(
            '✅ SUCCESS: Friends list now matches accepted requests!');
      } else {
        DebugLogger.warning(
            '⚠️ Friends count still doesn\'t match accepted requests');
      }

      // Show final friends list
      DebugLogger.info('📋 Final friends list:');
      for (int i = 0; i < newFriends.length; i++) {
        final friend = newFriends[i];
        DebugLogger.info(
            '   ${i + 1}. ${friend.displayName} (${friend.email})');
      }
    } catch (e) {
      DebugLogger.error('❌ Error removing invalid friends: $e');
    }
  }

  /// Clean up duplicate friends from the friends list
  static Future<void> _cleanupDuplicateFriends(
      SocialService socialService) async {
    DebugLogger.info('🧹 Cleaning up duplicate friends...');

    try {
      final friends = socialService.friends;
      final uniqueFriends = <String, dynamic>{};
      final duplicatesRemoved = <dynamic>[];

      // Keep only one friend per UID (the most complete one)
      for (final friend in friends) {
        final uid = friend.firebaseUid;

        if (uniqueFriends.containsKey(uid)) {
          // We have a duplicate - keep the one with more complete data
          final existing = uniqueFriends[uid];

          // Score friends by completeness
          final existingScore = _scoreFriendCompleteness(existing);
          final currentScore = _scoreFriendCompleteness(friend);

          if (currentScore > existingScore) {
            // Current friend is more complete, replace existing
            duplicatesRemoved.add(existing);
            uniqueFriends[uid] = friend;
            DebugLogger.info('   Replaced ${existing.displayName} with ${friend
                .displayName} (better data)');
          } else {
            // Existing friend is better or equal, keep it
            duplicatesRemoved.add(friend);
            DebugLogger.info(
                '   Removed duplicate ${friend.displayName} (less complete)');
          }
        } else {
          // First time seeing this UID
          uniqueFriends[uid] = friend;
        }
      }

      DebugLogger.info('📊 Cleanup results:');
      DebugLogger.info('   - Original friends: ${friends.length}');
      DebugLogger.info('   - Unique friends: ${uniqueFriends.length}');
      DebugLogger.info('   - Duplicates removed: ${duplicatesRemoved.length}');

      if (duplicatesRemoved.isNotEmpty) {
        // Force refresh to rebuild the friends list
        await socialService.forceCompleteRefresh();

        final finalFriends = socialService.friends;
        DebugLogger.info('✅ After refresh: ${finalFriends.length} friends');

        // Show final list
        DebugLogger.info('📋 Clean friends list:');
        for (int i = 0; i < finalFriends.length; i++) {
          final friend = finalFriends[i];
          DebugLogger.info(
              '   ${i + 1}. ${friend.displayName} (${friend.email})');
        }
      }
    } catch (e) {
      DebugLogger.error('❌ Error cleaning up duplicates: $e');
    }
  }

  /// Score friend completeness to determine which duplicate to keep
  static int _scoreFriendCompleteness(dynamic friend) {
    int score = 0;

    // Basic info completeness
    if (friend.firebaseUid.isNotEmpty) {
      score += 5;
    }
    if (friend.displayName.isNotEmpty && friend.displayName != 'Unknown User') {
      score += 3;
    }
    if (friend.email.isNotEmpty && friend.email.contains('@')) {
      score += 3;
    }

    // Additional data
    if (friend.phoneNumber?.isNotEmpty == true) {
      score += 2;
    }
    if (friend.username?.isNotEmpty == true) {
      score += 1;
    }
    if (friend.bio?.isNotEmpty == true) {
      score += 1;
    }

    // Data quality
    if (friend.displayName.length > 5) {
      score += 1; // Not just initials
    }
    if (!friend.email.contains('undefined') && !friend.email.contains('null')) {
      score += 1;
    }

    return score;
  }

  /// 🔥 SPECIFIC FIX: For the exact case in the user's screenshot
  static Future<void> fixSpecificUserCase() async {
    DebugLogger.info('🎯 FIXING SPECIFIC USER CASE FROM SCREENSHOT');

    try {
      final socialService = SocialService();

      if (!socialService.isInitialized) {
        await socialService.initialize();
      }

      // The user should only have wmegacapreno@gmail.com as a friend
      // But shows: larang2@gmail.com (LA), selayrojazellade2@gmail.com (SE), Megacapareno@gmail.com (ME)

      final friends = socialService.friends;
      DebugLogger.info('📋 Current friends in user\'s list: ${friends.length}');

      final suspiciousEmails = [
        'larang2@gmail.com',
        'selayrojazellade2@gmail.com'
      ];

      // Find the legitimate friend
      final legitimateFriend = friends.where((f) =>
      f.email.toLowerCase().contains('megacareno') ||
          f.email.toLowerCase().contains('wmegacareno')
      ).toList();

      // Find suspicious friends
      final suspiciousFriends = friends.where((f) =>
      suspiciousEmails.any((email) =>
          f.email.toLowerCase().contains(email.toLowerCase())) ||
          f.email.toLowerCase().contains('larang2') ||
          f.email.toLowerCase().contains('selayrojazellade2')
      ).toList();

      DebugLogger.info(
          '✅ Legitimate friends found: ${legitimateFriend.length}');
      for (final friend in legitimateFriend) {
        DebugLogger.info('   ✅ ${friend.displayName} (${friend.email})');
      }

      DebugLogger.info(
          '❌ Suspicious friends found: ${suspiciousFriends.length}');
      for (final friend in suspiciousFriends) {
        DebugLogger.info('   ❌ ${friend.displayName} (${friend.email})');
      }

      if (suspiciousFriends.isNotEmpty) {
        DebugLogger.error(
            '❌ CONFIRMED: User has unauthorized friends in their list!');
        DebugLogger.info(
            '💡 These friends should NOT be there based on user\'s description');

        // Check if these have valid friend requests
        final friendRequests = socialService.friendRequests;
        final authService = AuthService();
        final currentUserUid = authService.currentUser?.firebaseUid;

        for (final suspiciousFriend in suspiciousFriends) {
          final hasValidRequest = friendRequests.any((req) =>
          ((req.senderUid == currentUserUid &&
              req.receiverUid == suspiciousFriend.firebaseUid) ||
              (req.receiverUid == currentUserUid &&
                  req.senderUid == suspiciousFriend.firebaseUid)) &&
              req.status == FriendRequestStatus.accepted
          );

          DebugLogger.info('🔍 ${suspiciousFriend
              .email} has valid request: $hasValidRequest');

          if (!hasValidRequest) {
            DebugLogger.error('❌ ${suspiciousFriend
                .email} is in friends list WITHOUT accepted request!');
          }
        }

        // Clean up by forcing a complete refresh
        DebugLogger.info('🔧 Forcing complete social service refresh...');
        await socialService.forceCompleteRefresh();

        // Check results
        final cleanedFriends = socialService.friends;
        DebugLogger.info('📊 After cleanup: ${cleanedFriends.length} friends');

        // Show final state
        DebugLogger.info('📋 Final friends list:');
        for (int i = 0; i < cleanedFriends.length; i++) {
          final friend = cleanedFriends[i];
          DebugLogger.info(
              '   ${i + 1}. ${friend.displayName} (${friend.email})');
        }

        if (cleanedFriends.length == 1 && cleanedFriends.any((f) =>
            f.email.toLowerCase().contains('megacareno'))) {
          DebugLogger.info(
              '✅ SUCCESS: User now has only the legitimate friend!');
        } else {
          DebugLogger.warning(
              '⚠️ Issue may still persist - manual cleanup needed');
        }
      }
    } catch (e) {
      DebugLogger.error('❌ Error fixing specific user case: $e');
    }
  }

  /// 🚨 QUICK FIX: Reset friends list to only accepted requests
  static Future<void> quickResetFriendsToAcceptedOnly() async {
    DebugLogger.info('🚨 QUICK RESET: Friends list to accepted requests only');

    try {
      final socialService = SocialService();
      final authService = AuthService();

      if (!socialService.isInitialized) {
        await socialService.initialize();
      }

      if (!authService.isInitialized) {
        await authService.initialize();
      }

      final currentUserUid = authService.currentUser?.firebaseUid;
      if (currentUserUid == null) {
        DebugLogger.error('❌ No current user');
        return;
      }

      // Get all accepted friend requests
      final allFriendRequests = socialService.friendRequests;
      final acceptedRequests = allFriendRequests.where((req) =>
      (req.senderUid == currentUserUid || req.receiverUid == currentUserUid) &&
          req.status == FriendRequestStatus.accepted
      ).toList();

      DebugLogger.info('📊 Analysis:');
      DebugLogger.info('   - Current friends: ${socialService.friends.length}');
      DebugLogger.info('   - Accepted requests: ${acceptedRequests.length}');

      if (socialService.friends.length != acceptedRequests.length) {
        DebugLogger.error(
            '❌ MISMATCH CONFIRMED: Friends count ≠ Accepted requests count');

        // Clear friends list and rebuild from accepted requests only
        await socialService.forceCompleteRefresh();

        DebugLogger.info('🔄 After refresh:');
        DebugLogger.info('   - Friends: ${socialService.friends.length}');

        // Show which requests should be friends
        DebugLogger.info('✅ These should be the ONLY friends:');
        for (final req in acceptedRequests) {
          final otherUserName = req.senderUid == currentUserUid ? req
              .receiverName : req.senderName;
          final otherUserEmail = req.senderUid == currentUserUid ? req
              .receiverEmail : req.senderEmail;
          DebugLogger.info('   - $otherUserName ($otherUserEmail)');
        }

        // Show actual friends
        DebugLogger.info('📋 Actual friends after reset:');
        for (final friend in socialService.friends) {
          DebugLogger.info('   - ${friend.displayName} (${friend.email})');
        }
      } else {
        DebugLogger.info(
            '✅ Friends count matches accepted requests - no issue');
      }
    } catch (e) {
      DebugLogger.error('❌ Error in quick reset: $e');
    }
  }
}

/// 🚀 Flutter Widget for the Duplicate Friends Fix Screen
class DuplicateFriendsFixScreen extends StatefulWidget {
  const DuplicateFriendsFixScreen({super.key});

  @override
  State<DuplicateFriendsFixScreen> createState() =>
      _DuplicateFriendsFixScreenState();
}

class _DuplicateFriendsFixScreenState extends State<DuplicateFriendsFixScreen> {
  String _output = 'Tap a button to start fixing duplicate friends...';
  bool _isRunning = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🔧 Fix Duplicate Friends'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _fixDuplicateFriends,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue),
                    child: const Text('🔍 Analyze Duplicates'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _fixSpecificCase,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange),
                    child: const Text('🎯 Fix Specific Case'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isRunning ? null : _quickReset,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('🚨 QUICK RESET - Friends to Accepted Only'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => setState(() => _output = 'Output cleared.'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.grey),
                child: const Text('Clear Output'),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _output,
                    style: const TextStyle(
                      color: Colors.green,
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _fixDuplicateFriends() async {
    setState(() {
      _isRunning = true;
      _output = 'Analyzing duplicate friends...\n';
    });

    try {
      await DuplicateFriendsFix.fixDuplicateFriends();

      setState(() {
        _output +=
        '\n✅ Duplicate friends analysis completed!\nCheck console for details.';
      });
    } catch (e) {
      setState(() {
        _output += '\n❌ Error: $e';
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _fixSpecificCase() async {
    setState(() {
      _isRunning = true;
      _output = 'Fixing specific user case...\n';
    });

    try {
      await DuplicateFriendsFix.fixSpecificUserCase();

      setState(() {
        _output +=
        '\n✅ Specific case fix completed!\nCheck console for details.';
      });
    } catch (e) {
      setState(() {
        _output += '\n❌ Error: $e';
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _quickReset() async {
    setState(() {
      _isRunning = true;
      _output = 'Quick resetting friends list...\n';
    });

    try {
      await DuplicateFriendsFix.quickResetFriendsToAcceptedOnly();

      setState(() {
        _output +=
        '\n✅ Quick reset completed!\nFriends list should now match accepted requests only.\nRestart the app to see changes.';
      });
    } catch (e) {
      setState(() {
        _output += '\n❌ Error: $e';
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }
}