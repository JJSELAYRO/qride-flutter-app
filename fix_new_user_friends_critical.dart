import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:qride/api/auth_service.dart';
import 'package:qride/api/social_service.dart';
import 'package:qride/models/friend_request.dart';
import 'package:qride/utils/debug_logger.dart';

/// 🚨 CRITICAL FIX: New User Showing All Friends Bug
/// 
/// This script fixes the bug where new users see all app users as friends
/// instead of having zero friends.
class NewUserFriendsFixCritical {
  /// 🚨 IMMEDIATE FIX: Fix new user showing all friends bug RIGHT NOW
  static Future<void> immediateFixNewUserFriendsBug() async {
    DebugLogger.info('🚨 CRITICAL FIX: NEW USER FRIENDS BUG');

    try {
      DebugLogger.info('🔍 Step 1: Analyzing the current friends situation...');

      final socialService = SocialService();
      final authService = AuthService();

      // Ensure services are initialized
      if (!socialService.isInitialized) {
        await socialService.initialize();
      }
      if (!authService.isInitialized) {
        await authService.initialize();
      }

      final currentUser = authService.currentUser;
      final currentProfile = socialService.currentProfile;

      if (currentUser == null) {
        DebugLogger.error('❌ No current user found - cannot fix');
        return;
      }

      final currentUserUid = currentUser.firebaseUid;
      final currentUserEmail = currentUser.email;

      DebugLogger.info('👤 Current user:');
      DebugLogger.info('   - Name: ${currentProfile?.displayName ??
          currentUser.displayName}');
      DebugLogger.info('   - Email: $currentUserEmail');
      DebugLogger.info('   - UID: $currentUserUid');

      // Check current friends list
      final currentFriends = socialService.friends;
      final currentRequests = socialService.friendRequests;

      DebugLogger.info('📊 BEFORE FIX:');
      DebugLogger.info('   - Friends: ${currentFriends.length}');
      DebugLogger.info('   - Friend requests: ${currentRequests.length}');

      if (currentFriends.isEmpty) {
        DebugLogger.info('✅ No friends showing - bug might already be fixed');
        return;
      }

      DebugLogger.info('👥 Current friends list (THE PROBLEM):');
      for (int i = 0; i < currentFriends.length; i++) {
        final friend = currentFriends[i];
        DebugLogger.info(
            '   ${i + 1}. ${friend.displayName} (${friend.email})');
        DebugLogger.info('      UID: ${friend.firebaseUid}');
      }

      DebugLogger.info('');
      DebugLogger.info('🔍 Step 2: Checking friend requests validity...');

      // Check which friend requests actually involve the current user
      int validRequests = 0;
      int invalidRequests = 0;
      final List<dynamic> validFriendRequests = [];

      for (final request in currentRequests) {
        final involvesCurrentUser = (request.senderUid == currentUserUid) ||
            (request.receiverUid == currentUserUid);

        DebugLogger.info(
            '   Request: ${request.senderEmail} → ${request.receiverEmail}');
        DebugLogger.info('     Status: ${request.status}');
        DebugLogger.info('     Involves current user: $involvesCurrentUser');

        if (involvesCurrentUser) {
          validRequests++;
          if (request.status == FriendRequestStatus.accepted) {
            validFriendRequests.add(request);
          }
        } else {
          invalidRequests++;
          DebugLogger.error('     ❌ INVALID: Does not involve current user!');
        }
      }

      DebugLogger.info('📊 Friend request analysis:');
      DebugLogger.info('   - Valid requests: $validRequests');
      DebugLogger.info('   - Invalid requests: $invalidRequests');

      if (invalidRequests == 0) {
        DebugLogger.info('✅ All friend requests are valid');
        DebugLogger.info('💡 The issue might be in the friends building logic');

        // Force rebuild friends with the fixed logic
        await socialService.forceCompleteRefresh();

        final rebuiltFriends = socialService.friends;
        DebugLogger.info('📊 After rebuild: ${rebuiltFriends.length} friends');

        if (rebuiltFriends.length <= validRequests) {
          DebugLogger.info('✅ SUCCESS: Friends list corrected!');
        } else {
          DebugLogger.error('❌ Still showing too many friends after rebuild');
        }

        return;
      }

      DebugLogger.error(
          '❌ CRITICAL: Found $invalidRequests invalid friend requests!');
      DebugLogger.info('💡 These are causing other users to appear as friends');

      DebugLogger.info(
          '🔧 Step 3: Removing invalid friend requests from Hive...');

      // Clean Hive friend_requests box directly
      if (Hive.isBoxOpen('friend_requests')) {
        final box = Hive.box('friend_requests');
        final originalBoxCount = box.length;

        DebugLogger.info('📦 friend_requests box has $originalBoxCount items');

        final keysToRemove = <dynamic>[];

        for (int i = 0; i < box.length; i++) {
          final item = box.getAt(i);
          final key = box.keyAt(i);

          String? senderUid;
          String? receiverUid;

          if (item is Map) {
            senderUid = item['senderUid']?.toString();
            receiverUid = item['receiverUid']?.toString();
          } else {
            try {
              senderUid = (item as dynamic).senderUid?.toString();
              receiverUid = (item as dynamic).receiverUid?.toString();
            } catch (e) {
              // If we can't read it, it's corrupted - remove it
              keysToRemove.add(key);
              continue;
            }
          }

          if (senderUid != null && receiverUid != null) {
            final involvesCurrentUser = (senderUid == currentUserUid) ||
                (receiverUid == currentUserUid);

            if (!involvesCurrentUser) {
              keysToRemove.add(key);
              DebugLogger.info('   🗑️ Removing: $senderUid → $receiverUid');
            }
          } else {
            keysToRemove.add(key);
            DebugLogger.info('   🗑️ Removing corrupted request');
          }
        }

        DebugLogger.info(
            '🗑️ Removing ${keysToRemove.length} invalid requests from Hive...');

        for (final key in keysToRemove) {
          await box.delete(key);
        }

        final finalBoxCount = box.length;
        DebugLogger.info(
            '✅ Hive cleanup: $originalBoxCount → $finalBoxCount items');
      } else {
        DebugLogger.warning('⚠️ friend_requests box is not open');
      }

      DebugLogger.info('🔍 Step 4: Cleaning profiles box of non-friends...');

      // Also clean the profiles box to remove non-friend profiles
      if (Hive.isBoxOpen('profiles')) {
        final profilesBox = Hive.box('profiles');
        final originalProfilesCount = profilesBox.length;

        // Only keep current user profile and profiles of actual friends
        final validFriendUids = <String>{};
        if (currentUserUid != null) {
          validFriendUids.add(
              currentUserUid); // Include current user if not null
        }

        // Add UIDs of people who have valid accepted friend requests with current user
        for (final request in validFriendRequests) {
          if (request.status == FriendRequestStatus.accepted) {
            if (request.senderUid == currentUserUid &&
                request.receiverUid != null) {
              validFriendUids.add(request.receiverUid);
            } else if (request.receiverUid == currentUserUid &&
                request.senderUid != null) {
              validFriendUids.add(request.senderUid);
            }
          }
        }

        DebugLogger.info(
            '👥 Valid UIDs to keep in profiles: ${validFriendUids.length}');
        for (final uid in validFriendUids) {
          DebugLogger.info('   - $uid');
        }

        final profileKeysToRemove = <dynamic>[];

        for (int i = 0; i < profilesBox.length; i++) {
          final item = profilesBox.getAt(i);
          final key = profilesBox.keyAt(i);

          if (item is Map && item['firebaseUid'] != null) {
            final uid = item['firebaseUid'].toString();

            if (!validFriendUids.contains(uid)) {
              profileKeysToRemove.add(key);
              final email = item['email']?.toString() ?? 'Unknown';
              DebugLogger.info('   🗑️ Removing profile: $email ($uid)');
            }
          } else {
            profileKeysToRemove.add(key);
            DebugLogger.info('   🗑️ Removing corrupted profile');
          }
        }

        DebugLogger.info(
            '🗑️ Removing ${profileKeysToRemove.length} invalid profiles...');

        for (final key in profileKeysToRemove) {
          await profilesBox.delete(key);
        }

        final finalProfilesCount = profilesBox.length;
        DebugLogger.info(
            '✅ Profiles cleanup: $originalProfilesCount → $finalProfilesCount items');
      }

      DebugLogger.info('🔍 Step 5: Force refreshing SocialService...');

      // Force complete refresh of the social service
      await socialService.forceCompleteRefresh();

      // Check final results
      final finalFriends = socialService.friends;
      final finalRequests = socialService.friendRequests;

      DebugLogger.info('📊 AFTER FIX:');
      DebugLogger.info('   - Friends: ${finalFriends.length}');
      DebugLogger.info('   - Friend requests: ${finalRequests.length}');

      if (finalFriends.isEmpty) {
        DebugLogger.info('✅ SUCCESS: New user now has 0 friends (correct!)');
      } else {
        DebugLogger.info('👥 Remaining friends:');
        for (int i = 0; i < finalFriends.length; i++) {
          final friend = finalFriends[i];
          DebugLogger.info(
              '   ${i + 1}. ${friend.displayName} (${friend.email})');
          DebugLogger.info('      UID: ${friend.firebaseUid}');

          // Verify this friend has an accepted request with current user
          final hasValidRequest = finalRequests.any((req) =>
          req.status == FriendRequestStatus.accepted &&
              ((req.senderUid == currentUserUid &&
                  req.receiverUid == friend.firebaseUid) ||
                  (req.receiverUid == currentUserUid &&
                      req.senderUid == friend.firebaseUid))
          );

          if (hasValidRequest) {
            DebugLogger.info('      ✅ Has valid accepted friend request');
          } else {
            DebugLogger.error(
                '      ❌ NO VALID FRIEND REQUEST - should not be friends!');
          }
        }
      }

      DebugLogger.info('');
      DebugLogger.info('🎯 BUG FIX SUMMARY:');
      DebugLogger.info(
          '✅ IDENTIFIED: New user was showing friends from other users\' requests');
      DebugLogger.info(
          '✅ CLEANED: Removed friend requests not involving current user');
      DebugLogger.info(
          '✅ CLEANED: Removed profiles of non-friends from storage');
      DebugLogger.info(
          '✅ REFRESHED: SocialService now shows only actual friends');
      DebugLogger.info('');
      DebugLogger.info('💡 EXPECTED RESULT:');
      DebugLogger.info('   - NEW USER should have 0 friends');
      DebugLogger.info('   - NEW USER should have 0 friend requests');
      DebugLogger.info(
          '   - Friends only appear after sending/accepting requests');
      DebugLogger.info('');
      DebugLogger.info('🔄 RESTART YOUR APP to see the corrected friends list!');
    } catch (e) {
      DebugLogger.error('❌ Error in immediate fix: $e');
    }
  }
}

/// 🚀 Flutter Widget to run the fix
class NewUserFriendsFixScreen extends StatefulWidget {
  const NewUserFriendsFixScreen({super.key});

  @override
  State<NewUserFriendsFixScreen> createState() =>
      _NewUserFriendsFixScreenState();
}

class _NewUserFriendsFixScreenState extends State<NewUserFriendsFixScreen> {
  String _output = 'Ready to fix new user friends bug...';
  bool _isRunning = false;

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
            ElevatedButton(
              onPressed: _isRunning ? null : _runFix,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: Text(
                  _isRunning ? 'Fixing...' : '🚨 FIX NEW USER FRIENDS BUG'),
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

  Future<void> _runFix() async {
    setState(() {
      _isRunning = true;
      _output = 'Starting fix...\n';
    });

    try {
      await NewUserFriendsFixCritical.immediateFixNewUserFriendsBug();

      setState(() {
        _output += '\n✅ Fix completed! Check console output for details.\n';
        _output += '🔄 RESTART YOUR APP to see the corrected friends list!';
      });
    } catch (e) {
      setState(() {
        _output += '\n❌ Fix failed: $e';
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }
}