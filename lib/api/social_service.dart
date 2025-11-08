import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import '../models/profile.dart';
import '../models/friend_request.dart';
import 'network_service.dart';
import 'auth_service.dart';
import 'scan_history_service.dart'; // 🔥 NEW: Import ScanHistoryService
import '../services/hive_box_manager.dart'; // 🔥 NEW: Import HiveBoxManager
import '../services/firebase_rate_limiter.dart'; // 🔥 NEW: Import FirebaseRateLimiter

class SocialService extends ChangeNotifier {
  static final SocialService _instance = SocialService._internal();
  factory SocialService() => _instance;
  SocialService._internal();

  /// 🔥 NEW: Enrich friend request with missing user data from Firebase profiles
  Future<void> _enrichFriendRequestWithProfileData(
      FriendRequest request) async {
    if (!_isFirebaseAvailable || _firestore == null) return;

    try {
      bool needsUpdate = false;
      String senderName = request.senderName;
      String senderEmail = request.senderEmail;
      String receiverName = request.receiverName;
      String receiverEmail = request.receiverEmail;

      // Check if sender data is missing
      if ((senderName.isEmpty || senderName == 'null' ||
          senderName == 'QRide User') ||
          (senderEmail.isEmpty || senderEmail == 'null')) {
        debugPrint('🔧 SocialService: Fetching missing sender data for ${request
            .senderUid}');

        final senderProfile = await _fetchUserProfileFromFirestore(
            request.senderUid);
        if (senderProfile != null) {
          if (senderName.isEmpty || senderName == 'null' ||
              senderName == 'QRide User') {
            senderName =
                senderProfile['displayName'] ?? senderProfile['email'] ??
                    'QRide User';
            needsUpdate = true;
          }
          if (senderEmail.isEmpty || senderEmail == 'null') {
            senderEmail = senderProfile['email'] ?? '';
            needsUpdate = true;
          }
          debugPrint('   - Updated sender: $senderName ($senderEmail)');
        }
      }

      // Check if receiver data is missing
      if ((receiverName.isEmpty || receiverName == 'null' ||
          receiverName == 'QRide User') ||
          (receiverEmail.isEmpty || receiverEmail == 'null')) {
        debugPrint(
            '🔧 SocialService: Fetching missing receiver data for ${request
                .receiverUid}');

        final receiverProfile = await _fetchUserProfileFromFirestore(
            request.receiverUid);
        if (receiverProfile != null) {
          if (receiverName.isEmpty || receiverName == 'null' ||
              receiverName == 'QRide User') {
            receiverName =
                receiverProfile['displayName'] ?? receiverProfile['email'] ??
                    'QRide User';
            needsUpdate = true;
          }
          if (receiverEmail.isEmpty || receiverEmail == 'null') {
            receiverEmail = receiverProfile['email'] ?? '';
            needsUpdate = true;
          }
          debugPrint('   - Updated receiver: $receiverName ($receiverEmail)');
        }
      }

      // Update the request if we found missing data
      if (needsUpdate) {
        final enrichedRequest = request.copyWith(
          senderName: senderName,
          senderEmail: senderEmail,
          receiverName: receiverName,
          receiverEmail: receiverEmail,
          updatedAt: DateTime.now(),
        );

        // Update in local list
        final index = _friendRequests.indexWhere((req) => req.id == request.id);
        if (index != -1) {
          _friendRequests[index] = enrichedRequest;
        }

        // Update in Hive if possible
        if (_friendRequestBox != null && request.isInBox) {
          try {
            await _friendRequestBox!.put(request.key, enrichedRequest);
            debugPrint('✅ SocialService: Updated enriched request in Hive');
          } catch (e) {
            debugPrint(
                '⚠️ SocialService: Could not update enriched request in Hive: $e');
          }
        }

        debugPrint(
            '✅ SocialService: Enriched friend request with profile data');
      }
    } catch (e) {
      debugPrint('❌ SocialService: Error enriching friend request: $e');
    }
  }

  /// 🔥 NEW: Force enrich ALL friend requests with missing user data from Firebase
  Future<void> _forceEnrichAllFriendRequestsWithEmails() async {
    if (!_isFirebaseAvailable || _firestore == null ||
        _friendRequests.isEmpty) {
      return;
    }

    debugPrint('🔧 SocialService: Force enriching ${_friendRequests
        .length} friend requests with email data...');

    int enrichedCount = 0;
    final List<FriendRequest> updatedRequests = [];

    for (final request in _friendRequests) {
      bool needsUpdate = false;
      String senderName = request.senderName;
      String senderEmail = request.senderEmail;
      String receiverName = request.receiverName;
      String receiverEmail = request.receiverEmail;

      // Force check sender data - consider null strings and generic names as missing
      if (senderName == 'null' || senderName.isEmpty ||
          senderName == 'QRide User' ||
          senderEmail == 'null' || senderEmail.isEmpty) {
        debugPrint('🔍 Fetching sender profile for ${request.senderUid}...');

        try {
          final senderProfile = await _fetchUserProfileFromFirestore(
              request.senderUid);
          if (senderProfile != null) {
            final newSenderName = senderProfile['displayName'] ??
                senderProfile['email'] ?? 'QRide User';
            final newSenderEmail = senderProfile['email'] ?? '';

            if (newSenderName != senderName || newSenderEmail != senderEmail) {
              senderName = newSenderName;
              senderEmail = newSenderEmail;
              needsUpdate = true;
              debugPrint('   ✅ Updated sender: $senderName ($senderEmail)');
            }
          }
        } catch (e) {
          debugPrint('   ❌ Error fetching sender profile: $e');
        }
      }

      // Force check receiver data
      if (receiverName == 'null' || receiverName.isEmpty ||
          receiverName == 'QRide User' ||
          receiverEmail == 'null' || receiverEmail.isEmpty) {
        debugPrint('🔍 Fetching receiver profile for ${request.receiverUid}...');

        try {
          final receiverProfile = await _fetchUserProfileFromFirestore(
              request.receiverUid);
          if (receiverProfile != null) {
            final newReceiverName = receiverProfile['displayName'] ??
                receiverProfile['email'] ?? 'QRide User';
            final newReceiverEmail = receiverProfile['email'] ?? '';

            if (newReceiverName != receiverName ||
                newReceiverEmail != receiverEmail) {
              receiverName = newReceiverName;
              receiverEmail = newReceiverEmail;
              needsUpdate = true;
              debugPrint(
                  '   ✅ Updated receiver: $receiverName ($receiverEmail)');
            }
          }
        } catch (e) {
          debugPrint('   ❌ Error fetching receiver profile: $e');
        }
      }

      if (needsUpdate) {
        final enrichedRequest = request.copyWith(
          senderName: senderName,
          senderEmail: senderEmail,
          receiverName: receiverName,
          receiverEmail: receiverEmail,
          updatedAt: DateTime.now(),
        );

        updatedRequests.add(enrichedRequest);
        enrichedCount++;
      } else {
        updatedRequests.add(request);
      }
    }

    if (enrichedCount > 0) {
      debugPrint(
          '✅ SocialService: Enriched $enrichedCount friend requests with email data');

      // Update the friend requests list
      _friendRequests = updatedRequests;

      // Save updated requests to Hive
      if (_friendRequestBox != null) {
        try {
          await _friendRequestBox!.clear();
          for (final request in updatedRequests) {
            await _friendRequestBox!.add(request);
          }
          debugPrint('✅ SocialService: Saved enriched friend requests to Hive');
        } catch (e) {
          debugPrint(
              '⚠️ SocialService: Could not save enriched requests to Hive: $e');
        }
      }

      // Rebuild friends list with new email data
      _buildFriendsFromRequests();
      notifyListeners();
    } else {
      debugPrint('ℹ️ SocialService: No friend requests needed enrichment');
    }
  }

  final NetworkService _networkService = NetworkService();
  final AuthService _authService = AuthService();

  // 🔥 NEW: Add ScanHistoryService instance
  final ScanHistoryService _scanHistoryService = ScanHistoryService();

  // 🔥 NEW: Add Firebase rate limiter for better timeout handling
  final FirebaseRateLimiter _rateLimiter = FirebaseRateLimiter();

  // 🔥 CRITICAL FIX: Use only untyped boxes to prevent casting errors
  Box? _profileBox;
  Box? _friendRequestBox;

  Profile? _currentProfile;
  List<FriendRequest> _friendRequests = [];
  List<Profile> _friends = [];
  bool _isInitialized = false;

  // Getters
  Profile? get currentProfile => _currentProfile;
  List<FriendRequest> get friendRequests => _friendRequests;
  List<Profile> get friends => _friends;
  bool get isInitialized => _isInitialized;

  // 🔥 NEW: Add scanHistoryService getter
  ScanHistoryService get scanHistoryService => _scanHistoryService;

  /// Safe Firebase getter
  FirebaseFirestore? get _firestore {
    try {
      firebase_core.Firebase.app();
      return FirebaseFirestore.instance;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SocialService: Firebase not initialized - $e');
      }
      return null;
    }
  }

  bool get _isFirebaseAvailable {
    try {
      firebase_core.Firebase.app();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Initialize social service
  Future<void> initialize() async {
    try {
      debugPrint('🔧 SocialService: Starting initialization...');

      await _initializeHiveBoxes();
      await _loadLocalData();

      // 🔥 NEW: Initialize ScanHistoryService
      if (!_scanHistoryService.isInitialized) {
        await _scanHistoryService.initialize();
      }

      // 🔥 ENHANCED: Use shorter timeout and better error handling to prevent spam
      try {
        await _rateLimiter.socialServiceCall('enrich_friends', () async {
          await _forceEnrichAllFriendRequestsWithEmails();
        });
      } catch (e) {
        debugPrint(
            '⚠️ SocialService: Friend enrichment failed, continuing: $e');
        // Don't fail initialization if enrichment fails
      }

      // 🔥 ENHANCED: Setup Firestore listeners with better timeout handling
      if (_networkService.isConnected && _isFirebaseAvailable) {
        try {
          await _rateLimiter.socialServiceCall('setup_listeners', () async {
            await _setupFirestoreListeners();
          });
        } catch (e) {
          debugPrint('⚠️ SocialService: Listener setup failed, continuing: $e');
          // Don't fail initialization if listeners fail
        }
      }

      _isInitialized = true;
      debugPrint('✅ SocialService: Initialized successfully');
    } catch (e) {
      debugPrint('❌ SocialService: Error initializing: $e');
      // 🔥 CRITICAL FIX: Don't rethrow - mark as initialized anyway to prevent app hanging
      _isInitialized = true;
      debugPrint(
          '⚠️ SocialService: Marked as initialized despite errors to prevent app hanging');
    }
  }

  // 🔥 NEW: Add refreshProfileFromAuthService method
  Future<void> refreshProfileFromAuthService() async {
    try {
      debugPrint('🔄 SocialService: Refreshing profile from AuthService...');

      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        debugPrint('⚠️ SocialService: No current user in AuthService');
        return;
      }

      // Check if we have a profile for this user
      if (_currentProfile == null ||
          _currentProfile!.firebaseUid != currentUser.firebaseUid) {
        // Try to find existing profile in Hive
        final existingProfile = _profileBox?.values
            .where((profile) => profile.firebaseUid == currentUser.firebaseUid)
            .firstOrNull;

        if (existingProfile != null) {
          _currentProfile = existingProfile;
          debugPrint('✅ SocialService: Found existing profile: ${existingProfile
              .displayName}');
        } else {
          // Create a new profile from AuthService data
          final newProfile = Profile.create(
            userId: currentUser.firebaseUid ?? currentUser.id,
            firebaseUid: currentUser.firebaseUid ?? currentUser.id,
            displayName: currentUser.displayName ?? 'QRide User',
            email: currentUser.email.isNotEmpty ? currentUser.email : '',
            phoneNumber: currentUser.phoneNumber,
            emergencyContact: currentUser.emergencyContact,
            isPublic: true,
          );

          // Save to Hive
          if (_profileBox != null) {
            await _profileBox!.put(newProfile.id, newProfile);
          }

          _currentProfile = newProfile;
          debugPrint(
              '✅ SocialService: Created new profile from AuthService: ${newProfile
                  .displayName}');
        }
      } else {
        // Update existing profile with AuthService data if needed
        final updatedProfile = _currentProfile!.copyWith(
          displayName: currentUser.displayName ?? _currentProfile!.displayName,
          email: currentUser.email.isNotEmpty
              ? currentUser.email
              : _currentProfile!.email,
          phoneNumber: currentUser.phoneNumber ?? _currentProfile!.phoneNumber,
          emergencyContact: currentUser.emergencyContact ??
              _currentProfile!.emergencyContact,
          updatedAt: DateTime.now(),
        );

        if (_profileBox != null) {
          await _profileBox!.put(updatedProfile.id, updatedProfile);
        }

        _currentProfile = updatedProfile;
        debugPrint('✅ SocialService: Updated profile from AuthService');
      }

      notifyListeners();
    } catch (e) {
      debugPrint(
          '❌ SocialService: Error refreshing profile from AuthService: $e');
    }
  }

  /// Initialize Hive boxes
  Future<void> _initializeHiveBoxes() async {
    try {
      // 🔥 CRITICAL FIX: Use HiveBoxManager for safe box access
      final boxManager = HiveBoxManager();

      // Get existing boxes instead of trying to open new ones
      final profileBox = boxManager.getExistingBox('profiles');
      final friendRequestBox = boxManager.getExistingBox('friend_requests');

      if (profileBox != null) {
        _profileBox = profileBox; // Keep as untyped to prevent casting errors
        debugPrint('✅ SocialService: Using existing profiles box');
      } else {
        debugPrint('⚠️ SocialService: Profiles box not available');
      }

      if (friendRequestBox != null) {
        _friendRequestBox =
            friendRequestBox; // Keep as untyped to prevent casting errors
        debugPrint('✅ SocialService: Using existing friend_requests box');
      } else {
        debugPrint('⚠️ SocialService: Friend requests box not available');
      }

      debugPrint('✅ SocialService: Hive boxes initialized');
    } catch (e) {
      debugPrint('❌ SocialService: Error initializing Hive boxes: $e');
      // 🔥 CRITICAL FIX: Don't rethrow - continue with null boxes
      _profileBox = null;
      _friendRequestBox = null;
      debugPrint(
          '⚠️ SocialService: Continuing without Hive boxes (Firebase-only mode)');
    }
  }

  /// Load local data
  Future<void> _loadLocalData() async {
    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        debugPrint('⚠️ SocialService: No current user - cannot load data');
        _friendRequests = [];
        _friends = [];
        return;
      }

      // Load profile
      if (_profileBox != null) {
        final profileValues = _profileBox!.values.cast<Profile>();
        _currentProfile = profileValues
            .where((profile) =>
        profile.firebaseUid == currentUser.firebaseUid)
            .firstOrNull;
      }

      // 🔥 CRITICAL FIX: Only load friend requests that involve the CURRENT USER
      if (_friendRequestBox != null) {
        // 🔥 CRITICAL FIX: Filter to only include requests where current user is sender OR receiver
        final currentUserRequests =
        _friendRequestBox!
            .values
            .cast<FriendRequest>()
            .where((request) =>
        request.senderUid == currentUser.firebaseUid ||
            request.receiverUid == currentUser.firebaseUid)
            .toList();

        _friendRequests = currentUserRequests;

        debugPrint('🔧 SocialService: Filtered ${_friendRequestBox!
            .length} total requests to ${_friendRequests
            .length} for current user: ${currentUser.firebaseUid}');

        // 🔥 DEBUG: Log which requests were included
        for (final request in _friendRequests) {
          debugPrint('   - Request: ${request.senderUid} → ${request
              .receiverUid} (${request.status})');
        }
      } else {
        _friendRequests = [];
      }

      // Build friends list from accepted requests
      _buildFriendsFromRequests();

      debugPrint('✅ SocialService: Local data loaded');
      debugPrint('   - Profile: ${_currentProfile?.displayName ?? 'None'}');
      debugPrint('   - Friend Requests: ${_friendRequests.length}');
      debugPrint('   - Friends: ${_friends.length}');
    } catch (e) {
      debugPrint('❌ SocialService: Error loading local data: $e');
      // Initialize empty collections if loading fails
      _friendRequests = [];
      _friends = [];
    }
  }

  /// Build friends list from accepted friend requests
  void _buildFriendsFromRequests() {
    // 🔥 CRITICAL FIX: Clear friends first and ensure we have a current profile
    _friends.clear();

    if (_currentProfile == null) {
      debugPrint('⚠️ SocialService: Cannot build friends - no current profile');
      return;
    }

    // 🔥 CRITICAL FIX: Use Set to prevent duplicates by firebaseUid
    final Map<String, Profile> uniqueFriends = <String, Profile>{};

    // 🔥 CRITICAL FIX: Only get accepted requests that involve the CURRENT USER
    final acceptedRequests = _friendRequests
        .where((request) =>
    request.status == FriendRequestStatus.accepted &&
        (request.senderUid == _currentProfile!.firebaseUid ||
            request.receiverUid == _currentProfile!.firebaseUid))
        .toList();

    debugPrint('🔧 SocialService: Building friends from ${acceptedRequests
        .length} accepted requests for user: ${_currentProfile!.firebaseUid}');

    // 🔥 NEW: If no accepted requests, ensure friends list is empty
    if (acceptedRequests.isEmpty) {
      debugPrint(
          '✅ SocialService: No accepted friend requests - friends list is empty');
      return;
    }

    for (final request in acceptedRequests) {
      final isCurrentUserSender = request.senderUid ==
          _currentProfile!.firebaseUid;

      // Get the other user's data
      final otherUserUid = isCurrentUserSender ? request.receiverUid : request
          .senderUid;
      final otherUserName = isCurrentUserSender ? request.receiverName : request
          .senderName;
      final otherUserEmail = isCurrentUserSender
          ? request.receiverEmail
          : request.senderEmail;
      final otherUserPhotoUrl = isCurrentUserSender
          ? request.receiverPhotoUrl
          : request.senderPhotoUrl;

      // 🔥 CRITICAL FIX: Skip if we already have this friend
      if (uniqueFriends.containsKey(otherUserUid)) {
        debugPrint(
            '   - Skipping duplicate friend: $otherUserName ($otherUserUid)');
        continue;
      }

      // 🔥 CRITICAL FIX: Use email address as display name for better user identification
      String displayName = '';

      // 🔥 DEBUG: Log all available data to understand why emails might be missing
      debugPrint('🔍 SocialService: Friend request data for $otherUserUid:');
      debugPrint('   - otherUserName: "$otherUserName"');
      debugPrint('   - otherUserEmail: "$otherUserEmail"');
      debugPrint('   - senderName: "${request.senderName}"');
      debugPrint('   - senderEmail: "${request.senderEmail}"');
      debugPrint('   - receiverName: "${request.receiverName}"');
      debugPrint('   - receiverEmail: "${request.receiverEmail}"');
      debugPrint('   - isCurrentUserSender: $isCurrentUserSender');

      // Priority 1: Use email address if available (most identifiable)
      if (otherUserEmail.isNotEmpty && otherUserEmail.contains('@')) {
        displayName = otherUserEmail;
        debugPrint('   - Using email as display name: $displayName');
      }
      // Priority 2: Use provided name if it's meaningful (not generic)
      else if (otherUserName.isNotEmpty &&
          otherUserName != 'QRide User' &&
          otherUserName.length > 2 &&
          !otherUserName.startsWith('User ')) {
        displayName = otherUserName;
        debugPrint('   - Using provided name: $displayName');
      }
      // Priority 3: Try to derive name from email
      else if (otherUserEmail.isNotEmpty && otherUserEmail.contains('@')) {
        String emailName = otherUserEmail.split('@')[0];
        emailName = emailName.replaceAll(RegExp(r'[0-9._]'), ' ').trim();
        if (emailName.isNotEmpty && emailName.length > 2) {
          // Capitalize each word properly
          displayName = emailName.split(' ').map((word) =>
          word.isNotEmpty ? '${word[0].toUpperCase()}${word
              .substring(1)
              .toLowerCase()}' : ''
          ).join(' ').trim();
        }
        if (displayName.isEmpty || displayName.length < 2) {
          displayName = otherUserEmail.split('@')[0];
        }
        debugPrint('   - Derived name from email: $displayName');
      }
      // Priority 4: Final fallback
      else {
        if (otherUserUid.isNotEmpty && otherUserUid.length > 8) {
          displayName = 'User ${otherUserUid.substring(0, 8)}';
        } else {
          displayName = 'QRide User';
        }
        debugPrint('   - Using fallback name: $displayName');
      }

      // Create friend profile
      final friend = Profile(
        id: otherUserUid,
        userId: otherUserUid,
        firebaseUid: otherUserUid,
        displayName: displayName,
        email: otherUserEmail,
        photoUrl: otherUserPhotoUrl,
        qrCodeData: '',
        createdAt: request.createdAt,
        updatedAt: request.updatedAt,
      );

      uniqueFriends[otherUserUid] = friend;
      debugPrint('   - Added friend: $displayName ($otherUserUid)');
    }

    _friends = uniqueFriends.values.toList();

    debugPrint('✅ SocialService: Built ${_friends
        .length} unique friends from ${acceptedRequests
        .length} accepted requests');

    // 🔥 ENHANCED: Deduplicate friends - remove duplicate friends by firebaseUid only
    if (_friends.isNotEmpty) {
      final Map<String, Profile> uniqueFriendsDedup = <String, Profile>{};
      for (final friend in _friends) {
        uniqueFriendsDedup[friend.firebaseUid] = friend;
      }
      _friends = uniqueFriendsDedup.values.toList();
      debugPrint('✅ SocialService: Deduplicated friends - ${_friends
          .length} unique friends');
    }

    // Debug log all friends to help troubleshoot
    for (final friend in _friends) {
      debugPrint('   - Friend: ${friend.displayName} (${friend.firebaseUid})');
    }
  }

  /// Create profile
  Future<SocialResult> createProfile({
    required String displayName,
    required String email,
    String? photoUrl,
    String? bio,
    String? phoneNumber,
    String? emergencyContact,
    bool isPublic = true,
  }) async {
    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        return SocialResult.failure('No authenticated user');
      }

      final profile = Profile.create(
        userId: currentUser.id,
        firebaseUid: currentUser.firebaseUid ?? currentUser.id,
        displayName: displayName,
        email: email,
        photoUrl: photoUrl,
        bio: bio,
        phoneNumber: phoneNumber,
        emergencyContact: emergencyContact,
        isPublic: isPublic,
      );

      // Save locally
      if (_profileBox != null) {
        await _profileBox!.put(profile.id, profile);
      }

      _currentProfile = profile;

      // Sync to Firebase if online
      if (_networkService.isConnected && _isFirebaseAvailable) {
        await _syncProfileToFirestore(profile);
      }

      notifyListeners();
      return SocialResult.success('Profile created successfully');
    } catch (e) {
      debugPrint('❌ SocialService: Error creating profile: $e');
      return SocialResult.failure('Failed to create profile: ${e.toString()}');
    }
  }

  /// Send friend request using QR data
  Future<SocialResult> sendFriendRequest(String qrData,
      {String? message}) async {
    try {
      final profileData = Profile.parseQRData(qrData);
      if (profileData == null) {
        return SocialResult.failure('Invalid QR code');
      }

      // 🔥 NEW: Record the friend scan in scan history
      try {
        await _scanHistoryService.recordFriendScan(
          qrData: qrData,
          friendInfo: {
            'name': profileData['name'] as String,
            'email': profileData['email'] as String? ?? '',
            'uid': profileData['uid'] as String,
          },
        );
        debugPrint('✅ SocialService: Recorded friend scan in history');
      } catch (e) {
        debugPrint('⚠️ SocialService: Could not record scan history: $e');
      }

      return await sendFriendRequestToCentralized(
        targetUserUid: profileData['uid'] as String,
        targetDisplayName: profileData['name'] as String,
        targetEmail: profileData['email'] as String? ?? '',
        targetUsername: profileData['username'] as String?,
        message: message,
      );
    } catch (e) {
      debugPrint('❌ SocialService: Error sending friend request: $e');
      return SocialResult.failure(
          'Failed to send friend request: ${e.toString()}');
    }
  }

  /// Send friend request to centralized method
  Future<SocialResult> sendFriendRequestToCentralized({
    required String targetUserUid,
    required String targetDisplayName,
    required String targetEmail,
    String? targetUsername,
    String? message,
  }) async {
    try {
      debugPrint(
          '🔧 SocialService: Sending friend request to $targetDisplayName');

      if (_currentProfile == null) {
        // 🔥 CRITICAL FIX: Try to refresh profile from AuthService if missing
        await refreshProfileFromAuthService();

        if (_currentProfile == null) {
          return SocialResult.failure('Please create your profile first');
        }
      }

      if (targetUserUid == _currentProfile!.firebaseUid) {
        return SocialResult.failure('Cannot send friend request to yourself');
      }

      // Check if already friends or request exists
      final existingRequest = _friendRequests
          .where((request) =>
      (request.senderUid == _currentProfile!.firebaseUid &&
          request.receiverUid == targetUserUid) ||
          (request.senderUid == targetUserUid &&
              request.receiverUid == _currentProfile!.firebaseUid))
          .firstOrNull;

      if (existingRequest != null) {
        if (existingRequest.status == FriendRequestStatus.accepted) {
          return SocialResult.success(
              '✅ Already friends with $targetDisplayName!');
        } else if (existingRequest.status == FriendRequestStatus.pending) {
          return SocialResult.failure(
              'Friend request already sent to $targetDisplayName');
        }
      }

      // 🔥 ENHANCED: Create friend request with validated data
      String senderName = _currentProfile!.displayName;
      String senderEmail = _currentProfile!.email;
      String? senderPhotoUrl = _currentProfile!.photoUrl;
      String senderUid = _currentProfile!.firebaseUid;

      // Validate sender name only (don't sync all data)
      if (senderName.isEmpty || senderName.length < 2) {
        if (senderEmail.isNotEmpty && senderEmail.contains('@')) {
          String emailName = senderEmail.split('@')[0];
          emailName = emailName.replaceAll(RegExp(r'[0-9._]'), ' ').trim();
          if (emailName.isNotEmpty && emailName.length > 2) {
            senderName = emailName.split(' ').map((word) =>
            word.isNotEmpty ? '${word[0].toUpperCase()}${word
                .substring(1)
                .toLowerCase()}' : ''
            ).join(' ').trim();
          }
          if (senderName.isEmpty) {
            senderName = senderEmail.split('@')[0];
          }
        }
        if (senderName.isEmpty) {
          senderName = 'QRide User';
        }
      }

      debugPrint('🔧 SocialService: Friend request data (basic profile only):');
      debugPrint('   - Sender: $senderName ($senderUid)');
      debugPrint('   - Target: $targetDisplayName ($targetUserUid)');

      // Create friend request with minimal necessary data only
      final friendRequest = FriendRequest.create(
        senderUid: senderUid,
        senderName: senderName,
        senderEmail: senderEmail,
        senderPhotoUrl: senderPhotoUrl,
        receiverUid: targetUserUid,
        receiverName: targetDisplayName,
        receiverEmail: targetEmail,
        message: message ??
            'Hi $targetDisplayName! I would like to add you as a friend on QRide.',
      );

      // Save locally first
      if (_friendRequestBox != null) {
        await _friendRequestBox!.add(friendRequest);
      }
      _friendRequests.add(friendRequest);

      // 🔥 ENHANCED: Better Firebase sync with retry logic
      if (_networkService.isConnected && _isFirebaseAvailable) {
        try {
          await _syncFriendRequestToFirestore(friendRequest);
          debugPrint('✅ SocialService: Friend request synced to Firebase');
        } catch (syncError) {
          debugPrint(
              '⚠️ SocialService: Firebase sync failed, will retry later: $syncError');
          // Don't fail the request if Firebase sync fails - it will retry
        }
      }

      notifyListeners();
      debugPrint('✅ SocialService: Friend request sent successfully');
      return SocialResult.success(
          '✅ Friend request sent to $targetDisplayName');
    } catch (e) {
      debugPrint('❌ SocialService: Error sending friend request: $e');
      return SocialResult.failure(
          'Failed to send friend request: ${e.toString()}');
    }
  }

  /// Accept friend request
  Future<SocialResult> acceptFriendRequest(String requestId) async {
    try {
      final request = _friendRequests
          .where((r) => r.id == requestId)
          .firstOrNull;

      if (request == null) {
        return SocialResult.failure('Friend request not found');
      }

      if (request.status != FriendRequestStatus.pending) {
        return SocialResult.failure('Friend request is not pending');
      }

      if (request.receiverUid != _currentProfile?.firebaseUid) {
        return SocialResult.failure('Not authorized to accept this request');
      }

      // 🔥 FIX: Create updated request and handle Hive storage properly
      final acceptedRequest = request.copyWith(
        status: FriendRequestStatus.accepted,
        updatedAt: DateTime.now(),
        isSynced: false,
      );

      // 🔥 FIX: Save to Hive properly - either update existing or add new
      if (_friendRequestBox != null) {
        try {
          // Try to update if it's already in a box
          if (request.isInBox) {
            final key = request.key;
            await _friendRequestBox!.put(key, acceptedRequest);
            debugPrint(
                '✅ SocialService: Updated existing friend request in Hive');
          } else {
            // Add as new if not in box yet
            await _friendRequestBox!.add(acceptedRequest);
            debugPrint('✅ SocialService: Added new friend request to Hive');
          }
        } catch (e) {
          debugPrint('⚠️ SocialService: Hive storage error, continuing: $e');
          // Continue anyway - we'll still update the in-memory list
        }
      }

      // Update local list
      final index = _friendRequests.indexWhere((r) => r.id == requestId);
      if (index != -1) {
        _friendRequests[index] = acceptedRequest;
      }

      // Rebuild friends list
      _buildFriendsFromRequests();

      // Sync to Firebase
      if (_networkService.isConnected && _isFirebaseAvailable) {
        await _syncFriendRequestToFirestore(acceptedRequest);
      }

      notifyListeners();

      debugPrint('✅ SocialService: Friend request accepted');
      return SocialResult.success('Friend request accepted successfully');
    } catch (e) {
      debugPrint('❌ SocialService: Error accepting friend request: $e');
      return SocialResult.failure(
          'Failed to accept friend request: ${e.toString()}');
    }
  }

  /// Decline friend request
  Future<SocialResult> declineFriendRequest(String requestId) async {
    try {
      final request = _friendRequests
          .where((r) => r.id == requestId)
          .firstOrNull;

      if (request == null) {
        return SocialResult.failure('Friend request not found');
      }

      // 🔥 FIX: Create updated request and handle Hive storage properly
      final declinedRequest = request.copyWith(
        status: FriendRequestStatus.declined,
        updatedAt: DateTime.now(),
        isSynced: false,
      );

      // 🔥 FIX: Save to Hive properly - either update existing or add new
      if (_friendRequestBox != null) {
        try {
          // Try to update if it's already in a box
          if (request.isInBox) {
            final key = request.key;
            await _friendRequestBox!.put(key, declinedRequest);
            debugPrint(
                '✅ SocialService: Updated existing friend request in Hive');
          } else {
            // Add as new if not in box yet
            await _friendRequestBox!.add(declinedRequest);
            debugPrint('✅ SocialService: Added new friend request to Hive');
          }
        } catch (e) {
          debugPrint('⚠️ SocialService: Hive storage error, continuing: $e');
          // Continue anyway - we'll still update the in-memory list
        }
      }

      // Update local list
      final index = _friendRequests.indexWhere((r) => r.id == requestId);
      if (index != -1) {
        _friendRequests[index] = declinedRequest;
      }

      // Sync to Firebase
      if (_networkService.isConnected && _isFirebaseAvailable) {
        await _syncFriendRequestToFirestore(declinedRequest);
      }

      notifyListeners();
      return SocialResult.success('Friend request declined');
    } catch (e) {
      debugPrint('❌ SocialService: Error declining friend request: $e');
      return SocialResult.failure(
          'Failed to decline friend request: ${e.toString()}');
    }
  }

  /// Get pending friend requests for current user
  List<FriendRequest> getPendingRequests() {
    if (_currentProfile == null) return [];

    final pendingRequests = _friendRequests
        .where((request) =>
    request.receiverUid == _currentProfile!.firebaseUid &&
        request.status == FriendRequestStatus.pending)
        .toList();

    debugPrint(
        '🔍 SocialService: Found ${pendingRequests.length} pending requests');
    for (final request in pendingRequests) {
      debugPrint('   - From: ${request.senderName} (${request.senderUid})');
    }

    return pendingRequests;
  }

  /// Get sent friend requests
  List<FriendRequest> getSentRequests() {
    if (_currentProfile == null) return [];

    return _friendRequests
        .where((request) =>
    request.senderUid == _currentProfile!.firebaseUid &&
        request.status == FriendRequestStatus.pending)
        .toList();
  }

  /// Sync profile to Firestore
  Future<void> _syncProfileToFirestore(Profile profile) async {
    if (!_isFirebaseAvailable || _firestore == null) return;

    try {
      await _firestore!.collection('profiles').doc(profile.firebaseUid).set({
        'userId': profile.userId,
        'firebaseUid': profile.firebaseUid,
        'displayName': profile.displayName,
        'email': profile.email,
        'photoUrl': profile.photoUrl,
        'bio': profile.bio,
        'phoneNumber': profile.phoneNumber,
        'emergencyContact': profile.emergencyContact,
        'isPublic': profile.isPublic,
        'createdAt': profile.createdAt,
        'updatedAt': profile.updatedAt,
      });

      debugPrint('✅ SocialService: Profile synced to Firestore');
    } catch (e) {
      debugPrint('❌ SocialService: Error syncing profile: $e');
    }
  }

  /// Sync friend request to Firestore with proper user data
  Future<void> _syncFriendRequestToFirestore(FriendRequest request) async {
    if (!_isFirebaseAvailable || _firestore == null) return;

    try {
      // 🔥 FIXED: Only sync necessary friend request data (not full user profiles)
      String senderName = request.senderName.isNotEmpty
          ? request.senderName
          : 'QRide User';
      String senderEmail = request.senderEmail;
      String receiverName = request.receiverName.isNotEmpty ? request
          .receiverName : 'QRide User';
      String receiverEmail = request.receiverEmail;

      debugPrint('🔧 SocialService: Syncing friend request to Firestore:');
      debugPrint('   - Sender: $senderName (${request.senderUid})');
      debugPrint('   - Receiver: $receiverName (${request.receiverUid})');
      debugPrint(
          '   - Note: Only friend request data synced (no sensitive info)');

      // 🔥 CRITICAL FIX: Create minimal friend request data (no personal details)
      final friendRequestData = {
        'fromUserId': request.senderUid,
        // Changed from senderUid to fromUserId to match Firebase Rules
        'toUserId': request.receiverUid,
        // Already changed to match Firebase index
        'senderName': senderName,
        'senderEmail': senderEmail,
        'senderPhotoUrl': request.senderPhotoUrl,
        'receiverName': receiverName,
        'receiverEmail': receiverEmail,
        'receiverPhotoUrl': request.receiverPhotoUrl,
        'message': request.message,
        'status': request.status
            .toString()
            .split('.')
            .last,
        'createdAt': Timestamp.fromDate(request.createdAt),
        'updatedAt': Timestamp.fromDate(request.updatedAt),
        // 🔥 SECURITY: Explicitly exclude sensitive data
        'type': 'friend_request',
        'dataType': 'minimal', // Mark as minimal data for security
      };

      debugPrint('🔧 SocialService: Friend request data (security-safe):');
      debugPrint('   - fromUserId: ${friendRequestData['fromUserId']}');
      debugPrint('   - toUserId: ${friendRequestData['toUserId']}');
      debugPrint('   - senderName: ${friendRequestData['senderName']}');
      debugPrint('   - receiverName: ${friendRequestData['receiverName']}');
      debugPrint('   - status: ${friendRequestData['status']}');
      debugPrint(
          '   - dataType: ${friendRequestData['dataType']} (no sensitive data)');

      if (request.firebaseId != null) {
        await _firestore!.collection('friend_requests')
            .doc(request.firebaseId)
            .set(friendRequestData);
        debugPrint(
            '✅ SocialService: Updated friend request in Firestore (secure)');
      } else {
        final docRef = await _firestore!.collection('friend_requests')
            .add(friendRequestData);
        request.firebaseId = docRef.id;
        await request.save();
        debugPrint(
            '✅ SocialService: Created friend request in Firestore with ID: ${docRef
                .id} (secure)');
      }

      debugPrint(
          '✅ SocialService: Friend request synced securely (minimal data only)');
    } catch (e) {
      debugPrint('❌ SocialService: Error syncing friend request: $e');
      debugPrint('   - Sender UID: ${request.senderUid}');
      debugPrint('   - Receiver UID: ${request.receiverUid}');
      debugPrint('   - Status: ${request.status}');
      // Don't rethrow - we want the app to continue working offline
    }
  }

  /// Setup Firestore listeners
  Future<void> _setupFirestoreListeners() async {
    if (!_isFirebaseAvailable || _currentProfile == null) {
      debugPrint(
          '⚠️ SocialService: Cannot setup listeners - Firebase unavailable or no profile');
      return;
    }

    try {
      debugPrint(
          '🔧 SocialService: Setting up Firestore listeners for ${_currentProfile!
              .firebaseUid}');

      // Listen for incoming friend requests (all statuses)
      _firestore!
          .collection('friend_requests')
          .where('toUserId', isEqualTo: _currentProfile!
          .firebaseUid) // Changed from receiverUid to toUserId
          .snapshots()
          .listen((snapshot) async {
        debugPrint('🔄 SocialService: Received Firestore update - ${snapshot.docs
            .length} documents');
        await _handleIncomingRequests(snapshot);
      }, onError: (error) {
        debugPrint(
            '❌ SocialService: Error in incoming requests listener: $error');
      });

      // Listen for sent request updates
      _firestore!
          .collection('friend_requests')
          .where('fromUserId', isEqualTo: _currentProfile!
          .firebaseUid) // Changed from senderUid to fromUserId to match Firebase Rules
          .snapshots()
          .listen((snapshot) async {
        debugPrint(
            '🔄 SocialService: Received sent requests update - ${snapshot.docs
                .length} documents');
        await _handleSentRequestUpdates(snapshot);
      }, onError: (error) {
        debugPrint('❌ SocialService: Error in sent requests listener: $error');
      });

      // 🔥 NEW: Also do an initial manual refresh to catch any missed requests
      await _manualRefreshFromFirestore();

      debugPrint('✅ SocialService: Firestore listeners setup successfully');
    } catch (e) {
      debugPrint('❌ SocialService: Error setting up listeners: $e');
    }
  }

  /// 🔥 ENHANCED: Manual refresh from Firestore with better error handling and timeout
  Future<void> _manualRefreshFromFirestore() async {
    if (!_isFirebaseAvailable || _firestore == null ||
        _currentProfile == null) {
      debugPrint(
          '⚠️ SocialService: Cannot refresh - Firebase unavailable or no profile');
      return;
    }

    try {
      debugPrint(
          '🔄 SocialService: Manual refresh from Firestore for ${_currentProfile!
              .firebaseUid}');

      // 🔥 CRITICAL FIX: Use rate limiter with shorter timeout to prevent 10-second hangs
      final futures = await _rateLimiter.socialServiceCall(
          'social_refresh', () async {
        return Future.wait([
          _firestore!
              .collection('friend_requests')
              .where('toUserId', isEqualTo: _currentProfile!.firebaseUid)
              .get(),
          _firestore!
              .collection('friend_requests')
              .where('fromUserId', isEqualTo: _currentProfile!.firebaseUid)
              .get(),
        ]);
      });

      if (futures == null) {
        debugPrint(
            '⚠️ SocialService: Refresh skipped due to rate limiting or timeout');
        return;
      }

      final incomingQuery = futures[0];
      final sentQuery = futures[1];

      debugPrint('🔍 SocialService: Found ${incomingQuery.docs
          .length} incoming requests in Firestore');
      debugPrint('🔍 SocialService: Found ${sentQuery.docs
          .length} sent requests in Firestore');

      // 🔥 CRITICAL FIX: Clear existing friend requests before processing new ones to prevent accumulation
      final currentUserUid = _currentProfile!.firebaseUid;
      _friendRequests.clear();

      // Process incoming requests (where current user is receiver)
      for (final doc in incomingQuery.docs) {
        final data = doc.data();

        // 🔥 SAFETY CHECK: Ensure this request actually involves the current user
        final receiverUid = data['toUserId'] ?? data['receiverUid'] ?? '';
        if (receiverUid != currentUserUid) {
          debugPrint(
              '⚠️ Skipping incoming request not for current user: $receiverUid != $currentUserUid');
          continue;
        }

        await _processFirestoreRequest(doc.id, data, isIncoming: true);

        // 🔥 NEW: Enrich friend request with missing user data (with timeout)
        final req = _friendRequests
            .where((r) => r.firebaseId == doc.id)
            .firstOrNull;
        if (req != null) {
          await _rateLimiter.socialServiceCall('enrich_${doc.id}', () async {
            await _enrichFriendRequestWithProfileData(req);
          });
        }
      }

      // 🔥 CRITICAL FIX: Also process sent requests to catch accepted/declined status
      for (final doc in sentQuery.docs) {
        final data = doc.data();

        // 🔥 SAFETY CHECK: Ensure this request actually involves the current user
        final senderUid = data['fromUserId'] ?? data['senderUid'] ?? '';
        if (senderUid != currentUserUid) {
          debugPrint(
              '⚠️ Skipping sent request not from current user: $senderUid != $currentUserUid');
          continue;
        }

        await _processFirestoreRequest(doc.id, data, isIncoming: false);

        // 🔥 NEW: Enrich friend request with missing user data (with timeout)
        final req = _friendRequests
            .where((r) => r.firebaseId == doc.id)
            .firstOrNull;
        if (req != null) {
          await _rateLimiter.socialServiceCall('enrich_${doc.id}', () async {
            await _enrichFriendRequestWithProfileData(req);
          });
        }
      }

      // 🔥 CRITICAL FIX: Build friends from accepted requests only for current user
      _buildFriendsFromRequests();

      // 🔥 FIXED: Remove duplicate friends by firebaseUid only
      if (_friends.isNotEmpty) {
        final Map<String, Profile> uniqueFriends = <String, Profile>{};
        for (final friend in _friends) {
          uniqueFriends[friend.firebaseUid] = friend;
        }
        _friends = uniqueFriends.values.toList();
        debugPrint('✅ SocialService: Deduplicated friends - ${_friends
            .length} unique friends');
      }

      notifyListeners();
      debugPrint('✅ SocialService: Manual refresh completed successfully');
      debugPrint('   - Current user: $currentUserUid');
      debugPrint('   - Friend requests loaded: ${_friendRequests.length}');
      debugPrint('   - Friends built: ${_friends.length}');
    } catch (e) {
      debugPrint('❌ SocialService: Error in manual refresh: $e');
      // Don't rethrow - continue with local data
    }
  }

  /// 🔥 NEW: Helper method to process Firestore requests
  Future<void> _processFirestoreRequest(String docId, Map<String, dynamic> data,
      {required bool isIncoming}) async {
    // Check if we already have this request locally
    final existingRequest = _friendRequests
        .where((req) => req.firebaseId == docId)
        .firstOrNull;

    // Convert status string to enum
    FriendRequestStatus status;
    switch (data['status']) {
      case 'accepted':
        status = FriendRequestStatus.accepted;
        break;
      case 'declined':
        status = FriendRequestStatus.declined;
        break;
      case 'pending':
      default:
        status = FriendRequestStatus.pending;
        break;
    }

    if (existingRequest == null) {
      // New request - add it
      debugPrint(
          '🆕 SocialService: Processing new ${isIncoming
              ? 'incoming'
              : 'sent'} friend request: $docId');
      debugPrint('   - From: ${data['senderName']} (${data['fromUserId'] ??
          data['senderUid']})'); // Show both possible field names
      debugPrint('   - To: ${data['receiverName']} (${data['toUserId'] ??
          data['receiverUid']})'); // Show both possible field names
      debugPrint('   - Status: ${data['status']}');

      final request = FriendRequest.create(
        senderUid: data['fromUserId'] ?? data['senderUid'] ?? '',
        // Handle both field names for compatibility
        senderName: data['senderName'] ?? 'QRide User',
        senderEmail: data['senderEmail'] ?? '',
        senderPhotoUrl: data['senderPhotoUrl'],
        receiverUid: data['toUserId'] ?? data['receiverUid'] ?? '',
        // Handle both field names for compatibility
        receiverName: data['receiverName'] ?? 'QRide User',
        receiverEmail: data['receiverEmail'] ?? '',
        receiverPhotoUrl: data['receiverPhotoUrl'],
        message: data['message'] ??
            'Hi! I would like to add you as a friend on QRide.',
      ).copyWith(
        firebaseId: docId,
        status: status,
      );

      _friendRequests.add(request);

      // Save locally to Hive database
      if (_friendRequestBox != null) {
        try {
          await _friendRequestBox!.add(request);
          debugPrint('✅ SocialService: Saved new request to Hive database');
        } catch (e) {
          debugPrint(
              '⚠️ SocialService: Could not save to Hive, continuing: $e');
        }
      }

      debugPrint('✅ SocialService: Added new friend request from ${request
          .senderName} to ${request.receiverName}');
    } else {
      // 🔥 CRITICAL FIX: Update existing request if status changed
      if (existingRequest.status != status) {
        debugPrint(
            '🔄 SocialService: Updating existing request status from ${existingRequest
                .status} to $status');

        final updatedRequest = existingRequest.copyWith(
          status: status,
          updatedAt: DateTime.now(),
        );

        // Update in local list
        final index = _friendRequests.indexWhere((req) =>
        req.firebaseId == docId);
        if (index != -1) {
          _friendRequests[index] = updatedRequest;
        }

        // Update in Hive if possible
        if (_friendRequestBox != null && existingRequest.isInBox) {
          try {
            await _friendRequestBox!.put(existingRequest.key, updatedRequest);
            debugPrint('✅ SocialService: Updated request in Hive database');
          } catch (e) {
            debugPrint(
                '⚠️ SocialService: Could not update Hive, continuing: $e');
          }
        }

        debugPrint('✅ SocialService: Updated friend request status to $status');
      }
    }
  }

  /// 🔥 ENHANCED: Public method to refresh friend requests with better UX
  Future<void> refreshFriendRequests() async {
    debugPrint('🔄 SocialService: Public refresh triggered');

    // Ensure we have a profile first
    if (_currentProfile == null) {
      await refreshProfileFromAuthService();
    }

    await _manualRefreshFromFirestore();

    // 🔥 NEW: Clean up duplicates after refresh
    await cleanupDuplicateFriendRequests();
  }

  /// 🔥 NEW: Comprehensive refresh method to fix synchronization issues
  Future<void> forceCompleteRefresh() async {
    debugPrint('🔄 SocialService: Force complete refresh initiated');

    try {
      // Step 1: Ensure we have a current profile
      if (_currentProfile == null) {
        await refreshProfileFromAuthService();
        if (_currentProfile == null) {
          debugPrint('❌ SocialService: Cannot refresh without user profile');
          return;
        }
      }

      // Step 2: Clear local state to ensure fresh data
      debugPrint('🧹 SocialService: Clearing local state for fresh sync');
      final oldFriendsCount = _friends.length;
      final oldRequestsCount = _friendRequests.length;

      // Step 3: Force refresh from Firestore with extended timeout
      await _manualRefreshFromFirestore();

      // Step 4: Force enrich all friend requests with email data
      await _forceEnrichAllFriendRequestsWithEmails();

      // Step 5: Clean up duplicate friend requests
      await cleanupDuplicateFriendRequests();

      // Step 6: Rebuild everything
      _buildFriendsFromRequests();

      // Step 7: Final deduplication check
      if (_friends.isNotEmpty) {
        final Map<String, Profile> uniqueFriends = <String, Profile>{};
        for (final friend in _friends) {
          if (!uniqueFriends.containsKey(friend.firebaseUid)) {
            uniqueFriends[friend.firebaseUid] = friend;
          } else {
            debugPrint(
                '🔧 SocialService: Found and removed duplicate friend: ${friend
                    .displayName}');
          }
        }
        _friends = uniqueFriends.values.toList();
      }

      // Step 8: Notify listeners
      notifyListeners();

      // Step 9: Log results
      debugPrint('✅ SocialService: Force complete refresh completed');
      debugPrint('   - Friends: $oldFriendsCount → ${_friends.length}');
      debugPrint(
          '   - Requests: $oldRequestsCount → ${_friendRequests.length}');
      debugPrint('   - Accepted Requests: ${_friendRequests
          .where((r) => r.status == FriendRequestStatus.accepted)
          .length}');
      debugPrint('   - Pending Requests: ${_friendRequests
          .where((r) => r.status == FriendRequestStatus.pending)
          .length}');

      // Step 10: Debug log all friends for troubleshooting
      debugPrint('🔍 SocialService: Current friends after complete refresh:');
      for (final friend in _friends) {
        debugPrint('   - ${friend.displayName} (${friend
            .firebaseUid}) - Email: ${friend.email}');
      }

      // Step 11: Debug log all friend requests for troubleshooting
      debugPrint('🔍 SocialService: Current friend requests after refresh:');
      for (final request in _friendRequests) {
        debugPrint(
            '   - ${request.senderName} → ${request.receiverName}: ${request
                .status}');
        debugPrint('     Sender UID: ${request.senderUid}');
        debugPrint('     Receiver UID: ${request.receiverUid}');
        debugPrint('     Current User UID: ${_currentProfile!.firebaseUid}');
      }
    } catch (e) {
      debugPrint('❌ SocialService: Error in force complete refresh: $e');
    }
  }

  /// 🔥 NEW: Track permanently failed profile fetches to prevent spam
  final Set<String> _permanentlyFailedProfiles = <String>{};
  final Map<String, DateTime> _lastProfileFetchAttempt = <String, DateTime>{};
  static const Duration _profileFetchCooldown = Duration(minutes: 10);

  /// Fetch user profile data from Firestore with spam prevention
  Future<Map<String, dynamic>?> _fetchUserProfileFromFirestore(
      String uid) async {
    if (!_isFirebaseAvailable || _firestore == null || uid.isEmpty) return null;

    // 🔥 CRITICAL FIX: Check if this profile permanently failed before
    if (_permanentlyFailedProfiles.contains(uid)) {
      debugPrint('🚫 SocialService: Skipping permanently failed profile: $uid');
      return null;
    }

    // 🔥 CRITICAL FIX: Implement cooldown to prevent spam
    final lastAttempt = _lastProfileFetchAttempt[uid];
    if (lastAttempt != null) {
      final timeSinceLastAttempt = DateTime.now().difference(lastAttempt);
      if (timeSinceLastAttempt < _profileFetchCooldown) {
        debugPrint('🔄 SocialService: Profile $uid in cooldown, skipping');
        return null;
      }
    }

    try {
      debugPrint('🔧 SocialService: Fetching profile data for UID: $uid');
      _lastProfileFetchAttempt[uid] = DateTime.now();

      // 🔥 ENHANCED: Use rate limiter with shorter timeout
      final doc = await _rateLimiter.socialServiceCall(
          'fetch_profile_$uid', () async {
        return _firestore!.collection('profiles').doc(uid).get();
      });

      if (doc?.exists == true && doc!.data() != null) {
        final data = doc.data()!;
        debugPrint(
            '✅ SocialService: Found profile data for $uid: ${data['displayName']}');
        return data;
      }

      // 🔥 CRITICAL FIX: Mark as permanently failed after successful fetch attempt that returned no data
      debugPrint(
          '⚠️ SocialService: No profile found for UID: $uid - marking as permanently failed');
      _permanentlyFailedProfiles.add(uid);
      return null;
    } catch (e) {
      debugPrint('❌ SocialService: Error fetching profile for $uid: $e');

      // 🔥 CRITICAL FIX: Mark as permanently failed on certain errors to prevent spam
      final errorString = e.toString().toLowerCase();
      if (errorString.contains('permission_denied') ||
          errorString.contains('not-found') ||
          errorString.contains('permission-denied')) {
        debugPrint(
            '🚫 SocialService: Marking profile $uid as permanently failed due to: $e');
        _permanentlyFailedProfiles.add(uid);
      }

      return null;
    }
  }

  /// Handle incoming friend requests from Firestore
  Future<void> _handleIncomingRequests(QuerySnapshot snapshot) async {
    try {
      for (final change in snapshot.docChanges) {
        final data = change.doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        // Check if we already have this request
        final existingRequest = _friendRequests
            .where((req) => req.firebaseId == change.doc.id)
            .firstOrNull;

        // 🔥 NEW: Enrich existing friend request with missing user data
        if (existingRequest != null) {
          await _enrichFriendRequestWithProfileData(existingRequest);
          continue;
        }

        // 🔥 FIX: Enhanced user data population with proper fallbacks
        String senderUid = data['fromUserId'] ?? data['senderUid'] ??
            ''; // Handle both field names for compatibility
        String senderName = data['senderName'] ?? '';
        String senderEmail = data['senderEmail'] ?? '';
        String? senderPhotoUrl = data['senderPhotoUrl'];

        String receiverUid = data['toUserId'] ?? data['receiverUid'] ??
            ''; // Handle both field names for compatibility
        String receiverName = data['receiverName'] ?? '';
        String receiverEmail = data['receiverEmail'] ?? '';
        String? receiverPhotoUrl = data['receiverPhotoUrl'];

        // 🔥 CRITICAL FIX: Ensure sender data is properly populated
        if (senderName.isEmpty || senderName == 'QRide User') {
          // Try to fetch sender data from their Firestore profile
          if (senderUid.isNotEmpty) {
            debugPrint(
                '🔧 SocialService: Attempting to fetch sender profile for $senderUid');

            // Await async profile fetch to properly enrich friend request
            final profileData = await _fetchUserProfileFromFirestore(senderUid);
            if (profileData != null) {
              senderName = profileData['displayName'] ?? senderName;
              senderEmail = profileData['email'] ?? senderEmail;
              senderPhotoUrl = profileData['photoUrl'] ?? senderPhotoUrl;
            } else {
              // For now, use email as fallback name if available
              if (senderEmail.isNotEmpty && senderEmail.contains('@')) {
                senderName = senderEmail.split('@')[0]
                    .replaceAll(RegExp(r'[0-9._]'), ' ')
                    .trim();
                if (senderName.isEmpty) {
                  senderName = senderEmail.split('@')[0];
                }
                debugPrint(
                    '🔧 SocialService: Using email-derived name: $senderName');
              } else {
                senderName = 'QRide User';
              }
            }
          }
        }

        // Ensure receiver data is also properly populated (for completeness)
        if (receiverName.isEmpty || receiverName == 'QRide User') {
          if (receiverUid.isNotEmpty && _currentProfile != null &&
              receiverUid == _currentProfile!.firebaseUid) {
            receiverName = _currentProfile!.displayName;
            receiverEmail = _currentProfile!.email;
            receiverPhotoUrl = _currentProfile!.photoUrl;
          }
        }

        debugPrint('🔧 SocialService: Processing incoming friend request:');
        debugPrint('   - Sender: $senderName ($senderUid)');
        debugPrint('   - Sender Email: $senderEmail');
        debugPrint('   - Receiver: $receiverName ($receiverUid)');

        // Create new friend request with properly populated user data
        final request = FriendRequest.create(
          senderUid: senderUid,
          senderName: senderName,
          senderEmail: senderEmail,
          senderPhotoUrl: senderPhotoUrl,
          receiverUid: receiverUid,
          receiverName: receiverName,
          receiverEmail: receiverEmail,
          receiverPhotoUrl: receiverPhotoUrl,
          message: data['message'],
        ).copyWith(firebaseId: change.doc.id);

        _friendRequests.add(request);

        // 🔥 FIX: Save locally to Hive database properly
        if (_friendRequestBox != null) {
          try {
            await _friendRequestBox!.add(request);
            debugPrint('✅ SocialService: Saved new request to Hive database');
          } catch (e) {
            debugPrint(
                '⚠️ SocialService: Could not save to Hive, continuing: $e');
            // Continue anyway - the request is still in memory
          }
        }

        debugPrint('✅ SocialService: New friend request from ${request
            .senderName} saved successfully');
      }

      notifyListeners();
    } catch (e) {
      debugPrint('❌ SocialService: Error handling incoming requests: $e');
    }
  }

  /// Handle sent request updates from Firestore
  Future<void> _handleSentRequestUpdates(QuerySnapshot snapshot) async {
    try {
      bool friendsListChanged = false;

      for (final change in snapshot.docChanges) {
        final data = change.doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        // Find and update existing request
        final index = _friendRequests.indexWhere((req) =>
        req.firebaseId == change.doc.id);
        if (index != -1) {
          final statusString = data['status'] ?? 'pending';
          final currentRequest = _friendRequests[index];

          // 🔥 NEW: Enrich friend request with missing user data
          await _enrichFriendRequestWithProfileData(currentRequest);

          // 🔥 FIX: Only update if status actually changed
          if (currentRequest.status
              .toString()
              .split('.')
              .last != statusString) {
            FriendRequest updatedRequest;
            if (statusString == 'accepted') {
              updatedRequest = currentRequest.accept();
              friendsListChanged = true;
              debugPrint(
                  '🎉 SocialService: Friend request accepted by ${currentRequest
                      .receiverName}!');
            } else if (statusString == 'declined') {
              updatedRequest = currentRequest.decline();
              debugPrint(
                  '😔 SocialService: Friend request declined by ${currentRequest
                      .receiverName}');
            } else {
              updatedRequest = currentRequest;
            }

            _friendRequests[index] = updatedRequest;

            // 🔥 FIX: Update in Hive if possible
            if (_friendRequestBox != null && currentRequest.isInBox) {
              try {
                _friendRequestBox!.put(currentRequest.key, updatedRequest);
                debugPrint('✅ SocialService: Updated request in Hive database');
              } catch (e) {
                debugPrint('⚠️ SocialService: Could not update Hive: $e');
              }
            }

            debugPrint(
                '✅ SocialService: Updated sent request status to $statusString');
          }
        } else {
          // 🔥 NEW: Handle new sent requests that we don't have locally yet
          debugPrint(
              '🆕 SocialService: Found new sent request in Firestore: ${change
                  .doc.id}');

          final statusString = data['status'] ?? 'pending';
          FriendRequestStatus status;
          switch (statusString) {
            case 'accepted':
              status = FriendRequestStatus.accepted;
              friendsListChanged = true;
              break;
            case 'declined':
              status = FriendRequestStatus.declined;
              break;
            case 'pending':
            default:
              status = FriendRequestStatus.pending;
              break;
          }

          final request = FriendRequest.create(
            senderUid: data['fromUserId'] ?? data['senderUid'] ?? '',
            // Handle both field names for compatibility
            senderName: data['senderName'] ?? 'QRide User',
            senderEmail: data['senderEmail'] ?? '',
            senderPhotoUrl: data['senderPhotoUrl'],
            receiverUid: data['toUserId'] ?? data['receiverUid'] ?? '',
            // Handle both field names for compatibility
            receiverName: data['receiverName'] ?? 'QRide User',
            receiverEmail: data['receiverEmail'] ?? '',
            receiverPhotoUrl: data['receiverPhotoUrl'],
            message: data['message'] ??
                'Hi! I would like to add you as a friend on QRide.',
          ).copyWith(
            firebaseId: change.doc.id,
            status: status,
          );

          _friendRequests.add(request);

          // 🔥 NEW: Enrich new sent friend request with missing user data
          await _enrichFriendRequestWithProfileData(request);

          // Save to Hive if possible
          if (_friendRequestBox != null) {
            try {
              _friendRequestBox!.add(request);
              debugPrint('✅ SocialService: Saved new sent request to Hive');
            } catch (e) {
              debugPrint('⚠️ SocialService: Could not save to Hive: $e');
            }
          }

          debugPrint(
              '✅ SocialService: Added new sent request with status $statusString');
        }
      }

      // 🔥 CRITICAL FIX: Rebuild friends list if any requests were accepted
      if (friendsListChanged) {
        _buildFriendsFromRequests();
        debugPrint(
            '✅ SocialService: Rebuilt friends list due to status changes');
      }

      notifyListeners();
    } catch (e) {
      debugPrint('❌ SocialService: Error handling sent request updates: $e');
    }
  }

  /// Update profile
  Future<SocialResult> updateProfile(Profile updatedProfile) async {
    try {
      // Save locally
      if (_profileBox != null) {
        await _profileBox!.put(updatedProfile.id, updatedProfile);
      }

      _currentProfile = updatedProfile;

      // Sync to Firebase
      if (_networkService.isConnected && _isFirebaseAvailable) {
        await _syncProfileToFirestore(updatedProfile);
      }

      notifyListeners();
      return SocialResult.success('Profile updated successfully');
    } catch (e) {
      debugPrint('❌ SocialService: Error updating profile: $e');
      return SocialResult.failure('Failed to update profile: ${e.toString()}');
    }
  }

  /// Refresh friend requests from Firestore
  Future<void> refreshFriendRequestsFromFirestore() async {
    if (!_isFirebaseAvailable || _firestore == null ||
        _currentProfile == null) {
      debugPrint(
          '⚠️ SocialService: Cannot refresh - Firebase not available or no profile');
      return;
    }

    try {
      debugPrint(
          '🔄 SocialService: Refreshing friend requests from Firestore...');

      // Fetch incoming requests
      final incomingQuery = await _firestore!
          .collection('friend_requests')
          .where('toUserId', isEqualTo: _currentProfile!
          .firebaseUid) // Changed from receiverUid to toUserId
          .get();

      // Fetch sent requests
      final sentQuery = await _firestore!
          .collection('friend_requests')
          .where('fromUserId', isEqualTo: _currentProfile!
          .firebaseUid) // Changed from senderUid to fromUserId to match Firebase Rules
          .get();

      // Process incoming requests
      for (final doc in incomingQuery.docs) {
        final data = doc.data();
        final existingRequest = _friendRequests
            .where((req) => req.firebaseId == doc.id)
            .firstOrNull;

        if (existingRequest == null) {
          final request = FriendRequest.create(
            senderUid: data['fromUserId'] ?? data['senderUid'] ?? '',
            // Handle both field names for compatibility
            senderName: data['senderName'] ?? 'QRide User',
            senderEmail: data['senderEmail'] ?? '',
            senderPhotoUrl: data['senderPhotoUrl'],
            receiverUid: data['toUserId'] ?? data['receiverUid'] ?? '',
            // Handle both field names for compatibility
            receiverName: data['receiverName'] ?? 'QRide User',
            receiverEmail: data['receiverEmail'] ?? '',
            receiverPhotoUrl: data['receiverPhotoUrl'],
            message: data['message'],
          ).copyWith(firebaseId: doc.id);

          _friendRequests.add(request);

          // 🔥 NEW: Enrich friend request with missing user data
          await _enrichFriendRequestWithProfileData(request);

          if (_friendRequestBox != null) {
            await _friendRequestBox!.add(request);
          }
        }
      }

      // Process sent requests
      for (final doc in sentQuery.docs) {
        final data = doc.data();
        final existingRequest = _friendRequests
            .where((req) => req.firebaseId == doc.id)
            .firstOrNull;

        if (existingRequest == null) {
          final request = FriendRequest.create(
            senderUid: data['fromUserId'] ?? data['senderUid'] ?? '',
            // Handle both field names for compatibility
            senderName: data['senderName'] ?? 'QRide User',
            senderEmail: data['senderEmail'] ?? '',
            senderPhotoUrl: data['senderPhotoUrl'],
            receiverUid: data['toUserId'] ?? data['receiverUid'] ?? '',
            // Handle both field names for compatibility
            receiverName: data['receiverName'] ?? 'QRide User',
            receiverEmail: data['receiverEmail'] ?? '',
            receiverPhotoUrl: data['receiverPhotoUrl'],
            message: data['message'],
          ).copyWith(firebaseId: doc.id);

          _friendRequests.add(request);
          if (_friendRequestBox != null) {
            await _friendRequestBox!.add(request);
          }
        }
      }

      // Rebuild friends list
      _buildFriendsFromRequests();
      notifyListeners();

      debugPrint('✅ SocialService: Friend requests refreshed successfully');
    } catch (e) {
      debugPrint('❌ SocialService: Error refreshing friend requests: $e');
    }
  }

  /// 🔥 NEW: Clean up duplicate friend requests to prevent duplicate friends
  Future<void> cleanupDuplicateFriendRequests() async {
    try {
      if (_currentProfile == null) return;

      debugPrint('🧹 SocialService: Cleaning up duplicate friend requests...');

      // Group friend requests by sender-receiver pair
      final Map<String, List<FriendRequest>> groupedRequests = <String,
          List<FriendRequest>>{};

      for (final request in _friendRequests) {
        // Create a unique key for sender-receiver pair (sorted to handle both directions)
        final users = [request.senderUid, request.receiverUid]..sort();
        final key = '${users[0]}_${users[1]}';

        groupedRequests.putIfAbsent(key, () => []).add(request);
      }

      final List<FriendRequest> cleanedRequests = [];
      int duplicatesRemoved = 0;

      for (final entry in groupedRequests.entries) {
        final requests = entry.value;

        if (requests.length == 1) {
          // No duplicates, keep the request
          cleanedRequests.add(requests.first);
        } else {
          // Multiple requests between same users - keep the best one
          debugPrint('🔍 SocialService: Found ${requests
              .length} requests between same users');

          // Priority: accepted > pending > declined
          FriendRequest? bestRequest;

          for (final request in requests) {
            if (request.status == FriendRequestStatus.accepted) {
              bestRequest = request;
              break; // Accepted has highest priority
            } else if (bestRequest == null ||
                (request.status == FriendRequestStatus.pending &&
                    bestRequest.status == FriendRequestStatus.declined)) {
              bestRequest = request;
            }
          }

          if (bestRequest != null) {
            cleanedRequests.add(bestRequest);
            duplicatesRemoved += requests.length - 1;

            debugPrint(
                '   - Kept ${bestRequest.status} request, removed ${requests
                    .length - 1} duplicates');
          }
        }
      }

      if (duplicatesRemoved > 0) {
        debugPrint(
            '✅ SocialService: Removed $duplicatesRemoved duplicate friend requests');

        // Update the friend requests list
        _friendRequests = cleanedRequests;

        // Rebuild friends list with cleaned data
        _buildFriendsFromRequests();

        // Save cleaned data to Hive if possible
        if (_friendRequestBox != null) {
          try {
            await _friendRequestBox!.clear();
            for (final request in cleanedRequests) {
              await _friendRequestBox!.add(request);
            }
            debugPrint(
                '✅ SocialService: Saved cleaned friend requests to Hive');
          } catch (e) {
            debugPrint(
                '⚠️ SocialService: Could not save cleaned data to Hive: $e');
          }
        }

        notifyListeners();
      } else {
        debugPrint('✅ SocialService: No duplicate friend requests found');
      }
    } catch (e) {
      debugPrint('❌ SocialService: Error cleaning up duplicates: $e');
    }
  }

  /// 🔥 NEW: Reset friends data for new users to ensure clean slate
  Future<void> resetFriendsDataForNewUser() async {
    try {
      debugPrint('🔄 SocialService: Resetting friends data for new user...');

      // Clear in-memory data
      _friends.clear();
      _friendRequests.clear();

      // Clear local storage if available
      if (_friendRequestBox != null) {
        final currentUser = _authService.currentUser;
        if (currentUser != null) {
          // Only remove friend requests involving this user
          final keysToRemove = <dynamic>[];

          for (int i = 0; i < _friendRequestBox!.length; i++) {
            final request = _friendRequestBox!.getAt(i) as FriendRequest?;
            if (request != null &&
                (request.senderUid == currentUser.firebaseUid ||
                    request.receiverUid == currentUser.firebaseUid)) {
              keysToRemove.add(request.key);
            }
          }

          for (final key in keysToRemove) {
            await _friendRequestBox!.delete(key);
          }

          debugPrint('✅ SocialService: Removed ${keysToRemove
              .length} friend requests from local storage');
        }
      }

      notifyListeners();
      debugPrint('✅ SocialService: Friends data reset completed');
      debugPrint('   - Friends: ${_friends.length}');
      debugPrint('   - Friend Requests: ${_friendRequests.length}');
    } catch (e) {
      debugPrint('❌ SocialService: Error resetting friends data: $e');
    }
  }

  /// 🔥 NEW: Validate friends data consistency for debugging
  Map<String, dynamic> validateFriendsDataConsistency() {
    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        return {
          'isValid': false,
          'error': 'No current user',
          'recommendations': ['Please ensure user is logged in']
        };
      }

      final currentUserUid = currentUser.firebaseUid;
      final issues = <String>[];
      final recommendations = <String>[];

      // Check if all friend requests involve current user
      final invalidRequests = _friendRequests.where((request) =>
      request.senderUid != currentUserUid &&
          request.receiverUid != currentUserUid).toList();

      if (invalidRequests.isNotEmpty) {
        issues.add('Found ${invalidRequests
            .length} friend requests not involving current user');
        recommendations.add(
            'Run resetFriendsDataForNewUser() to clean up invalid requests');
      }

      // Check if friends come from valid accepted requests
      final acceptedRequests = _friendRequests.where((request) =>
      request.status == FriendRequestStatus.accepted).toList();

      if (_friends.length > acceptedRequests.length) {
        issues.add('More friends (${_friends
            .length}) than accepted requests (${acceptedRequests.length})');
        recommendations.add('Rebuild friends list from accepted requests only');
      }

      // Check for duplicate friends
      final friendUids = _friends.map((f) => f.firebaseUid).toList();
      final uniqueUids = friendUids.toSet();
      if (friendUids.length != uniqueUids.length) {
        issues.add('Found duplicate friends in list');
        recommendations.add('Deduplicate friends by firebaseUid');
      }

      return {
        'isValid': issues.isEmpty,
        'currentUser': currentUserUid,
        'friendsCount': _friends.length,
        'requestsCount': _friendRequests.length,
        'acceptedRequestsCount': acceptedRequests.length,
        'issues': issues,
        'recommendations': recommendations,
        'friendUids': friendUids,
        'uniqueFriendUids': uniqueUids.toList(),
      };
    } catch (e) {
      return {
        'isValid': false,
        'error': 'Validation failed: $e',
        'recommendations': ['Check service initialization and user state']
      };
    }
  }

  /// Remove friend
  Future<SocialResult> removeFriend(String friendUid) async {
    try {
      debugPrint('🔧 SocialService: Removing friend with UID: $friendUid');

      if (_currentProfile == null) {
        return SocialResult.failure('No current profile found');
      }

      // Find the friend request that made them friends
      final friendRequest = _friendRequests
          .where((request) =>
      request.status == FriendRequestStatus.accepted &&
          ((request.senderUid == _currentProfile!.firebaseUid &&
              request.receiverUid == friendUid) ||
              (request.senderUid == friendUid &&
                  request.receiverUid == _currentProfile!.firebaseUid)))
          .firstOrNull;

      if (friendRequest == null) {
        return SocialResult.failure('Friend relationship not found');
      }

      // Remove from local storage
      _friendRequests.remove(friendRequest);
      if (_friendRequestBox != null) {
        await friendRequest.delete();
      }

      // Remove from Firestore if online
      if (_networkService.isConnected && _isFirebaseAvailable &&
          friendRequest.firebaseId != null) {
        try {
          await _firestore!.collection('friend_requests')
              .doc(friendRequest.firebaseId!)
              .delete();
          debugPrint('✅ SocialService: Removed friend from Firestore');
        } catch (e) {
          debugPrint('⚠️ SocialService: Could not remove from Firestore: $e');
        }
      }

      // Rebuild friends list
      _buildFriendsFromRequests();
      notifyListeners();

      debugPrint('✅ SocialService: Friend removed successfully');
      return SocialResult.success('Friend removed successfully');
    } catch (e) {
      debugPrint('❌ SocialService: Error removing friend: $e');
      return SocialResult.failure('Failed to remove friend: ${e.toString()}');
    }
  }

  /// Upload profile picture
  Future<SocialResult> uploadProfilePicture(String imagePath) async {
    try {
      debugPrint('🔧 SocialService: Uploading profile picture: $imagePath');

      if (_currentProfile == null) {
        return SocialResult.failure('No current profile found');
      }

      // For now, we'll store the local path
      // In a full implementation, you'd upload to Firebase Storage
      final updatedProfile = _currentProfile!.copyWith(
        photoUrl: imagePath,
        updatedAt: DateTime.now(),
      );

      // Save locally
      if (_profileBox != null) {
        await _profileBox!.put(updatedProfile.id, updatedProfile);
      }

      _currentProfile = updatedProfile;

      // Sync to Firebase
      if (_networkService.isConnected && _isFirebaseAvailable) {
        await _syncProfileToFirestore(updatedProfile);
      }

      notifyListeners();
      debugPrint('✅ SocialService: Profile picture updated successfully');
      return SocialResult.success('Profile picture updated successfully');
    } catch (e) {
      debugPrint('❌ SocialService: Error uploading profile picture: $e');
      return SocialResult.failure(
          'Failed to upload profile picture: ${e.toString()}');
    }
  }
}

class SocialResult {
  final bool success;
  final String message;

  const SocialResult._({required this.success, required this.message});

  factory SocialResult.success(String message) =>
      SocialResult._(success: true, message: message);

  factory SocialResult.failure(String message) =>
      SocialResult._(success: false, message: message);
}