import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/profile.dart';
import '../models/friend_request.dart';
import 'network_service.dart';
import 'auth_service.dart';

/// 🔧 FIXED SocialService - Resolves friend request delivery bug
class SocialServiceFixed extends ChangeNotifier {
  static final SocialServiceFixed _instance = SocialServiceFixed._internal();

  factory SocialServiceFixed() => _instance;

  SocialServiceFixed._internal();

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

  /// Safe Firebase access
  FirebaseFirestore? get _firestore {
    try {
      return FirebaseFirestore.instance;
    } catch (e) {
      debugPrint('❌ Firebase not available: $e');
      return null;
    }
  }

  /// Initialize service
  Future<void> initialize() async {
    try {
      debugPrint('🔧 SocialServiceFixed: Initializing...');

      await _initializeHiveBoxes();
      await _loadLocalData();

      if (_networkService.isConnected && _firestore != null) {
        await _setupFirestoreListeners();
      }

      _isInitialized = true;
      debugPrint('✅ SocialServiceFixed: Initialized successfully');
    } catch (e) {
      debugPrint('❌ SocialServiceFixed: Error initializing: $e');
      rethrow;
    }
  }

  /// Initialize Hive boxes
  Future<void> _initializeHiveBoxes() async {
    try {
      _profileBox = await Hive.openBox<Profile>('profiles');
      _friendRequestBox = await Hive.openBox<FriendRequest>('friend_requests');
      debugPrint('✅ Hive boxes initialized');
    } catch (e) {
      debugPrint('❌ Error initializing Hive boxes: $e');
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

        // Build friends list
        _buildFriendsFromRequests();
      }

      debugPrint('✅ Local data loaded');
      debugPrint('   - Profile: ${_currentProfile?.displayName ?? 'None'}');
      debugPrint('   - Friend Requests: ${_friendRequests.length}');
      debugPrint('   - Friends: ${_friends.length}');
    } catch (e) {
      debugPrint('❌ Error loading local data: $e');
    }
  }

  /// Build friends list from accepted friend requests
  void _buildFriendsFromRequests() {
    if (_currentProfile == null) return;

    _friends = _friendRequests
        .where((request) => request.status == FriendRequestStatus.accepted)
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

    debugPrint('✅ Built ${_friends.length} friends from requests');
  }

  /// 🔥 FIXED: Send friend request with proper Firestore sync
  Future<SocialResult> sendFriendRequestToCentralized({
    required String targetUserUid,
    required String targetDisplayName,
    required String targetEmail,
    String? targetUsername,
    String? message,
  }) async {
    try {
      debugPrint('🔧 FIXED: Sending friend request to $targetDisplayName');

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

      // Validate sender data
      String senderName = _currentProfile!.displayName;
      String senderEmail = _currentProfile!.email;
      String senderUid = _currentProfile!.firebaseUid;

      // Enhance sender name if needed
      if (senderName.isEmpty || senderName.length < 2) {
        senderName = _validateUserName(senderName, senderEmail);
      }

      // Validate target data
      String validatedTargetName = _validateUserName(
          targetDisplayName, targetEmail);

      debugPrint('🔧 Friend request validation:');
      debugPrint('   - Sender: $senderName ($senderUid)');
      debugPrint('   - Target: $validatedTargetName ($targetUserUid)');

      // Create friend request
      final friendRequest = FriendRequest.create(
        senderUid: senderUid,
        senderName: senderName,
        senderEmail: senderEmail,
        senderPhotoUrl: _currentProfile!.photoUrl,
        receiverUid: targetUserUid,
        receiverName: validatedTargetName,
        receiverEmail: targetEmail,
        message: message ??
            'Hi $validatedTargetName! I would like to add you as a friend on QRide.',
      );

      // Save locally first
      if (_friendRequestBox != null) {
        await _friendRequestBox!.add(friendRequest);
      }
      _friendRequests.add(friendRequest);

      // 🔥 CRITICAL FIX: Sync to Firebase with enhanced data structure
      if (_networkService.isConnected && _firestore != null) {
        final firebaseId = await _syncFriendRequestToFirestore(friendRequest);
        if (firebaseId != null) {
          // Update local request with Firebase ID
          friendRequest.firebaseId = firebaseId;
          await friendRequest.save();
          debugPrint('✅ Firebase ID saved locally: $firebaseId');
        }
      }

      notifyListeners();
      debugPrint('✅ Friend request sent successfully');
      return SocialResult.success(
          'Friend request sent to $validatedTargetName');
    } catch (e) {
      debugPrint('❌ Error sending friend request: $e');
      return SocialResult.failure(
          'Failed to send friend request: ${e.toString()}');
    }
  }

  /// 🔥 FIXED: Sync friend request to Firestore with proper data structure
  Future<String?> _syncFriendRequestToFirestore(FriendRequest request) async {
    if (_firestore == null) return null;

    try {
      // Validate all user data
      final senderName = _validateUserName(
          request.senderName, request.senderEmail);
      final receiverName = _validateUserName(
          request.receiverName, request.receiverEmail);

      debugPrint('🔧 Syncing to Firestore: $senderName → $receiverName');

      // 🔥 CRITICAL: Use comprehensive data structure with legacy compatibility
      final friendRequestData = {
        'id': request.id,

        // Primary field names (current format)
        'senderUid': request.senderUid,
        'receiverUid': request.receiverUid,
        'senderName': senderName,
        'senderEmail': request.senderEmail,
        'senderPhotoUrl': request.senderPhotoUrl,
        'receiverName': receiverName,
        'receiverEmail': request.receiverEmail,
        'receiverPhotoUrl': request.receiverPhotoUrl,

        // 🔥 LEGACY COMPATIBILITY: Add alternative field names
        'fromId': request.senderUid,
        'toId': request.receiverUid,
        'fromName': senderName,
        'toName': receiverName,
        'fromEmail': request.senderEmail,
        'toEmail': request.receiverEmail,

        'message': request.message ?? '',
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),

        // Metadata for debugging
        'platform': 'flutter',
        'version': '1.0',
        'app': 'QRide',
        'debugInfo': {
          'senderValid': senderName.isNotEmpty && senderName != 'QRide User',
          'receiverValid': receiverName.isNotEmpty &&
              receiverName != 'QRide User',
          'hasMessage': (request.message?.isNotEmpty ?? false),
          'syncedAt': DateTime.now().toIso8601String(),
        }
      };

      // Add to Firestore
      final docRef = await _firestore!.collection('friend_requests').add(
          friendRequestData);

      debugPrint('✅ Added to Firestore with ID: ${docRef.id}');

      // 🔥 VERIFICATION: Immediately check if document exists
      await Future.delayed(Duration(milliseconds: 500));
      final verification = await _firestore!.collection('friend_requests').doc(
          docRef.id).get();

      if (verification.exists) {
        final data = verification.data()!;
        debugPrint('✅ VERIFIED: Document exists with data:');
        debugPrint('   - senderUid: ${data['senderUid']}');
        debugPrint('   - receiverUid: ${data['receiverUid']}');
        debugPrint('   - status: ${data['status']}');
        debugPrint('   - Legacy toId: ${data['toId']}');
      } else {
        debugPrint('❌ ERROR: Document not found after creation!');
      }

      return docRef.id;
    } catch (e) {
      debugPrint('❌ Error syncing to Firestore: $e');
      rethrow;
    }
  }

  /// 🔥 FIXED: Setup Firestore listeners with multiple query formats
  Future<void> _setupFirestoreListeners() async {
    if (_firestore == null || _currentProfile == null) return;

    try {
      final currentUid = _currentProfile!.firebaseUid;
      debugPrint('🔧 Setting up Firestore listeners for UID: $currentUid');

      // 🔥 PRIMARY: Listen for incoming requests (receiverUid)
      _firestore!.collection('friend_requests')
          .where('receiverUid', isEqualTo: currentUid)
          .snapshots()
          .listen((snapshot) {
        debugPrint(
            '📨 Incoming requests (receiverUid): ${snapshot.docs.length}');
        _handleIncomingRequests(snapshot);
      }, onError: (error) {
        debugPrint('❌ Incoming requests listener error: $error');
      });

      // 🔥 LEGACY: Listen for incoming requests (toId - legacy format)
      _firestore!.collection('friend_requests')
          .where('toId', isEqualTo: currentUid)
          .snapshots()
          .listen((snapshot) {
        debugPrint('📨 Incoming requests (toId): ${snapshot.docs.length}');
        _handleIncomingRequests(snapshot);
      }, onError: (error) {
        debugPrint('❌ Legacy incoming requests listener error: $error');
      });

      // Listen for sent request updates
      _firestore!.collection('friend_requests')
          .where('senderUid', isEqualTo: currentUid)
          .snapshots()
          .listen((snapshot) {
        debugPrint('📤 Sent requests update: ${snapshot.docs.length}');
        _handleSentRequestUpdates(snapshot);
      }, onError: (error) {
        debugPrint('❌ Sent requests listener error: $error');
      });

      debugPrint('✅ All Firestore listeners active');
    } catch (e) {
      debugPrint('❌ Error setting up listeners: $e');
    }
  }

  /// Handle incoming friend requests from Firestore
  void _handleIncomingRequests(QuerySnapshot snapshot) {
    try {
      debugPrint('🔧 Processing ${snapshot.docs.length} incoming requests...');

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        // Check if we already have this request
        final existingRequest = _friendRequests
            .where((req) => req.firebaseId == doc.id)
            .firstOrNull;

        if (existingRequest != null) {
          debugPrint('⚠️ Request already exists locally: ${doc.id}');
          continue;
        }

        // Extract data with fallbacks
        String senderUid = data['senderUid'] ?? data['fromId'] ?? '';
        String senderName = data['senderName'] ?? data['fromName'] ?? '';
        String senderEmail = data['senderEmail'] ?? data['fromEmail'] ?? '';
        String receiverUid = data['receiverUid'] ?? data['toId'] ?? '';
        String receiverName = data['receiverName'] ?? data['toName'] ?? '';
        String receiverEmail = data['receiverEmail'] ?? data['toEmail'] ?? '';

        // Validate data
        if (senderUid.isEmpty || receiverUid.isEmpty) {
          debugPrint('⚠️ Invalid request data - missing UIDs');
          continue;
        }

        // Validate names
        senderName = _validateUserName(senderName, senderEmail);
        receiverName = _validateUserName(receiverName, receiverEmail);

        debugPrint('✅ Processing valid request:');
        debugPrint('   - From: $senderName ($senderUid)');
        debugPrint('   - To: $receiverName ($receiverUid)');

        // Create friend request
        final request = FriendRequest.create(
          senderUid: senderUid,
          senderName: senderName,
          senderEmail: senderEmail,
          senderPhotoUrl: data['senderPhotoUrl'],
          receiverUid: receiverUid,
          receiverName: receiverName,
          receiverEmail: receiverEmail,
          receiverPhotoUrl: data['receiverPhotoUrl'],
          message: data['message'],
        ).copyWith(firebaseId: doc.id);

        // Add to local storage
        _friendRequests.add(request);
        if (_friendRequestBox != null) {
          _friendRequestBox!.add(request);
        }

        debugPrint('✅ Added friend request from ${request.senderName}');
      }

      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error handling incoming requests: $e');
    }
  }

  /// Handle sent request updates
  void _handleSentRequestUpdates(QuerySnapshot snapshot) {
    try {
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        final index = _friendRequests.indexWhere((req) =>
        req.firebaseId == doc.id);
        if (index == -1) continue;

        final statusString = data['status'] ?? 'pending';
        final currentRequest = _friendRequests[index];

        FriendRequest updatedRequest;
        if (statusString == 'accepted') {
          updatedRequest = currentRequest.accept();
          _buildFriendsFromRequests(); // Rebuild friends list
        } else if (statusString == 'declined') {
          updatedRequest = currentRequest.decline();
        } else {
          updatedRequest = currentRequest;
        }

        _friendRequests[index] = updatedRequest;
        debugPrint('✅ Updated request status: $statusString');
      }

      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error handling sent request updates: $e');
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

    debugPrint('🔍 Found ${pendingRequests.length} pending requests');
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

  /// Accept friend request
  Future<SocialResult> acceptFriendRequest(String requestId) async {
    try {
      final request = _friendRequests
          .where((r) => r.id == requestId)
          .firstOrNull;
      if (request == null) {
        return SocialResult.failure('Friend request not found');
      }

      final acceptedRequest = request.accept();
      await acceptedRequest.save();

      final index = _friendRequests.indexWhere((r) => r.id == requestId);
      if (index != -1) {
        _friendRequests[index] = acceptedRequest;
      }

      _buildFriendsFromRequests();

      // Update in Firestore
      if (_firestore != null && acceptedRequest.firebaseId != null) {
        await _firestore!.collection('friend_requests')
            .doc(acceptedRequest.firebaseId)
            .update(
            {'status': 'accepted', 'updatedAt': FieldValue.serverTimestamp()});
      }

      notifyListeners();
      return SocialResult.success('Friend request accepted successfully');
    } catch (e) {
      debugPrint('❌ Error accepting friend request: $e');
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

      final index = _friendRequests.indexWhere((r) => r.id == requestId);
      if (index != -1) {
        _friendRequests[index] = declinedRequest;
      }

      // Update in Firestore
      if (_firestore != null && declinedRequest.firebaseId != null) {
        await _firestore!.collection('friend_requests')
            .doc(declinedRequest.firebaseId)
            .update(
            {'status': 'declined', 'updatedAt': FieldValue.serverTimestamp()});
      }

      notifyListeners();
      return SocialResult.success('Friend request declined');
    } catch (e) {
      debugPrint('❌ Error declining friend request: $e');
      return SocialResult.failure(
          'Failed to decline friend request: ${e.toString()}');
    }
  }

  /// Refresh friend requests from Firestore
  Future<void> refreshFriendRequestsFromFirestore() async {
    if (_firestore == null || _currentProfile == null) return;

    try {
      debugPrint('🔄 Refreshing friend requests from Firestore...');

      final currentUid = _currentProfile!.firebaseUid;

      // Fetch incoming requests (both formats)
      final incomingQuery1 = await _firestore!.collection('friend_requests')
          .where('receiverUid', isEqualTo: currentUid)
          .get();

      final incomingQuery2 = await _firestore!.collection('friend_requests')
          .where('toId', isEqualTo: currentUid)
          .get();

      // Fetch sent requests
      final sentQuery = await _firestore!.collection('friend_requests')
          .where('senderUid', isEqualTo: currentUid)
          .get();

      debugPrint('📊 Firestore query results:');
      debugPrint('   - Incoming (receiverUid): ${incomingQuery1.docs.length}');
      debugPrint('   - Incoming (toId): ${incomingQuery2.docs.length}');
      debugPrint('   - Sent: ${sentQuery.docs.length}');

      // Process all documents
      final allDocs = [
        ...incomingQuery1.docs,
        ...incomingQuery2.docs,
        ...sentQuery.docs
      ];

      for (final doc in allDocs) {
        final data = doc.data();
        final existingRequest = _friendRequests
            .where((req) => req.firebaseId == doc.id)
            .firstOrNull;

        if (existingRequest == null) {
          // Create new request
          final request = FriendRequest.create(
            senderUid: data['senderUid'] ?? data['fromId'] ?? '',
            senderName: _validateUserName(
                data['senderName'] ?? data['fromName'] ?? '',
                data['senderEmail'] ?? ''),
            senderEmail: data['senderEmail'] ?? data['fromEmail'] ?? '',
            senderPhotoUrl: data['senderPhotoUrl'],
            receiverUid: data['receiverUid'] ?? data['toId'] ?? '',
            receiverName: _validateUserName(
                data['receiverName'] ?? data['toName'] ?? '',
                data['receiverEmail'] ?? ''),
            receiverEmail: data['receiverEmail'] ?? data['toEmail'] ?? '',
            receiverPhotoUrl: data['receiverPhotoUrl'],
            message: data['message'],
          ).copyWith(firebaseId: doc.id);

          _friendRequests.add(request);
          if (_friendRequestBox != null) {
            await _friendRequestBox!.add(request);
          }

          debugPrint(
              '✅ Added new request from Firestore: ${request.senderName}');
        }
      }

      _buildFriendsFromRequests();
      notifyListeners();

      debugPrint(
          '✅ Friend requests refreshed - Total: ${_friendRequests.length}');
    } catch (e) {
      debugPrint('❌ Error refreshing friend requests: $e');
    }
  }

  /// Validate and clean user name
  String _validateUserName(String name, String email) {
    if (name.isEmpty || name.length < 2 || name == 'QRide User' ||
        name == 'null') {
      if (email.isNotEmpty && email.contains('@')) {
        final emailName = email.split('@')[0]
            .replaceAll(RegExp(r'[0-9._]'), ' ')
            .trim();
        if (emailName.isNotEmpty && emailName.length > 2) {
          return emailName.split(' ').map((word) =>
          word.isNotEmpty
              ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}'
              : ''
          ).join(' ').trim();
        }
        return email.split('@')[0];
      }
      return 'QRide User';
    }
    return name;
  }

  /// Create profile method (simplified for testing)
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

      if (_profileBox != null) {
        await _profileBox!.put(profile.id, profile);
      }

      _currentProfile = profile;
      notifyListeners();

      return SocialResult.success('Profile created successfully');
    } catch (e) {
      debugPrint('❌ Error creating profile: $e');
      return SocialResult.failure('Failed to create profile: ${e.toString()}');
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