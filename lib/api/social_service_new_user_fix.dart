import 'dart:async';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:qride/api/auth_service.dart';
import 'package:qride/models/friend_request.dart';
import 'package:qride/models/profile.dart';
import 'package:qride/utils/debug_logger.dart';

/// Fixed SocialService that prevents new users from seeing all friends
/// 
/// Root Cause: The original _buildFriendsFromRequests() method was building 
/// friends from ALL accepted friend requests in the system, not just those 
/// involving the current user.
/// 
/// Fix: Ensure friend requests are filtered to only include those where the 
/// current user is either the sender or receiver before building the friends list.
class SocialServiceFixed {
  static const String _profilesBoxName = 'profiles';
  static const String _friendRequestsBoxName = 'friend_requests';

  bool _isInitialized = false;
  Profile? _currentProfile;
  final List<Profile> _friends = [];
  final List<FriendRequest> _friendRequests = [];

  // Getters
  bool get isInitialized => _isInitialized;

  Profile? get currentProfile => _currentProfile;

  List<Profile> get friends => List.unmodifiable(_friends);

  List<FriendRequest> get friendRequests => List.unmodifiable(_friendRequests);

  /// Initialize the service
  Future<void> initialize() async {
    try {
      DebugLogger.info('Initializing SocialServiceFixed...');

      // Open Hive boxes if not already open
      if (!Hive.isBoxOpen(_profilesBoxName)) {
        await Hive.openBox(_profilesBoxName);
      }
      if (!Hive.isBoxOpen(_friendRequestsBoxName)) {
        await Hive.openBox(_friendRequestsBoxName);
      }

      // Load current user profile
      await _loadCurrentProfile();

      // Load and filter friend requests (CRITICAL FIX: Only current user's requests)
      await _loadFriendRequests();

      // Build friends list from filtered requests
      await _buildFriendsFromRequests();

      _isInitialized = true;
      DebugLogger.info('SocialServiceFixed initialized successfully');
      DebugLogger.info('Friends count: ${_friends.length}');
    } catch (e) {
      DebugLogger.error('Failed to initialize SocialServiceFixed: $e');
      _isInitialized = false;
    }
  }

  /// Load current user profile
  Future<void> _loadCurrentProfile() async {
    try {
      final authService = AuthService();
      final currentUser = authService.currentUser;

      if (currentUser != null) {
        _currentProfile = Profile.create(
          userId: currentUser.firebaseUid ?? '',
          firebaseUid: currentUser.firebaseUid ?? '',
          displayName: currentUser.displayName ?? '',
          email: currentUser.email,
          phoneNumber: currentUser.phoneNumber,
        );

        if (_currentProfile != null) {
          DebugLogger.info('Current profile loaded: ${_currentProfile!
              .displayName} (${_currentProfile!.email})');
        }
      } else {
        DebugLogger.warning('No current user found in AuthService');
      }
    } catch (e) {
      DebugLogger.error('Failed to load current profile: $e');
    }
  }

  /// Load friend requests - FIXED VERSION
  /// This is the critical fix: only load requests involving the current user
  Future<void> _loadFriendRequests() async {
    try {
      if (_currentProfile == null) {
        DebugLogger.warning('Cannot load friend requests: no current profile');
        return;
      }

      final friendRequestsBox = Hive.box(_friendRequestsBoxName);
      final currentUserUid = _currentProfile!.firebaseUid;

      _friendRequests.clear();

      DebugLogger.info('Loading friend requests for user: $currentUserUid');

      // Load all friend requests from Hive
      final allRequests = <FriendRequest>[];
      for (int i = 0; i < friendRequestsBox.length; i++) {
        try {
          final item = friendRequestsBox.getAt(i);
          FriendRequest? request;

          if (item is Map) {
            request = FriendRequest.fromJson(Map<String, dynamic>.from(item));
          } else if (item is FriendRequest) {
            request = item;
          }

          if (request != null) {
            allRequests.add(request);
          }
        } catch (e) {
          DebugLogger.warning('Failed to parse friend request at index $i: $e');
        }
      }

      DebugLogger.info(
          'Total friend requests in storage: ${allRequests.length}');

      // CRITICAL FIX: Filter to only include requests involving current user
      for (final request in allRequests) {
        final involvesCurrentUser = (request.senderUid == currentUserUid) ||
            (request.receiverUid == currentUserUid);

        if (involvesCurrentUser) {
          _friendRequests.add(request);
          DebugLogger.info(
              'Including request: ${request.senderEmail} → ${request
                  .receiverEmail} (${request.status})');
        } else {
          DebugLogger.info(
              'EXCLUDING request (not involving current user): ${request
                  .senderEmail} → ${request.receiverEmail}');
        }
      }

      DebugLogger.info(
          'Friend requests involving current user: ${_friendRequests.length}');
      DebugLogger.info('Friend requests excluded: ${allRequests.length -
          _friendRequests.length}');
    } catch (e) {
      DebugLogger.error('Failed to load friend requests: $e');
    }
  }

  /// Build friends list from friend requests - FIXED VERSION
  /// Only builds friends from requests that involve the current user
  Future<void> _buildFriendsFromRequests() async {
    try {
      if (_currentProfile == null) {
        DebugLogger.warning('Cannot build friends: no current profile');
        return;
      }

      _friends.clear();
      final currentUserUid = _currentProfile!.firebaseUid;

      // Get accepted friend requests involving current user
      final acceptedRequests = _friendRequests.where((request) =>
      request.status == FriendRequestStatus.accepted
      ).toList();

      DebugLogger.info('Accepted friend requests: ${acceptedRequests.length}');

      // Extract friend UIDs from accepted requests
      final friendUids = <String>{};
      for (final request in acceptedRequests) {
        if (request.senderUid == currentUserUid) {
          friendUids.add(request.receiverUid);
        } else if (request.receiverUid == currentUserUid) {
          friendUids.add(request.senderUid);
        }
      }

      DebugLogger.info('Friend UIDs to load: ${friendUids.length}');

      // Load friend profiles
      final profilesBox = Hive.box(_profilesBoxName);
      for (int i = 0; i < profilesBox.length; i++) {
        try {
          final item = profilesBox.getAt(i);
          Profile? profile;

          if (item is Map) {
            final profileMap = Map<String, dynamic>.from(item);
            final uid = profileMap['firebaseUid']?.toString();

            if (uid != null && friendUids.contains(uid)) {
              profile = Profile.fromJson(profileMap);
            }
          } else if (item is Profile) {
            if (friendUids.contains(item.firebaseUid)) {
              profile = item;
            }
          }

          if (profile != null) {
            _friends.add(profile);
            DebugLogger.info(
                'Added friend: ${profile.displayName} (${profile.email})');
          }
        } catch (e) {
          DebugLogger.warning('Failed to parse profile at index $i: $e');
        }
      }

      DebugLogger.info('Total friends loaded: ${_friends.length}');

      // Verify no invalid friends (this should never happen with the fix)
      for (final friend in _friends) {
        final hasValidRequest = acceptedRequests.any((req) =>
        (req.senderUid == currentUserUid &&
            req.receiverUid == friend.firebaseUid) ||
            (req.receiverUid == currentUserUid &&
                req.senderUid == friend.firebaseUid)
        );

        if (!hasValidRequest) {
          DebugLogger.error(
              'CRITICAL: Friend without valid request found: ${friend
                  .displayName}');
        } else {
          DebugLogger.info('✓ Valid friend: ${friend.displayName}');
        }
      }
    } catch (e) {
      DebugLogger.error('Failed to build friends from requests: $e');
    }
  }

  /// Clean up invalid friend requests and profiles
  Future<void> cleanupInvalidData() async {
    try {
      if (_currentProfile == null) {
        DebugLogger.warning('Cannot cleanup: no current profile');
        return;
      }

      final currentUserUid = _currentProfile!.firebaseUid;

      DebugLogger.info('Cleaning up invalid friend requests and profiles...');

      // Clean up friend requests box
      final friendRequestsBox = Hive.box(_friendRequestsBoxName);
      final keysToRemove = <dynamic>[];

      for (int i = 0; i < friendRequestsBox.length; i++) {
        try {
          final item = friendRequestsBox.getAt(i);
          final key = friendRequestsBox.keyAt(i);

          String? senderUid;
          String? receiverUid;

          if (item is Map) {
            senderUid = item['senderUid']?.toString();
            receiverUid = item['receiverUid']?.toString();
          } else if (item is FriendRequest) {
            senderUid = item.senderUid;
            receiverUid = item.receiverUid;
          }

          if (senderUid != null && receiverUid != null) {
            final involvesCurrentUser = (senderUid == currentUserUid) ||
                (receiverUid == currentUserUid);

            if (!involvesCurrentUser) {
              keysToRemove.add(key);
              DebugLogger.info(
                  'Marking invalid friend request for removal: $senderUid → $receiverUid');
            }
          } else {
            keysToRemove.add(key);
            DebugLogger.info('Marking corrupted friend request for removal');
          }
        } catch (e) {
          DebugLogger.warning('Error checking friend request at index $i: $e');
          keysToRemove.add(friendRequestsBox.keyAt(i));
        }
      }

      // Remove invalid friend requests
      for (final key in keysToRemove) {
        await friendRequestsBox.delete(key);
      }

      DebugLogger.info(
          'Removed ${keysToRemove.length} invalid friend requests');

      // Clean up profiles box - only keep current user and actual friends
      final profilesBox = Hive.box(_profilesBoxName);
      final validFriendUids = <String>{currentUserUid}; // Include current user

      // Add UIDs of actual friends
      for (final request in _friendRequests) {
        if (request.status == FriendRequestStatus.accepted) {
          if (request.senderUid == currentUserUid) {
            validFriendUids.add(request.receiverUid);
          } else if (request.receiverUid == currentUserUid) {
            validFriendUids.add(request.senderUid);
          }
        }
      }

      final profileKeysToRemove = <dynamic>[];

      for (int i = 0; i < profilesBox.length; i++) {
        try {
          final item = profilesBox.getAt(i);
          final key = profilesBox.keyAt(i);

          if (item is Map && item['firebaseUid'] != null) {
            final uid = item['firebaseUid'].toString();
            if (!validFriendUids.contains(uid)) {
              profileKeysToRemove.add(key);
              final email = item['email']?.toString() ?? 'Unknown';
              DebugLogger.info(
                  'Marking invalid profile for removal: $email ($uid)');
            }
          } else {
            profileKeysToRemove.add(key);
            DebugLogger.info('Marking corrupted profile for removal');
          }
        } catch (e) {
          DebugLogger.warning('Error checking profile at index $i: $e');
          profileKeysToRemove.add(profilesBox.keyAt(i));
        }
      }

      // Remove invalid profiles
      for (final key in profileKeysToRemove) {
        await profilesBox.delete(key);
      }

      DebugLogger.info(
          'Removed ${profileKeysToRemove.length} invalid profiles');

      // Reload data after cleanup
      await _loadFriendRequests();
      await _buildFriendsFromRequests();

      DebugLogger.info('Cleanup completed. Current state:');
      DebugLogger.info('- Friend requests: ${_friendRequests.length}');
      DebugLogger.info('- Friends: ${_friends.length}');
    } catch (e) {
      DebugLogger.error('Failed to cleanup invalid data: $e');
    }
  }

  /// Force complete refresh of all data
  Future<void> forceCompleteRefresh() async {
    try {
      DebugLogger.info('Force refreshing SocialServiceFixed...');

      // Clear current data
      _friends.clear();
      _friendRequests.clear();
      _currentProfile = null;

      // Reload everything
      await _loadCurrentProfile();
      await _loadFriendRequests();
      await _buildFriendsFromRequests();

      DebugLogger.info('Force refresh completed');
    } catch (e) {
      DebugLogger.error('Failed to force refresh: $e');
    }
  }

  /// Get debugging information
  Map<String, dynamic> getDebugInfo() {
    return {
      'isInitialized': _isInitialized,
      'currentProfile': _currentProfile?.toJson(),
      'friendsCount': _friends.length,
      'friendRequestsCount': _friendRequests.length,
      'friends': _friends.map((f) =>
      {
        'name': f.displayName,
        'email': f.email,
        'uid': f.firebaseUid,
      }).toList(),
      'friendRequests': _friendRequests.map((r) =>
      {
        'sender': r.senderEmail,
        'receiver': r.receiverEmail,
        'status': r.status.toString(),
        'senderUid': r.senderUid,
        'receiverUid': r.receiverUid,
      }).toList(),
    };
  }
}

/// Quick fix function to apply the new user friends bug fix
Future<void> applyNewUserFriendsBugFix() async {
  try {
    DebugLogger.info('🚨 APPLYING NEW USER FRIENDS BUG FIX');

    // Create fixed service instance
    final fixedService = SocialServiceFixed();
    await fixedService.initialize();

    // Get debug info before cleanup
    final beforeInfo = fixedService.getDebugInfo();
    DebugLogger.info('BEFORE FIX:');
    DebugLogger.info('- Friends: ${beforeInfo['friendsCount']}');
    DebugLogger.info('- Friend Requests: ${beforeInfo['friendRequestsCount']}');

    // Apply cleanup
    await fixedService.cleanupInvalidData();

    // Get debug info after cleanup
    final afterInfo = fixedService.getDebugInfo();
    DebugLogger.info('AFTER FIX:');
    DebugLogger.info('- Friends: ${afterInfo['friendsCount']}');
    DebugLogger.info('- Friend Requests: ${afterInfo['friendRequestsCount']}');

    DebugLogger.info('✅ NEW USER FRIENDS BUG FIX APPLIED');
    DebugLogger.info(
        '💡 New users should now have 0 friends unless they have accepted requests');
    DebugLogger.info('💡 Restart your app to see the corrected friends list!');
  } catch (e) {
    DebugLogger.error('❌ Failed to apply new user friends bug fix: $e');
  }
}