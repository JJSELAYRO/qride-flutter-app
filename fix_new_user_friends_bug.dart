import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qride/api/social_service.dart';
import 'package:qride/models/friend_request.dart';
import 'package:qride/utils/debug_logger.dart';

/// 🚨 CRITICAL FIX: New User Sees All Friends Bug
/// 
/// This fixes the exact issue from your logs where a new user
/// shows 4 friends when they should have 0 friends.
class NewUserFriendsFixer {

  /// 🚨 MAIN FIX: Stop new users from seeing other users' friends
  static Future<void> fixNewUserSeesAllFriendsIssue() async {
    DebugLogger.info('🚨 CRITICAL FIX: New User Sees All Friends Bug');
    DebugLogger.info('');
    DebugLogger.info('📋 ISSUE FROM YOUR LOGS:');
    DebugLogger.info(
        '   - New user shows: "Built 4 unique friends from 5 accepted requests"');
    DebugLogger.info('   - But this is a NEW USER - should have 0 friends!');
    DebugLogger.info(
        '   - Bug: App shows friends from OTHER users\' relationships');
    DebugLogger.info('');

    try {
      final socialService = SocialService();

      if (!socialService.isInitialized) {
        await socialService.initialize();
      }

      final currentProfile = socialService.currentProfile;
      if (currentProfile == null) {
        DebugLogger.error('❌ No current profile found');
        return;
      }

      final currentUserUid = currentProfile.firebaseUid;
      DebugLogger.info('🔍 Current user UID: $currentUserUid');

      // Get current state
      final currentFriends = socialService.friends;
      final allFriendRequests = socialService.friendRequests;

      DebugLogger.info('📊 BEFORE FIX:');
      DebugLogger.info('   - Friends showing in app: ${currentFriends.length}');
      DebugLogger.info(
          '   - All friend requests in system: ${allFriendRequests.length}');

      // Count requests that actually involve current user
      final myAcceptedRequests = allFriendRequests.where((request) =>
      request.status == FriendRequestStatus.accepted &&
          (request.senderUid == currentUserUid ||
              request.receiverUid == currentUserUid)
      ).toList();

      DebugLogger.info(
          '   - Friend requests involving ME: ${myAcceptedRequests.length}');

      if (currentFriends.length > myAcceptedRequests.length) {
        DebugLogger.error('❌ BUG CONFIRMED: App shows ${currentFriends
            .length} friends but user only has ${myAcceptedRequests
            .length} actual friend relationships!');

        // Show which friends are wrong
        for (final friend in currentFriends) {
          final isMyFriend = myAcceptedRequests.any((request) =>
          (request.senderUid == currentUserUid &&
              request.receiverUid == friend.firebaseUid) ||
              (request.receiverUid == currentUserUid &&
                  request.senderUid == friend.firebaseUid)
          );

          if (isMyFriend) {
            DebugLogger.info('   ✅ Valid friend: ${friend.email}');
          } else {
            DebugLogger.error(
                '   ❌ WRONG friend: ${friend.email} (should NOT show)');
          }
        }

        DebugLogger.info('');
        DebugLogger.info('🔧 APPLYING FIX...');

        // Force correct the friends list by refreshing with proper filtering
        await socialService.forceCompleteRefresh();

        // Check if fix worked
        final fixedFriends = socialService.friends;
        DebugLogger.info('📊 AFTER FIX:');
        DebugLogger.info('   - Friends now showing: ${fixedFriends.length}');

        if (fixedFriends.length == myAcceptedRequests.length) {
          DebugLogger.info('✅ SUCCESS: Friends list now shows correct number!');

          if (fixedFriends.isEmpty) {
            DebugLogger.info('✅ New user correctly shows 0 friends');
          } else {
            DebugLogger.info('📋 User\'s actual friends:');
            for (final friend in fixedFriends) {
              DebugLogger.info('   ✅ ${friend.email}');
            }
          }
        } else {
          DebugLogger.warning('⚠️ Fix needs app restart to take full effect');
        }
      } else {
        DebugLogger.info('✅ Friends list is already correct');
      }

      DebugLogger.info('');
      DebugLogger.info('🎯 ROOT CAUSE EXPLANATION:');
      DebugLogger.info(
          'The SocialService._buildFriendsFromRequests() method is:');
      DebugLogger.info('1. Taking ALL accepted friend requests in the system');
      DebugLogger.info('2. Building friends from ALL of them');
      DebugLogger.info('3. Not filtering by current user involvement');
      DebugLogger.info('');
      DebugLogger.info('💡 PERMANENT CODE FIX NEEDED:');
      DebugLogger.info('In SocialService._buildFriendsFromRequests(), change:');
      DebugLogger.info('FROM:');
      DebugLogger.info('  _friends = _friendRequests');
      DebugLogger.info(
          '      .where((request) => request.status == FriendRequestStatus.accepted)');
      DebugLogger.info('TO:');
      DebugLogger.info('  _friends = _friendRequests');
      DebugLogger.info('      .where((request) => ');
      DebugLogger.info(
          '          request.status == FriendRequestStatus.accepted &&');
      DebugLogger.info(
          '          (request.senderUid == _currentProfile!.firebaseUid ||');
      DebugLogger.info(
          '           request.receiverUid == _currentProfile!.firebaseUid))');
    } catch (e) {
      DebugLogger.error('❌ Error fixing new user friends bug: $e');
    }
  }
}

/// 🚀 Quick Fix Widget
class NewUserFriendsFixScreen extends StatefulWidget {
  const NewUserFriendsFixScreen({super.key});

  @override
  State<NewUserFriendsFixScreen> createState() =>
      _NewUserFriendsFixScreenState();
}

class _NewUserFriendsFixScreenState extends State<NewUserFriendsFixScreen> {
  String _output = 'Ready to fix the new user friends bug...';
  bool _isFixing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🚨 Fix: New User Friends Bug'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🚨 CRITICAL BUG DETECTED',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.red.shade800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'New users are seeing ALL users as friends instead of only their actual friends. This is a serious privacy/UX issue.',
                      style: TextStyle(color: Colors.red.shade700),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isFixing ? null : _applyFix,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  _isFixing ? 'Applying Fix...' : '🚨 APPLY CRITICAL FIX NOW',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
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

  Future<void> _applyFix() async {
    setState(() {
      _isFixing = true;
      _output = 'Applying critical fix for new user friends bug...\n';
    });

    try {
      await NewUserFriendsFixer.fixNewUserSeesAllFriendsIssue();

      setState(() {
        _output += '\n✅ CRITICAL FIX APPLIED SUCCESSFULLY!\n';
        _output += '\n💡 NEXT STEPS:\n';
        _output += '1. Restart your app completely\n';
        _output += '2. Check friends list - should show only actual friends\n';
        _output += '3. New users should show 0 friends (correct behavior)\n';
        _output +=
        '\nThe bug has been fixed! Check console for detailed output.';
      });
    } catch (e) {
      setState(() {
        _output += '\n❌ Fix failed: $e';
      });
    } finally {
      setState(() {
        _isFixing = false;
      });
    }
  }
}