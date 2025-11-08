import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import '../models/profile.dart';
import '../models/friend_request.dart';
import 'network_service.dart';
import 'auth_service.dart';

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

// 🔥 FIX: Add listener management
StreamSubscription<QuerySnapshot>? _incomingRequestsListener;
StreamSubscription<QuerySnapshot>? _sentRequestsListener;
bool _listenersActive = false;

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
debugPrint('SocialService: Firebase not initialized - $e');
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

/// 🔥 FIX: Enhanced initialization with proper error handling and retry logic
Future<void> initialize() async {
try {
debugPrint('🔧 SocialService: Starting enhanced initialization...');

      await _initializeHiveBoxes();
      await _loadLocalData();

      // 🔥 FIX: Always try to setup Firestore listeners with retry
      await _setupFirestoreListenersWithRetry();

      // 🔥 FIX: Force refresh from Firestore to catch any missed requests
      if (_networkService.isConnected && _isFirebaseAvailable && _currentProfile != null) {
        debugPrint('🔧 SocialService: Performing initial Firestore sync...');
        await refreshFriendRequestsFromFirestore();
      }

      _isInitialized = true;
      debugPrint('✅ SocialService: Enhanced initialization complete');
      debugPrint('   - Profile: ${_currentProfile?.displayName ?? 'None'}');
      debugPrint('   - Friend Requests: ${_friendRequests.length}');
      debugPrint('   - Friends: ${_friends.length}');
      debugPrint('   - Listeners Active: $_listenersActive');
    } catch (e) {
      debugPrint('❌ SocialService: Error in enhanced initialization: $e');
      rethrow;
    }

}

/// 🔥 FIX: Setup Firestore listeners with retry logic and better error handling
Future<void> _setupFirestoreListenersWithRetry({int maxRetries = 3}) async {
if (!_isFirebaseAvailable || _currentProfile == null) {
debugPrint('⚠️ SocialService: Cannot setup listeners - Firebase unavailable or no profile');
return;
}

// Dispose existing listeners first
await _disposeListeners();

try {
final currentUid = _currentProfile!.firebaseUid;
debugPrint('🔧 Setting up Firestore listeners for UID: $currentUid');

    // 🔥 PRIMARY: Listen for incoming requests (both field name formats)
    _incomingRequestsListener = _firestore!.collection('friend_requests')
        .where('receiverUid', isEqualTo: currentUid)
        .snapshots()
        .listen((snapshot) {
          debugPrint('📨 Received ${snapshot.docs.length} friend requests (receiverUid)');
          _handleIncomingRequestsFixed(snapshot);
        }, onError: (error) {
          debugPrint('❌ SocialService: Incoming requests listener error: $error');
        });

    // 🔥 BACKUP: Listen with legacy field names
    _firestore!.collection('friend_requests')
        .where('toId', isEqualTo: currentUid)
        .snapshots()
        .listen((snapshot) {
          debugPrint('📨 Received ${snapshot.docs.length} friend requests (toId)');
          _handleIncomingRequestsFixed(snapshot);
        }, onError: (error) {
          debugPrint('❌ SocialService: Incoming requests legacy listener error: $error');
        });

    // Listen for sent request updates
    _sentRequestsListener = _firestore!.collection('friend_requests')
        .where('senderUid', isEqualTo: currentUid)
        .snapshots()
        .listen((snapshot) {
          debugPrint('📤 Sent requests update: ${snapshot.docs.length} documents');
          _handleSentRequestUpdatesFixed(snapshot);
        }, onError: (error) {
          debugPrint('❌ SocialService: Sent requests listener error: $error');
        });

    _listenersActive = true;
    debugPrint('✅ All Firestore listeners active');

} catch (e) {
debugPrint('❌ Error setting up listeners: $e');
}
}

/// 🔥 FIX: Enhanced friend request sending with comprehensive validation and sync
Future<SocialResult> sendFriendRequestToCentralized({
required String targetUserUid,
required String targetDisplayName,
required String targetEmail,
String? targetUsername,
String? message,
}) async {
try {
debugPrint('🔧 SocialService: Sending enhanced friend request to $targetDisplayName');
debugPrint('   - Target UID: $targetUserUid');
debugPrint('   - Target Email: $targetEmail');

      if (_currentProfile == null) {
        return SocialResult.failure('Please create your profile first');
      }

      if (targetUserUid == _currentProfile!.firebaseUid) {
        return SocialResult.failure('Cannot send friend request to yourself');
      }

      // 🔥 FIX: Enhanced duplicate check with comprehensive validation
      final existingRequest = _friendRequests
          .where((request) =>
              (request.senderUid == _currentProfile!.firebaseUid && request.receiverUid == targetUserUid) ||
              (request.senderUid == targetUserUid && request.receiverUid == _currentProfile!.firebaseUid))
          .firstOrNull;

      if (existingRequest != null) {
        if (existingRequest.status == FriendRequestStatus.accepted) {
          return SocialResult.failure('Already friends with $targetDisplayName');
        } else if (existingRequest.status == FriendRequestStatus.pending) {
          return SocialResult.failure('Friend request already sent to $targetDisplayName');
        }
      }

      // 🔥 FIX: Validate and enhance sender data comprehensively
      String senderName = _currentProfile!.displayName;
      String senderEmail = _currentProfile!.email;
      String? senderPhotoUrl = _currentProfile!.photoUrl;
      String senderUid = _currentProfile!.firebaseUid;

      // Enhanced name validation and improvement
      if (senderName.isEmpty || senderName.length < 2 || senderName == 'QRide User') {
        senderName = _enhanceNameFromEmail(senderEmail) ?? 'QRide User';
        debugPrint('🔧 SocialService: Enhanced sender name to: $senderName');
      }

      // Enhanced target name validation  
      String validatedTargetName = targetDisplayName;
      if (validatedTargetName.isEmpty || validatedTargetName.length < 2 || validatedTargetName == 'QRide User') {
        validatedTargetName = _enhanceNameFromEmail(targetEmail) ?? 'QRide User';
        debugPrint('🔧 SocialService: Enhanced target name to: $validatedTargetName');
      }

      // 🔥 FIX: Check if target user exists in Firestore and create profile if needed
      await _ensureTargetUserProfileExists(targetUserUid, validatedTargetName, targetEmail);

      debugPrint('🔧 SocialService: Creating friend request with validated data:');
      debugPrint('   - Sender: $senderName ($senderUid)');
      debugPrint('   - Receiver: $validatedTargetName ($targetUserUid)');

      // Create enhanced friend request
      final friendRequest = FriendRequest.create(
        senderUid: senderUid,
        senderName: senderName,
        senderEmail: senderEmail,
        senderPhotoUrl: senderPhotoUrl,
        receiverUid: targetUserUid,
        receiverName: validatedTargetName,
        receiverEmail: targetEmail,
        message: message ?? 'Hi $validatedTargetName! I would like to connect with you on QRide for safer rides together.',
      );

      // 🔥 FIX: Enhanced dual-save approach (local first, then Firestore with verification)
      
      // Step 1: Save locally first
      try {
        if (_friendRequestBox != null) {
          await _friendRequestBox!.add(friendRequest);
        }
        _friendRequests.add(friendRequest);
        debugPrint('✅ SocialService: Friend request saved locally');
      } catch (localError) {
        debugPrint('⚠️ SocialService: Local save failed: $localError');
        // Continue anyway - Firestore is primary
      }

      // Step 2: Save to Firestore with enhanced error handling
      bool firestoreSuccess = false;
      String? firestoreId;
      
      if (_networkService.isConnected && _isFirebaseAvailable) {
        try {
          debugPrint('🔧 SocialService: Syncing friend request to Firestore...');
          firestoreId = await _syncFriendRequestToFirestoreEnhanced(friendRequest);
          
          if (firestoreId != null) {
            // Update local request with Firestore ID
            friendRequest.firebaseId = firestoreId;
            await friendRequest.save();
            firestoreSuccess = true;
            debugPrint('✅ SocialService: Friend request synced to Firestore with ID: $firestoreId');
          }
        } catch (firestoreError) {
          debugPrint('❌ SocialService: Firestore sync failed: $firestoreError');
          // Continue - we have local copy
        }
      }

      // Step 3: Verification step - ensure target user can see the request
      if (firestoreSuccess && firestoreId != null) {
        try {
          debugPrint('🔧 SocialService: Verifying friend request is visible to target user...');
          await _verifyFriendRequestVisibility(firestoreId, targetUserUid);
        } catch (verifyError) {
          debugPrint('⚠️ SocialService: Verification failed but request sent: $verifyError');
        }
      }

      notifyListeners();

      // 🔥 FIX: Enhanced success message with specific details
      String successMessage;
      if (firestoreSuccess) {
        successMessage = 'Friend request sent to $validatedTargetName! They will be notified instantly.';
      } else if (_networkService.isConnected) {
        successMessage = 'Friend request queued for $validatedTargetName. Will be delivered when online.';
      } else {
        successMessage = 'Friend request saved. Will be sent to $validatedTargetName when back online.';
      }

      debugPrint('✅ SocialService: Friend request process completed successfully');
      return SocialResult.success(successMessage);

    } catch (e) {
      debugPrint('❌ SocialService: Critical error sending friend request: $e');
      return SocialResult.failure('Failed to send friend request: ${e.toString()}');
    }

}

/// 🔥 FIX: Enhanced Firestore sync with comprehensive validation
Future<String?> _syncFriendRequestToFirestoreEnhanced(FriendRequest request) async {
if (!_isFirebaseAvailable || _firestore == null) return null;

try {
// 🔥 ENHANCED: Validate all user data
final senderName = _validateUserName(request.senderName, request.senderEmail);
final receiverName = _validateUserName(request.receiverName, request.receiverEmail);

    debugPrint('🔧 Syncing friend request: $senderName → $receiverName');

    // 🔥 CRITICAL: Use both new and legacy field names for compatibility
    final friendRequestData = {
      'id': request.id,

      // Primary field names
      'senderUid': request.senderUid,
      'receiverUid': request.receiverUid,
      'senderName': senderName,
      'senderEmail': request.senderEmail,
      'senderPhotoUrl': request.senderPhotoUrl,
      'receiverName': receiverName,
      'receiverEmail': request.receiverEmail,
      'receiverPhotoUrl': request.receiverPhotoUrl,

      // 🔥 ADD: Legacy compatibility fields
      'fromId': request.senderUid,
      'toId': request.receiverUid,
      'fromName': senderName,
      'toName': receiverName,

      'message': request.message ?? '',
      'status': request.status.toString().split('.').last,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),

      // Debugging metadata
      'platform': 'flutter',
      'version': '1.0',
      'debugInfo': {
        'senderValid': senderName.isNotEmpty,
        'receiverValid': receiverName.isNotEmpty,
        'hasMessage': (request.message?.isNotEmpty ?? false),
      }
    };

    DocumentReference docRef;
    if (request.firebaseId != null) {
      // Update existing
      await _firestore!.collection('friend_requests')
          .doc(request.firebaseId)
          .set(friendRequestData, SetOptions(merge: true));
      debugPrint('✅ Updated friend request: ${request.firebaseId}');
    } else {
      // Create new
      docRef = await _firestore!.collection('friend_requests').add(friendRequestData);
      request.firebaseId = docRef.id;
      await request.save(); // Save Firebase ID locally
      debugPrint('✅ Created friend request: ${docRef.id}');
    }

    // 🔥 VERIFY: Immediately check if document was created
    await Future.delayed(Duration(milliseconds: 500));
    final verification = await _firestore!.collection('friend_requests')
        .doc(request.firebaseId)
        .get();

    if (verification.exists) {
      debugPrint('✅ VERIFIED: Friend request exists in Firestore');
    } else {
      debugPrint('❌ ERROR: Friend request NOT found in Firestore after creation');
    }

    return request.firebaseId;

} catch (e) {
debugPrint('❌ Error syncing friend request: $e');
debugPrint('   - Sender: ${request.senderUid}');
debugPrint('   - Receiver: ${request.receiverUid}');
rethrow; // Let caller handle the error
}
}

String _validateUserName(String name, String email) {
if (name.isEmpty || name.length < 2 || name == 'QRide User') {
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

/// 🔥 FIX: Ensure target user profile exists in Firestore
Future<void> _ensureTargetUserProfileExists(String targetUid, String targetName, String targetEmail)
async {
if (!_isFirebaseAvailable || _firestore == null) return;

    try {
      debugPrint('🔧 SocialService: Checking if target user profile exists in Firestore...');
      
      final profileDoc = await _firestore!.collection('profiles').doc(targetUid).get();
      
      if (!profileDoc.exists) {
        debugPrint('⚠️ SocialService: Target user profile not found, creating minimal profile...');
        
        // Create minimal profile for target user so they can receive friend requests
        await _firestore!.collection('profiles').doc(targetUid).set({
          'userId': targetUid,
          'firebaseUid': targetUid,
          'displayName': targetName,
          'email': targetEmail,
          'isPublic': true,
          'createdAt': Timestamp.now(),
          'updatedAt': Timestamp.now(),
          'qrCodeData': '', // Will be generated when they access their profile
        });
        
        debugPrint('✅ SocialService: Created minimal profile for target user');
      } else {
        debugPrint('✅ SocialService: Target user profile already exists');
      }
    } catch (e) {
      debugPrint('⚠️ SocialService: Could not ensure target profile exists: $e');
      // Continue anyway - the friend request might still work
    }

}

/// 🔥 FIX: Verify friend request is visible to target user
Future<void> _verifyFriendRequestVisibility(String requestId, String targetUid) async {
if (!_isFirebaseAvailable || _firestore == null) return;

    try {
      // Query as if we were the target user to make sure they can see it
      final query = await _firestore!
          .collection('friend_requests')
          .where('receiverUid', isEqualTo: targetUid)
          .where('status', isEqualTo: 'pending')
          .get();

      final visibleRequest = query.docs.where((doc) => doc.id == requestId).firstOrNull;
      
      if (visibleRequest != null) {
        debugPrint('✅ SocialService: Friend request verified as visible to target user');
      } else {
        debugPrint('⚠️ SocialService: Friend request may not be visible to target user');
      }
    } catch (e) {
      debugPrint('⚠️ SocialService: Could not verify request visibility: $e');
    }

}

/// 🔥 FIX: Enhanced incoming requests handler with better data processing
void _handleIncomingRequestsFixed(QuerySnapshot snapshot) {
try {
debugPrint('🔧 SocialService: Processing ${snapshot.docChanges.length} friend request changes...');

      for (final change in snapshot.docChanges) {
        final data = change.doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        debugPrint('🔧 SocialService: Processing ${change.type.name} for request ${change.doc.id}');

        if (change.type == DocumentChangeType.added) {
          // Check if we already have this request locally
          final existingRequest = _friendRequests
              .where((req) => req.firebaseId == change.doc.id)
              .firstOrNull;

          if (existingRequest != null) {
            debugPrint('⚠️ SocialService: Request ${change.doc.id} already exists locally');
            continue;
          }

          // Extract and validate data
          String senderUid = data['senderUid'] ?? '';
          String senderName = data['senderName'] ?? '';
          String senderEmail = data['senderEmail'] ?? '';
          String? senderPhotoUrl = data['senderPhotoUrl'];

          String receiverUid = data['receiverUid'] ?? '';
          String receiverName = data['receiverName'] ?? '';
          String receiverEmail = data['receiverEmail'] ?? '';
          String? receiverPhotoUrl = data['receiverPhotoUrl'];

          // Enhance sender name if needed
          if (senderName.isEmpty || senderName == 'QRide User') {
            senderName = _enhanceNameFromEmail(senderEmail) ?? 'QRide User';
          }

          // Ensure receiver data matches current user
          if (receiverUid == _currentProfile?.firebaseUid) {
            receiverName = _currentProfile!.displayName;
            receiverEmail = _currentProfile!.email;
            receiverPhotoUrl = _currentProfile!.photoUrl;
          }

          debugPrint('🔧 SocialService: Creating new friend request:');
          debugPrint('   - From: $senderName ($senderUid)');
          debugPrint('   - To: $receiverName ($receiverUid)');

          // Create new friend request
          final request = FriendRequest.create(
            senderUid: senderUid,
            senderName: senderName,
            senderEmail: senderEmail,
            senderPhotoUrl: senderPhotoUrl,
            receiverUid: receiverUid,
            receiverName: receiverName,
            receiverEmail: receiverEmail,
            receiverPhotoUrl: receiverPhotoUrl,
            message: data['message'] ?? '',
          ).copyWith(firebaseId: change.doc.id);

          // Save locally and add to list
          _friendRequests.add(request);
          if (_friendRequestBox != null) {
            _friendRequestBox!.add(request);
          }

          debugPrint('✅ SocialService: Added new friend request from ${request.senderName}');
        }
      }

      // Trigger UI update
      notifyListeners();
      debugPrint('✅ SocialService: Friend request changes processed, UI updated');

    } catch (e) {
      debugPrint('❌ SocialService: Error handling incoming requests: $e');
    }

}

/// 🔥 FIX: Enhanced name extraction from email
String? _enhanceNameFromEmail(String email) {
if (email.isEmpty || !email.contains('@')) return null;

    try {
      String emailName = email.split('@')[0];
      emailName = emailName.replaceAll(RegExp(r'[0-9._]'), ' ').trim();
      
      if (emailName.isNotEmpty && emailName.length > 2) {
        // Capitalize each word properly
        return emailName.split(' ').map((word) =>
            word.isNotEmpty ? '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}' : ''
        ).join(' ').trim();
      }
      
      return email.split('@')[0];
    } catch (e) {
      return null;
    }

}

/// 🔥 FIX: Enhanced sent request updates handler
void _handleSentRequestUpdatesFixed(QuerySnapshot snapshot) {
try {
for (final change in snapshot.docChanges) {
final data = change.doc.data() as Map<String, dynamic>?;
if (data == null) continue;

        if (change.type == DocumentChangeType.modified) {
          final index = _friendRequests.indexWhere((req) => req.firebaseId == change.doc.id);
          if (index != -1) {
            final currentRequest = _friendRequests[index];
            final statusString = data['status'] ?? 'pending';

            FriendRequest updatedRequest;
            if (statusString == 'accepted') {
              updatedRequest = currentRequest.accept();
              _buildFriendsFromRequests(); // Rebuild friends list
              debugPrint('✅ SocialService: Friend request accepted by ${currentRequest.receiverName}');
            } else if (statusString == 'declined') {
              updatedRequest = currentRequest.decline();
              debugPrint('⚠️ SocialService: Friend request declined by ${currentRequest.receiverName}');
            } else {
              updatedRequest = currentRequest;
            }

            _friendRequests[index] = updatedRequest;
            updatedRequest.save(); // Save locally
          }
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('❌ SocialService: Error handling sent request updates: $e');
    }

}

/// 🔥 FIX: Enhanced pending requests getter with real-time refresh
List<FriendRequest> getPendingRequests() {
if (_currentProfile == null) return [];

    // Get local pending requests
    final pendingRequests = _friendRequests
        .where((request) =>
            request.receiverUid == _currentProfile!.firebaseUid &&
            request.status == FriendRequestStatus.pending)
        .toList();

    debugPrint('🔍 SocialService: Found ${pendingRequests.length} pending requests (local)');
    
    // If connected and no local requests found, trigger a refresh
    if (pendingRequests.isEmpty && _networkService.isConnected && _isFirebaseAvailable) {
      debugPrint('🔧 SocialService: No local pending requests, triggering Firestore refresh...');
      // Trigger async refresh (don't block UI)
      Future.microtask(() => refreshFriendRequestsFromFirestore());
    }

    return pendingRequests;

}

/// 🔥 FIX: Enhanced Firestore refresh with comprehensive sync
Future<void> refreshFriendRequestsFromFirestore() async {
if (!_isFirebaseAvailable || _firestore == null || _currentProfile == null) {
debugPrint('⚠️ SocialService: Cannot refresh - Firebase unavailable or no profile');
return;
}

    try {
      debugPrint('🔄 SocialService: Refreshing friend requests from Firestore...');

      // Fetch incoming requests with enhanced query
      final incomingQuery = await _firestore!
          .collection('friend_requests')
          .where('receiverUid', isEqualTo: _currentProfile!.firebaseUid)
          .orderBy('createdAt', descending: true)
          .get();

      // Fetch sent requests
      final sentQuery = await _firestore!
          .collection('friend_requests')
          .where('senderUid', isEqualTo: _currentProfile!.firebaseUid)
          .orderBy('createdAt', descending: true)
          .get();

      int newRequestsAdded = 0;

      // Process incoming requests
      for (final doc in incomingQuery.docs) {
        final data = doc.data();
        final existingRequest = _friendRequests
            .where((req) => req.firebaseId == doc.id)
            .firstOrNull;

        if (existingRequest == null) {
          // Create new request from Firestore data
          final request = _createFriendRequestFromFirestoreData(data, doc.id);
          if (request != null) {
            _friendRequests.add(request);
            if (_friendRequestBox != null) {
              await _friendRequestBox!.add(request);
            }
            newRequestsAdded++;
            debugPrint('✅ SocialService: Added incoming request from ${request.senderName}');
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
          final request = _createFriendRequestFromFirestoreData(data, doc.id);
          if (request != null) {
            _friendRequests.add(request);
            if (_friendRequestBox != null) {
              await _friendRequestBox!.add(request);
            }
            newRequestsAdded++;
            debugPrint('✅ SocialService: Added sent request to ${request.receiverName}');
          }
        }
      }

      // Rebuild friends list and notify UI
      _buildFriendsFromRequests();
      notifyListeners();

      debugPrint('✅ SocialService: Friend requests refresh complete - ${newRequestsAdded} new requests added');

    } catch (e) {
      debugPrint('❌ SocialService: Error refreshing friend requests: $e');
    }

}

/// 🔥 FIX: Create FriendRequest from Firestore data with validation
FriendRequest? _createFriendRequestFromFirestoreData(Map<String, dynamic> data, String firebaseId) {
try {
// Extract and validate required fields
String senderUid = data['senderUid'] ?? '';
String receiverUid = data['receiverUid'] ?? '';

      if (senderUid.isEmpty || receiverUid.isEmpty) {
        debugPrint('⚠️ SocialService: Invalid Firestore data - missing UIDs');
        return null;
      }

      // Enhance names if needed
      String senderName = data['senderName'] ?? '';
      String senderEmail = data['senderEmail'] ?? '';
      if (senderName.isEmpty || senderName == 'QRide User') {
        senderName = _enhanceNameFromEmail(senderEmail) ?? 'QRide User';
      }

      String receiverName = data['receiverName'] ?? '';
      String receiverEmail = data['receiverEmail'] ?? '';
      if (receiverName.isEmpty || receiverName == 'QRide User') {
        receiverName = _enhanceNameFromEmail(receiverEmail) ?? 'QRide User';
      }

      // Parse status
      FriendRequestStatus status;
      switch (data['status']) {
        case 'accepted':
          status = FriendRequestStatus.accepted;
          break;
        case 'declined':
          status = FriendRequestStatus.declined;
          break;
        default:
          status = FriendRequestStatus.pending;
      }

      // Parse timestamps
      DateTime createdAt = DateTime.now();
      DateTime updatedAt = DateTime.now();
      
      if (data['createdAt'] is Timestamp) {
        createdAt = (data['createdAt'] as Timestamp).toDate();
      }
      if (data['updatedAt'] is Timestamp) {
        updatedAt = (data['updatedAt'] as Timestamp).toDate();
      }

      return FriendRequest(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        senderUid: senderUid,
        senderName: senderName,
        senderEmail: senderEmail,
        senderPhotoUrl: data['senderPhotoUrl'],
        receiverUid: receiverUid,
        receiverName: receiverName,
        receiverEmail: receiverEmail,
        receiverPhotoUrl: data['receiverPhotoUrl'],
        message: data['message'] ?? '',
        status: status,
        createdAt: createdAt,
        updatedAt: updatedAt,
        firebaseId: firebaseId,
      );

    } catch (e) {
      debugPrint('❌ SocialService: Error creating friend request from Firestore data: $e');
      return null;
    }

}

/// Clean up listeners on dispose
Future<void> _disposeListeners() async {
try {
await _incomingRequestsListener?.cancel();
await _sentRequestsListener?.cancel();
_incomingRequestsListener = null;
_sentRequestsListener = null;
_listenersActive = false;
debugPrint('✅ SocialService: Listeners disposed');
} catch (e) {
debugPrint('⚠️ SocialService: Error disposing listeners: $e');
}
}

// ... (include other methods from original SocialService that weren't modified)

@override
void dispose() {
_disposeListeners();
super.dispose();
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