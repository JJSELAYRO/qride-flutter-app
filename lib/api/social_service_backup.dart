import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import '../models/profile.dart';
import '../models/friend_request.dart';
import 'network_service.dart';
import 'auth_service.dart';

class SocialService extends ChangeNotifier {
  static final SocialService _instance = SocialService._internal();
  factory SocialService() => _instance;
  SocialService._internal();

  final NetworkService _networkService = NetworkService();
  final AuthService _authService = AuthService();

  Box<Profile>? _profileBox;
  Box<FriendRequest>? _friendRequestBox;

  Profile? _currentProfile;
  List<FriendRequest> _friendRequests = [];
  List<Profile> _friends = [];
  bool _isInitialized = false;

  // Getters
  Profile? get currentProfile => _currentProfile;
  List<FriendRequest> get friendRequests => _friendRequests;
  List<Profile> get friends => _friends;
  bool get isInitialized => _isInitialized;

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

      if (_networkService.isConnected && _isFirebaseAvailable) {
        await _setupFirestoreListeners();
      }

      _isInitialized = true;
      debugPrint('✅ SocialService: Initialized successfully');
    } catch (e) {
      debugPrint('❌ SocialService: Error initializing: $e');
      rethrow;
    }
  }

  /// Initialize Hive boxes
  Future<void> _initializeHiveBoxes() async {
    try {
      _profileBox = await Hive.openBox<Profile>('profiles');
      _friendRequestBox = await Hive.openBox<FriendRequest>('friend_requests');
      debugPrint('✅ SocialService: Hive boxes initialized');
    } catch (e) {
      debugPrint('❌ SocialService: Error initializing Hive boxes: $e');
      rethrow;
    }
  }

  /// Load local data
  Future<void> _loadLocalData() async {
    try {
      final currentUser = _authService.currentUser;
      if (currentUser != null) {
        // Load profile
        _currentProfile = _profileBox?.values
            .where((profile) => profile.firebaseUid == currentUser.firebaseUid)
            .firstOrNull;

        // Load friend requests
        _friendRequests = _friendRequestBox?.values.toList() ?? [];

        // Build friends list from accepted requests
        _buildFriendsFromRequests();
      }

      debugPrint('✅ SocialService: Local data loaded');
      debugPrint('   - Profile: ${_currentProfile?.displayName ?? 'None'}');
      debugPrint('   - Friend Requests: ${_friendRequests.length}');
      debugPrint('   - Friends: ${_friends.length}');
    } catch (e) {
      debugPrint('❌ SocialService: Error loading local data: $e');
    }
  }

  /// Build friends list from accepted friend requests
  void _buildFriendsFromRequests() {
    if (_currentProfile == null) return;

    // 🔥 CRITICAL FIX: Only include friend requests where current user is involved
    _friends = _friendRequests
        .where((request) =>
    request.status == FriendRequestStatus.accepted &&
        (request.senderUid == _currentProfile!.firebaseUid ||
            request.receiverUid == _currentProfile!.firebaseUid))
        .map((request) {
      final isCurrentUserSender = request.senderUid ==
          _currentProfile!.firebaseUid;

      return Profile(
        id: isCurrentUserSender ? request.receiverUid : request.senderUid,
        userId: isCurrentUserSender ? request.receiverUid : request.senderUid,
        firebaseUid: isCurrentUserSender ? request.receiverUid : request
            .senderUid,
        displayName: isCurrentUserSender ? request.receiverName : request
            .senderName,
        email: isCurrentUserSender ? request.receiverEmail : request
            .senderEmail,
        photoUrl: isCurrentUserSender ? request.receiverPhotoUrl : request
            .senderPhotoUrl,
        qrCodeData: '',
        createdAt: request.createdAt,
        updatedAt: request.updatedAt,
      );
    }).toList();

    debugPrint(
        '✅ SocialService: Built ${_friends.length} friends from requests');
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
        return SocialResult.failure('Please create your profile first');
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
          return SocialResult.failure('Already friends');
        } else if (existingRequest.status == FriendRequestStatus.pending) {
          return SocialResult.failure('Friend request already sent');
        }
      }

      // 🔥 ENHANCED: Ensure sender data is comprehensive and properly formatted
      String senderName = _currentProfile!.displayName;
      String senderEmail = _currentProfile!.email;
      String? senderPhotoUrl = _currentProfile!.photoUrl;
      String senderUid = _currentProfile!.firebaseUid;

      // Validate and enhance sender name
      if (senderName.isEmpty || senderName.length < 2) {
        // Try to get better name from email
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
        } else {
          senderName = 'QRide User';
        }

        // Update profile with better name
        try {
          final updatedProfile = _currentProfile!.copyWith(
              displayName: senderName);
          _currentProfile = updatedProfile;
          if (_profileBox != null) {
            await _profileBox!.put(updatedProfile.id, updatedProfile);
          }
          debugPrint(
              '🔧 SocialService: Updated sender profile name to: $senderName');
        } catch (e) {
          debugPrint('⚠️ SocialService: Could not update sender profile: $e');
        }
      }

      // Validate and enhance target user data
      String validatedTargetName = targetDisplayName;
      String validatedTargetEmail = targetEmail;

      if (validatedTargetName.isEmpty || validatedTargetName.length < 2) {
        if (validatedTargetEmail.isNotEmpty &&
            validatedTargetEmail.contains('@')) {
          String emailName = validatedTargetEmail.split('@')[0];
          emailName = emailName.replaceAll(RegExp(r'[0-9._]'), ' ').trim();
          if (emailName.isNotEmpty && emailName.length > 2) {
            validatedTargetName = emailName.split(' ').map((word) =>
            word.isNotEmpty ? '${word[0].toUpperCase()}${word
                .substring(1)
                .toLowerCase()}' : ''
            ).join(' ').trim();
          }
          if (validatedTargetName.isEmpty) {
            validatedTargetName = validatedTargetEmail.split('@')[0];
          }
        } else {
          validatedTargetName = 'QRide User';
        }
      }

      debugPrint('🔧 SocialService: Friend request data validation:');
      debugPrint('   - Sender: $senderName ($senderUid)');
      debugPrint('   - Sender Email: $senderEmail');
      debugPrint('   - Target: $validatedTargetName ($targetUserUid)');
      debugPrint('   - Target Email: $validatedTargetEmail');

      // Create friend request with comprehensive user data
      final friendRequest = FriendRequest.create(
        senderUid: senderUid,
        senderName: senderName,
        senderEmail: senderEmail,
        senderPhotoUrl: senderPhotoUrl,
        receiverUid: targetUserUid,
        receiverName: validatedTargetName,
        receiverEmail: validatedTargetEmail,
        message: message ??
            'Hi $validatedTargetName! I would like to add you as a friend on QRide.',
      );

      // Save locally
      if (_friendRequestBox != null) {
        await _friendRequestBox!.add(friendRequest);
      }
      _friendRequests.add(friendRequest);

      // Sync to Firebase with enhanced data
      if (_networkService.isConnected && _isFirebaseAvailable) {
        await _syncFriendRequestToFirestore(friendRequest);
      }

      notifyListeners();
      debugPrint('✅ SocialService: Friend request sent successfully');
      return SocialResult.success(
          'Friend request sent to $validatedTargetName');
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

      // Update request status
      final acceptedRequest = request.accept();
      await acceptedRequest.save();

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

      final declinedRequest = request.decline();
      await declinedRequest.save();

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
      // 🔥 ENHANCED: Validate and ensure all user data is properly formatted before syncing
      String senderName = request.senderName;
      String senderEmail = request.senderEmail;
      String receiverName = request.receiverName;
      String receiverEmail = request.receiverEmail;

      // Validate sender data
      if (senderName.isEmpty || senderName == 'QRide User') {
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

      // Validate receiver data
      if (receiverName.isEmpty || receiverName == 'QRide User') {
        if (receiverEmail.isNotEmpty && receiverEmail.contains('@')) {
          String emailName = receiverEmail.split('@')[0];
          emailName = emailName.replaceAll(RegExp(r'[0-9._]'), ' ').trim();
          if (emailName.isNotEmpty && emailName.length > 2) {
            receiverName = emailName.split(' ').map((word) =>
            word.isNotEmpty ? '${word[0].toUpperCase()}${word
                .substring(1)
                .toLowerCase()}' : ''
            ).join(' ').trim();
          }
          if (receiverName.isEmpty) {
            receiverName = receiverEmail.split('@')[0];
          }
        }
        if (receiverName.isEmpty) {
          receiverName = 'QRide User';
        }
      }

      debugPrint('🔧 SocialService: Syncing friend request to Firestore:');
      debugPrint('   - Sender: $senderName (${request.senderUid})');
      debugPrint('   - Receiver: $receiverName (${request.receiverUid})');

      final friendRequestData = {
        'senderUid': request.senderUid,
        'receiverUid': request.receiverUid,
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
        'app': 'QRide',
        // 🔥 NEW: Add metadata for better debugging and tracking
        'platform': 'flutter',
        'version': '1.0',
        'syncedAt': Timestamp.now(),
      };

      if (request.firebaseId != null) {
        await _firestore!.collection('friend_requests')
            .doc(request.firebaseId)
            .set(friendRequestData);
        debugPrint(
            '✅ SocialService: Updated existing friend request in Firestore');
      } else {
        final docRef = await _firestore!.collection('friend_requests')
            .add(friendRequestData);
        request.firebaseId = docRef.id;
        await request.save();
        debugPrint(
            '✅ SocialService: Created new friend request in Firestore with ID: ${docRef
                .id}');
      }

      debugPrint(
          '✅ SocialService: Friend request synced to Firestore successfully');
    } catch (e) {
      debugPrint('❌ SocialService: Error syncing friend request: $e');
      debugPrint('   - Sender UID: ${request.senderUid}');
      debugPrint('   - Receiver UID: ${request.receiverUid}');
      debugPrint('   - Status: ${request.status}');
    }
  }

  /// Setup Firestore listeners
  Future<void> _setupFirestoreListeners() async {
    if (!_isFirebaseAvailable || _currentProfile == null) return;

    try {
      // Listen for incoming friend requests
      _firestore!
          .collection('friend_requests')
          .where('receiverUid', isEqualTo: _currentProfile!.firebaseUid)
          .where('status', isEqualTo: 'pending')
          .snapshots()
          .listen(_handleIncomingRequests);

      // Listen for sent request updates
      _firestore!
          .collection('friend_requests')
          .where('senderUid', isEqualTo: _currentProfile!.firebaseUid)
          .snapshots()
          .listen(_handleSentRequestUpdates);

      debugPrint('✅ SocialService: Firestore listeners setup');
    } catch (e) {
      debugPrint('❌ SocialService: Error setting up listeners: $e');
    }
  }

  /// Fetch user profile data from Firestore
  Future<Map<String, dynamic>?> _fetchUserProfileFromFirestore(
      String uid) async {
    if (!_isFirebaseAvailable || _firestore == null || uid.isEmpty) return null;

    try {
      debugPrint('🔧 SocialService: Fetching profile data for UID: $uid');

      final doc = await _firestore!.collection('profiles').doc(uid).get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        debugPrint(
            '✅ SocialService: Found profile data for $uid: ${data['displayName']}');
        return data;
      }

      debugPrint('⚠️ SocialService: No profile found for UID: $uid');
      return null;
    } catch (e) {
      debugPrint('❌ SocialService: Error fetching profile for $uid: $e');
      return null;
    }
  }

  /// Handle incoming friend requests from Firestore
  void _handleIncomingRequests(QuerySnapshot snapshot) {
    try {
      for (final change in snapshot.docChanges) {
        final data = change.doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        // Check if we already have this request
        final existingRequest = _friendRequests
            .where((req) => req.firebaseId == change.doc.id)
            .firstOrNull;

        if (existingRequest != null) continue;

        // 🔥 FIX: Enhanced user data population with proper fallbacks
        String senderUid = data['senderUid'] ?? '';
        String senderName = data['senderName'] ?? '';
        String senderEmail = data['senderEmail'] ?? '';
        String? senderPhotoUrl = data['senderPhotoUrl'];

        String receiverUid = data['receiverUid'] ?? '';
        String receiverName = data['receiverName'] ?? '';
        String receiverEmail = data['receiverEmail'] ?? '';
        String? receiverPhotoUrl = data['receiverPhotoUrl'];

        // 🔥 CRITICAL FIX: Ensure sender data is properly populated
        if (senderName.isEmpty || senderName == 'QRide User') {
          // Try to fetch sender data from their Firestore profile
          if (senderUid.isNotEmpty) {
            debugPrint(
                '🔧 SocialService: Attempting to fetch sender profile for $senderUid');

            // Schedule async profile fetch (don't block the UI)
            _fetchUserProfileFromFirestore(senderUid).then((profileData) {
              if (profileData != null) {
                // Update the friend request with fetched data
                final requestIndex = _friendRequests.indexWhere((req) =>
                req.firebaseId == change.doc.id);

                if (requestIndex != -1) {
                  final currentRequest = _friendRequests[requestIndex];
                  final updatedRequest = currentRequest.copyWith(
                    senderName: profileData['displayName'] ??
                        currentRequest.senderName,
                    senderEmail: profileData['email'] ??
                        currentRequest.senderEmail,
                    senderPhotoUrl: profileData['photoUrl'] ??
                        currentRequest.senderPhotoUrl,
                  );

                  _friendRequests[requestIndex] = updatedRequest;
                  notifyListeners();

                  debugPrint(
                      '✅ SocialService: Updated friend request with fetched profile data: ${updatedRequest
                          .senderName}');
                }
              }
            }).catchError((e) {
              debugPrint(
                  '⚠️ SocialService: Could not fetch sender profile: $e');
            });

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

        // Save locally
        if (_friendRequestBox != null) {
          _friendRequestBox!.add(request);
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
  void _handleSentRequestUpdates(QuerySnapshot snapshot) {
    try {
      for (final change in snapshot.docChanges) {
        final data = change.doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        // Find and update existing request
        final index = _friendRequests.indexWhere((req) =>
        req.firebaseId == change.doc.id);
        if (index != -1) {
          final statusString = data['status'] ?? 'pending';
          final currentRequest = _friendRequests[index];

          FriendRequest updatedRequest;
          if (statusString == 'accepted') {
            updatedRequest = currentRequest.accept();
          } else if (statusString == 'declined') {
            updatedRequest = currentRequest.decline();
          } else {
            updatedRequest = currentRequest;
          }

          _friendRequests[index] = updatedRequest;

          // Rebuild friends list if status changed to accepted
          if (statusString == 'accepted') {
            _buildFriendsFromRequests();
          }

          debugPrint(
              '✅ SocialService: Updated request status to $statusString');
        }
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
          .where('receiverUid', isEqualTo: _currentProfile!.firebaseUid)
          .get();

      // Fetch sent requests
      final sentQuery = await _firestore!
          .collection('friend_requests')
          .where('senderUid', isEqualTo: _currentProfile!.firebaseUid)
          .get();

      // Process incoming requests
      for (final doc in incomingQuery.docs) {
        final data = doc.data();
        final existingRequest = _friendRequests
            .where((req) => req.firebaseId == doc.id)
            .firstOrNull;

        if (existingRequest == null) {
          final request = FriendRequest.create(
            senderUid: data['senderUid'] ?? '',
            senderName: data['senderName'] ?? 'QRide User',
            senderEmail: data['senderEmail'] ?? '',
            senderPhotoUrl: data['senderPhotoUrl'],
            receiverUid: data['receiverUid'] ?? '',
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

      // Process sent requests
      for (final doc in sentQuery.docs) {
        final data = doc.data();
        final existingRequest = _friendRequests
            .where((req) => req.firebaseId == doc.id)
            .firstOrNull;

        if (existingRequest == null) {
          final request = FriendRequest.create(
            senderUid: data['senderUid'] ?? '',
            senderName: data['senderName'] ?? 'QRide User',
            senderEmail: data['senderEmail'] ?? '',
            senderPhotoUrl: data['senderPhotoUrl'],
            receiverUid: data['receiverUid'] ?? '',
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

  /// 🔥 NEW: Clean up invalid friend requests that don't involve current user
  Future<void> cleanupInvalidFriendRequests() async {
    if (_currentProfile == null) {
      debugPrint('⚠️ SocialService: No current profile - cannot cleanup');
      return;
    }

    try {
      debugPrint('🧹 SocialService: Cleaning up invalid friend requests...');

      final currentUserUid = _currentProfile!.firebaseUid;
      final originalCount = _friendRequests.length;

      // Find requests that don't involve current user
      final invalidRequests = _friendRequests.where((request) =>
      request.senderUid != currentUserUid &&
          request.receiverUid != currentUserUid).toList();

      debugPrint('🔍 Found ${invalidRequests.length} invalid friend requests');

      // Remove invalid requests from memory
      _friendRequests.removeWhere((request) =>
      request.senderUid != currentUserUid &&
          request.receiverUid != currentUserUid);

      // Remove from Hive storage
      if (_friendRequestBox != null && invalidRequests.isNotEmpty) {
        for (final invalidRequest in invalidRequests) {
          try {
            if (invalidRequest.isInBox) {
              await invalidRequest.delete();
            }
          } catch (e) {
            debugPrint('⚠️ Could not delete invalid request: $e');
          }
        }
      }

      // Rebuild friends list with only valid requests
      _buildFriendsFromRequests();

      final finalCount = _friendRequests.length;
      debugPrint(
          '✅ Cleanup complete: $originalCount → $finalCount requests');
      debugPrint('🗑️ Removed ${originalCount - finalCount} invalid requests');
      debugPrint('👥 Friends list now has ${_friends.length} friends');

      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error cleaning up invalid friend requests: $e');
    }
  }

  /// 🔥 NEW: Clean up duplicate friend requests
  Future<void> cleanupDuplicateFriendRequests() async {
    if (_currentProfile == null) return;

    try {
      debugPrint('🧹 SocialService: Cleaning up duplicate friend requests...');

      final seenRequests = <String, FriendRequest>{};
      final duplicatesToRemove = <FriendRequest>[];

      for (final request in _friendRequests) {
        // Create unique key for this friendship pair
        final uids = [request.senderUid, request.receiverUid]..sort();
        final key = '${uids[0]}_${uids[1]}';

        if (seenRequests.containsKey(key)) {
          // Keep the more recent one or the accepted one
          final existing = seenRequests[key]!;
          if (request.status == FriendRequestStatus.accepted) {
            duplicatesToRemove.add(existing);
            seenRequests[key] = request;
          } else if (existing.status != FriendRequestStatus.accepted) {
            // Keep newer one if neither is accepted
            if (request.updatedAt.isAfter(existing.updatedAt)) {
              duplicatesToRemove.add(existing);
              seenRequests[key] = request;
            } else {
              duplicatesToRemove.add(request);
            }
          } else {
            duplicatesToRemove.add(request);
          }
        } else {
          seenRequests[key] = request;
        }
      }

      // Remove duplicates
      for (final duplicate in duplicatesToRemove) {
        _friendRequests.remove(duplicate);
        if (duplicate.isInBox) {
          await duplicate.delete();
        }
      }

      debugPrint('🗑️ Removed ${duplicatesToRemove.length} duplicate requests');
      _buildFriendsFromRequests();
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error cleaning up duplicates: $e');
    }
  }

  /// 🔥 NEW: Force complete refresh - clean and reload everything
  Future<void> forceCompleteRefresh() async {
    try {
      debugPrint('🔄 SocialService: Force complete refresh starting...');

      // Step 1: Clean up invalid friend requests
      await cleanupInvalidFriendRequests();

      // Step 2: Clean up duplicates
      await cleanupDuplicateFriendRequests();

      // Step 3: Refresh from Firebase if available
      if (_networkService.isConnected && _isFirebaseAvailable) {
        await refreshFriendRequestsFromFirestore();
      }

      // Step 4: Final cleanup and rebuild
      _buildFriendsFromRequests();
      notifyListeners();

      debugPrint('✅ Force complete refresh completed');
      debugPrint('📊 Final counts:');
      debugPrint('   - Friend requests: ${_friendRequests.length}');
      debugPrint('   - Friends: ${_friends.length}');

      // Log friends for verification
      if (_friends.isEmpty) {
        debugPrint('✅ No friends (correct for new user)');
      } else {
        debugPrint('👥 Current friends:');
        for (final friend in _friends) {
          debugPrint('   - ${friend.displayName} (${friend.firebaseUid})');
        }
      }
    } catch (e) {
      debugPrint('❌ Error in force complete refresh: $e');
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