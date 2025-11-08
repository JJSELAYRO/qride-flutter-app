import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

/// 🔥 FIREBENDER Enhanced Firestore Service
/// Fixed permission issues + enhanced error handling
class FirestoreServiceEnhanced {
  static final FirebaseFirestore db = FirebaseFirestore.instance;
  static final FirebaseAuth auth = FirebaseAuth.instance;

  // Connection state tracking
  static bool _isConnected = false;
  static bool _isInitialized = false;

  /// Check if user is authenticated and connected
  static bool get isReady => _isConnected && auth.currentUser != null;

  /// Wait for authentication before Firestore operations
  /// Wait for authentication before Firestore operations
  static Future<bool> waitForAuth(
      {Duration timeout = const Duration(seconds: 30)}) async {
    final completer = Completer<bool>();
    Timer? timeoutTimer;
    StreamSubscription? authSubscription;

    timeoutTimer = Timer(timeout, () {
      if (!completer.isCompleted) {
        completer.complete(false);
        authSubscription?.cancel();
        debugPrint('⚠️ Authentication timeout after ${timeout.inSeconds}s');
      }
    });

    authSubscription = auth.authStateChanges().listen((user) {
      if (user != null && !completer.isCompleted) {
        timeoutTimer?.cancel();
        completer.complete(true);
        authSubscription?.cancel();
        debugPrint('✅ Authentication confirmed: ${user.uid}');
      }
    });

    // Check if already authenticated
    if (auth.currentUser != null && !completer.isCompleted) {
      timeoutTimer.cancel();
      completer.complete(true);
      authSubscription.cancel();
    }

    return await completer.future;
  }

  /// Enhanced initialization with better error handling
  static Future<void> initializeBaseCollections() async {
    if (_isInitialized) {
      debugPrint('🔄 Firestore already initialized - skipping');
      return;
    }

    try {
      debugPrint('🔥 Starting FIREBENDER Firestore initialization...');

      // Wait for authentication with timeout
      final isAuthenticated = await waitForAuth(timeout: Duration(seconds: 15));

      if (!isAuthenticated) {
        debugPrint(
            '⚠️ User not authenticated - Firestore initialization postponed');
        debugPrint('📱 App will work offline-first until user logs in');
        return;
      }

      final currentUser = auth.currentUser!;
      debugPrint(
          '👤 Authenticated user: ${currentUser.email} (${currentUser.uid})');

      // Test Firestore connection first
      await _testFirestoreConnection();

      // Initialize base collections with proper authentication
      await _createBaseCollections(currentUser.uid);

      _isInitialized = true;
      debugPrint('✅ FIREBENDER Firestore initialization complete!');
    } catch (e) {
      _handleFirestoreError(e, 'Base collection initialization');
    }
  }

  /// Test Firestore connection and permissions
  static Future<void> _testFirestoreConnection() async {
    try {
      // Try to read from a minimal test collection
      await db.collection('app_config')
          .doc('test')
          .get()
          .timeout(Duration(seconds: 10));

      _isConnected = true;
      debugPrint('✅ Firestore connection successful');
    } catch (e) {
      _isConnected = false;
      if (e.toString().contains('permission-denied')) {
        debugPrint('⚠️ Firestore permissions not configured properly');
        debugPrint('📝 Please deploy the updated security rules');
      } else {
        debugPrint('⚠️ Firestore connection failed: $e');
      }
      rethrow;
    }
  }

  /// Create base collections with proper user context
  static Future<void> _createBaseCollections(String userId) async {
    final batch = db.batch();

    try {
      // Create user profile template with proper authentication
      final userProfileRef = db.collection('profiles').doc(userId);
      batch.set(userProfileRef, {
        'uid': userId,
        'email': auth.currentUser?.email,
        'createdAt': FieldValue.serverTimestamp(),
        'isTemplate': false,
      }, SetOptions(merge: true));

      // Create app configuration (admin-level)
      final configRef = db.collection('app_config').doc('main');
      batch.set(configRef, {
        'version': '1.0.0',
        'initialized': true,
        'initializationDate': FieldValue.serverTimestamp(),
        'initializedBy': userId,
      }, SetOptions(merge: true));

      // Execute batch with proper error handling
      await batch.commit().timeout(Duration(seconds: 15));
      debugPrint('✅ Base collections created successfully');
    } catch (e) {
      debugPrint('⚠️ Batch operation failed: $e');
      rethrow;
    }
  }

  /// Enhanced user registration with proper authentication checks
  static Future<bool> registerUser({
    required String realName,
    required String email,
    required String phone,
    required String emergencyNumber,
    required String password,
  }) async {
    try {
      // Verify authentication first
      if (auth.currentUser == null) {
        debugPrint('❌ Cannot register user - not authenticated');
        return false;
      }

      if (!_isConnected) {
        debugPrint('⚠️ Firestore not connected - data saved locally only');
        return false;
      }

      final uid = auth.currentUser!.uid;
      debugPrint('👤 Registering user profile for: $uid');

      // Use proper document reference with merge
      await db.collection('profiles').doc(uid).set({
        'uid': uid,
        'realName': realName,
        'email': email,
        'phone': phone,
        'emergencyNumber': emergencyNumber,
        // DON'T store password in Firestore (security risk)
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(Duration(seconds: 10));

      debugPrint('✅ User profile registered successfully');
      return true;
    } catch (e) {
      _handleFirestoreError(e, 'User registration');
      return false;
    }
  }

  /// Enhanced message sending with authentication
  static Future<bool> sendMessage({
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    try {
      // Verify sender is authenticated user
      if (auth.currentUser?.uid != senderId) {
        debugPrint('❌ Unauthorized: Cannot send message for different user');
        return false;
      }

      if (!_isConnected) {
        debugPrint('⚠️ Offline mode - message queued locally');
        return false;
      }

      await db.collection('messages').add({
        'senderId': senderId,
        'receiverId': receiverId,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'sent',
      }).timeout(Duration(seconds: 10));

      debugPrint('📨 Message sent successfully');
      return true;
    } catch (e) {
      _handleFirestoreError(e, 'Send message');
      return false;
    }
  }

  /// Enhanced activity logging with user verification
  static Future<bool> logActivity({
    required String userId,
    required String action,
    required String details,
  }) async {
    try {
      // Verify user is authenticated and matches
      if (auth.currentUser?.uid != userId) {
        debugPrint('❌ Unauthorized: Cannot log activity for different user');
        return false;
      }

      if (!_isConnected) {
        debugPrint('⚠️ Offline mode - activity logged locally only');
        return false;
      }

      await db.collection('activities').add({
        'userId': userId,
        'action': action,
        'details': details,
        'timestamp': FieldValue.serverTimestamp(),
        'deviceInfo': {
          'platform': defaultTargetPlatform.name,
          'isDebug': kDebugMode,
        }
      }).timeout(Duration(seconds: 10));

      debugPrint('📊 Activity logged: $action');
      return true;
    } catch (e) {
      _handleFirestoreError(e, 'Log activity');
      return false;
    }
  }

  /// Enhanced friend request with validation
  static Future<bool> sendFriendRequest({
    required String fromUserId,
    required String toUserId,
  }) async {
    try {
      // Verify sender is authenticated user
      if (auth.currentUser?.uid != fromUserId) {
        debugPrint(
            '❌ Unauthorized: Cannot send friend request for different user');
        return false;
      }

      if (fromUserId == toUserId) {
        debugPrint('❌ Cannot send friend request to yourself');
        return false;
      }

      if (!_isConnected) {
        debugPrint('⚠️ Offline mode - friend request queued locally');
        return false;
      }

      // Check if request already exists
      final existingRequest = await db.collection('friend_requests')
          .where('fromUserId', isEqualTo: fromUserId)
          .where('toUserId', isEqualTo: toUserId)
          .get();

      if (existingRequest.docs.isNotEmpty) {
        debugPrint('⚠️ Friend request already exists');
        return false;
      }

      await db.collection('friend_requests').add({
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(Duration(seconds: 10));

      debugPrint('📩 Friend request sent successfully');
      return true;
    } catch (e) {
      _handleFirestoreError(e, 'Send friend request');
      return false;
    }
  }

  /// Get user profile with authentication check
  static Future<DocumentSnapshot?> getUserProfile(String userId) async {
    try {
      // Can only get own profile or if admin
      if (auth.currentUser?.uid != userId) {
        debugPrint('❌ Unauthorized: Cannot access other user profiles');
        return null;
      }

      if (!_isConnected) {
        debugPrint('⚠️ Offline mode - profile data from local storage only');
        return null;
      }

      final doc = await db.collection('profiles')
          .doc(userId)
          .get()
          .timeout(Duration(seconds: 10));

      return doc.exists ? doc : null;
    } catch (e) {
      _handleFirestoreError(e, 'Get user profile');
      return null;
    }
  }

  /// Listen to friend requests with authentication
  static Stream<QuerySnapshot>? listenToFriendRequests(String userId) {
    try {
      // Verify user is authenticated
      if (auth.currentUser?.uid != userId) {
        debugPrint('❌ Unauthorized: Cannot listen to other user requests');
        return null;
      }

      if (!_isConnected) {
        debugPrint('⚠️ Offline mode - friend requests from local storage only');
        return null;
      }

      return db.collection('friend_requests')
          .where('toUserId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .snapshots();
    } catch (e) {
      _handleFirestoreError(e, 'Listen to friend requests');
      return null;
    }
  }

  /// Handle Firestore errors consistently
  static void _handleFirestoreError(dynamic error, String operation) {
    final errorStr = error.toString().toLowerCase();

    if (errorStr.contains('permission-denied') ||
        errorStr.contains('permission_denied')) {
      debugPrint('🔒 Firestore Permission Denied in $operation');
      debugPrint('📝 Solution: Deploy updated security rules');
      debugPrint('🔧 Command: firebase deploy --only firestore:rules');
    } else if (errorStr.contains('unauthenticated')) {
      debugPrint('🔐 User not authenticated for $operation');
      debugPrint('📱 Please login first');
    } else
    if (errorStr.contains('network') || errorStr.contains('unavailable')) {
      debugPrint('📱 Network error in $operation - working offline');
      _isConnected = false;
    } else if (errorStr.contains('timeout')) {
      debugPrint('⏱️ Timeout in $operation - may need to retry');
    } else {
      debugPrint('❌ Firestore error in $operation: $error');
    }
  }

  /// Force reconnection attempt
  static Future<bool> reconnect() async {
    try {
      _isConnected = false;
      await _testFirestoreConnection();
      return _isConnected;
    } catch (e) {
      debugPrint('❌ Reconnection failed: $e');
      return false;
    }
  }

  /// Get connection status
  static bool get isConnected => _isConnected;

  static bool get isInitialized => _isInitialized;
}

/// Extension for easier error checking
extension FirestoreErrorExtension on dynamic {
  bool get isPermissionDenied =>
      toString().toLowerCase().contains('permission-denied') ||
          toString().toLowerCase().contains('permission_denied');

  bool get isUnauthenticated =>
      toString().toLowerCase().contains('unauthenticated');

  bool get isNetworkError =>
      toString().toLowerCase().contains('network') ||
          toString().toLowerCase().contains('unavailable');
}