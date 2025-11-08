import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import 'package:flutter/foundation.dart';

/// 🔥 Production-Ready Firestore Service
/// Handles all Firestore operations with proper error handling and offline-first approach
class FirestoreService {
  static FirebaseFirestore? _db;
  static FirebaseAuth? _auth;

  // Safe getters that check Firebase initialization
  static FirebaseFirestore? get db {
    try {
      firebase_core.Firebase.app();
      _db ??= FirebaseFirestore.instance;
      return _db;
    } catch (e) {
      debugPrint('⚠️ Firebase not initialized: $e');
      return null;
    }
  }

  static FirebaseAuth? get auth {
    try {
      firebase_core.Firebase.app();
      _auth ??= FirebaseAuth.instance;
      return _auth;
    } catch (e) {
      debugPrint('⚠️ Firebase Auth not initialized: $e');
      return null;
    }
  }

  /// Check if user is authenticated
  static bool get isAuthenticated => auth?.currentUser != null;

  /// Get current user ID
  static String? get currentUserId => auth?.currentUser?.uid;

  /// ✅ Initialize Firestore structure (safe initialization)
  static Future<void> initializeBaseCollections() async {
    try {
      debugPrint("🔥 Initializing Firestore structure...");

      // Check Firebase initialization
      if (db == null || auth == null) {
        debugPrint("⚠️ Firebase not initialized - skipping Firestore setup");
        return;
      }

      // Check user authentication
      if (!isAuthenticated) {
        debugPrint(
            "⚠️ User not authenticated - skipping Firestore initialization");
        return;
      }

      final uid = currentUserId!;

      // Use batch for atomic operations
      final batch = db!.batch();

      // Only create necessary documents with proper structure
      try {
        // Initialize user profile if it doesn't exist
        final profileRef = db!.collection('profiles').doc(uid);
        final profileDoc = await profileRef.get().timeout(Duration(seconds: 5));

        if (!profileDoc.exists) {
          batch.set(profileRef, {
            'uid': uid,
            'email': auth!.currentUser!.email ?? '',
            'realName': auth!.currentUser!.displayName ?? 'QRide User',
            'phone': '',
            'emergencyNumber': '',
            'status': 'active',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        // Initialize user document for centralized access
        final userRef = db!.collection('users').doc(uid);
        final userDoc = await userRef.get().timeout(Duration(seconds: 5));

        if (!userDoc.exists) {
          batch.set(userRef, {
            'userId': uid,
            'email': auth!.currentUser!.email ?? '',
            'displayName': auth!.currentUser!.displayName ?? 'QRide User',
            'createdAt': FieldValue.serverTimestamp(),
            'lastActive': FieldValue.serverTimestamp(),
          });
        }

        // Commit batch operations
        await batch.commit().timeout(Duration(seconds: 10));
        debugPrint("✅ Firestore initialization completed successfully");
      } catch (e) {
        if (e.toString().contains('permission-denied') ||
            e.toString().contains('PERMISSION_DENIED')) {
          debugPrint("⚠️ Firestore permissions denied - app will work offline");
        } else {
          debugPrint("⚠️ Firestore batch operation failed: $e");
        }
      }
    } catch (e) {
      debugPrint("⚠️ Firestore initialization error: $e");
      debugPrint("📱 App will continue in offline-first mode");
    }
  }

  /// ✅ Register user profile with comprehensive error handling
  static Future<FirestoreResult> registerUser({
    required String realName,
    required String email,
    required String phone,
    required String emergencyNumber,
    String password = '', // Don't store passwords in Firestore
  }) async {
    try {
      if (db == null || !isAuthenticated) {
        return FirestoreResult.failure('Authentication required');
      }

      final uid = currentUserId!;

      // Prepare user data with proper structure
      final userData = {
        'uid': uid,
        'realName': realName.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.trim(),
        'emergencyNumber': emergencyNumber.trim(),
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Use batch operations for consistency
      final batch = db!.batch();

      // Update profile document
      final profileRef = db!.collection('profiles').doc(uid);
      batch.set(profileRef, userData, SetOptions(merge: true));

      // Update users document for centralized access
      final userRef = db!.collection('users').doc(uid);
      batch.set(userRef, {
        'userId': uid,
        'email': email.trim().toLowerCase(),
        'displayName': realName.trim(),
        'phone': phone.trim(),
        'emergencyContact': emergencyNumber.trim(),
        'lastActive': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await batch.commit().timeout(Duration(seconds: 10));

      debugPrint("✅ User profile registered successfully: $realName");
      return FirestoreResult.success('Profile registered successfully');
    } catch (e) {
      if (e.toString().contains('permission-denied')) {
        debugPrint("⚠️ Permission denied for user registration");
        return FirestoreResult.failure(
            'Firestore permissions not configured properly');
      } else {
        debugPrint("❌ Error registering user: $e");
        return FirestoreResult.failure('Registration failed: ${e.toString()}');
      }
    }
  }

  /// ✅ Send message with proper permission handling
  static Future<FirestoreResult> sendMessage({
    required String recipientId,
    required String content,
    String messageType = 'app_chat',
    String? rideLogId,
  }) async {
    try {
      if (db == null || !isAuthenticated) {
        return FirestoreResult.failure('Authentication required');
      }

      final senderId = currentUserId!;
      final messageId = db!
          .collection('messages')
          .doc()
          .id;

      final messageData = {
        'id': messageId,
        'senderId': senderId,
        'receiverId': recipientId,
        'userId': senderId, // For compatibility with your Message model
        'content': content,
        'messageType': messageType,
        'recipient': recipientId,
        'status': 'sent',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'isSynced': true,
      };

      if (rideLogId != null) {
        messageData['rideLogId'] = rideLogId;
      }

      final batch = db!.batch();

      // Add to global messages collection
      final messageRef = db!.collection('messages').doc(messageId);
      batch.set(messageRef, messageData);

      // Add to recipient's messages subcollection
      final recipientMessageRef = db!
          .collection('users')
          .doc(recipientId)
          .collection('messages')
          .doc(messageId);
      batch.set(recipientMessageRef, messageData);

      await batch.commit().timeout(Duration(seconds: 10));

      debugPrint("✅ Message sent successfully to $recipientId");
      return FirestoreResult.success('Message sent successfully');
    } catch (e) {
      if (e.toString().contains('permission-denied')) {
        debugPrint("⚠️ Permission denied for sending message");
        return FirestoreResult.failure('No permission to send message');
      } else {
        debugPrint("❌ Error sending message: $e");
        return FirestoreResult.failure(
            'Failed to send message: ${e.toString()}');
      }
    }
  }

  /// ✅ Send friend request with proper validation
  static Future<FirestoreResult> sendFriendRequest({
    required String toUserId,
  }) async {
    try {
      if (db == null || !isAuthenticated) {
        return FirestoreResult.failure('Authentication required');
      }

      final fromUserId = currentUserId!;

      if (fromUserId == toUserId) {
        return FirestoreResult.failure(
            'Cannot send friend request to yourself');
      }

      // Check if request already exists
      final existingRequest = await db!
          .collection('friend_requests')
          .where('fromUserId', isEqualTo: fromUserId)
          .where('toUserId', isEqualTo: toUserId)
          .get()
          .timeout(Duration(seconds: 5));

      if (existingRequest.docs.isNotEmpty) {
        return FirestoreResult.failure('Friend request already sent');
      }

      final requestData = {
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await db!.collection('friend_requests')
          .add(requestData)
          .timeout(Duration(seconds: 10));

      debugPrint("✅ Friend request sent to $toUserId");
      return FirestoreResult.success('Friend request sent successfully');
    } catch (e) {
      if (e.toString().contains('permission-denied')) {
        debugPrint("⚠️ Permission denied for friend request");
        return FirestoreResult.failure('No permission to send friend request');
      } else {
        debugPrint("❌ Error sending friend request: $e");
        return FirestoreResult.failure(
            'Failed to send friend request: ${e.toString()}');
      }
    }
  }

  /// ✅ Update friend request status
  static Future<FirestoreResult> updateFriendRequest({
    required String requestId,
    required String status,
  }) async {
    try {
      if (db == null || !isAuthenticated) {
        return FirestoreResult.failure('Authentication required');
      }

      await db!.collection('friend_requests')
          .doc(requestId)
          .update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      })
          .timeout(Duration(seconds: 10));

      debugPrint("✅ Friend request $status successfully");
      return FirestoreResult.success('Friend request $status');
    } catch (e) {
      if (e.toString().contains('permission-denied')) {
        debugPrint("⚠️ Permission denied for updating friend request");
        return FirestoreResult.failure(
            'No permission to update friend request');
      } else {
        debugPrint("❌ Error updating friend request: $e");
        return FirestoreResult.failure(
            'Failed to update friend request: ${e.toString()}');
      }
    }
  }

  /// ✅ Log activity with error handling
  static Future<FirestoreResult> logActivity({
    required String action,
    required String details,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      if (db == null || !isAuthenticated) {
        return FirestoreResult.failure('Authentication required');
      }

      final userId = currentUserId!;

      final activityData = <String, Object>{
        'userId': userId,
        'action': action,
        'details': details,
        'timestamp': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (metadata != null) {
        // Convert dynamic values to Object for Firestore compatibility
        for (final entry in metadata.entries) {
          if (entry.value != null) {
            activityData[entry.key] = entry.value;
          }
        }
      }

      await db!.collection('activities')
          .add(activityData)
          .timeout(Duration(seconds: 10));

      debugPrint("✅ Activity logged: $action");
      return FirestoreResult.success('Activity logged successfully');
    } catch (e) {
      if (e.toString().contains('permission-denied')) {
        debugPrint("⚠️ Permission denied for logging activity");
        return FirestoreResult.failure('No permission to log activity');
      } else {
        debugPrint("⚠️ Activity logging warning: $e");
        return FirestoreResult.failure(
            'Failed to log activity: ${e.toString()}');
      }
    }
  }

  /// ✅ Get user profile with safe error handling
  static Future<DocumentSnapshot?> getUserProfile(String userId) async {
    try {
      if (db == null || !isAuthenticated) {
        debugPrint("⚠️ Cannot get user profile - not authenticated");
        return null;
      }

      final doc = await db!.collection('profiles')
          .doc(userId)
          .get()
          .timeout(Duration(seconds: 10));

      return doc.exists ? doc : null;
    } catch (e) {
      if (e.toString().contains('permission-denied')) {
        debugPrint("⚠️ Permission denied for getting user profile");
      } else {
        debugPrint("⚠️ Error getting user profile: $e");
      }
      return null;
    }
  }

  /// ✅ Stream-based listeners with proper error handling

  /// Listen to messages for current user
  static Stream<QuerySnapshot>? listenToMessages() {
    try {
      if (db == null || !isAuthenticated) {
        debugPrint("⚠️ Cannot listen to messages - not authenticated");
        return null;
      }

      final userId = currentUserId!;

      return db!
          .collection('users')
          .doc(userId)
          .collection('messages')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .handleError((error) {
        debugPrint("⚠️ Messages stream error: $error");
      });
    } catch (e) {
      debugPrint("⚠️ Error setting up messages listener: $e");
      return null;
    }
  }

  /// Listen to friend requests for current user
  static Stream<QuerySnapshot>? listenToFriendRequests() {
    try {
      if (db == null || !isAuthenticated) {
        debugPrint("⚠️ Cannot listen to friend requests - not authenticated");
        return null;
      }

      final userId = currentUserId!;

      return db!.collection('friend_requests')
          .where('toUserId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .snapshots()
          .handleError((error) {
        debugPrint("⚠️ Friend requests stream error: $error");
      });
    } catch (e) {
      debugPrint("⚠️ Error setting up friend requests listener: $e");
      return null;
    }
  }

  /// Listen to user activities
  static Stream<QuerySnapshot>? listenToActivities() {
    try {
      if (db == null || !isAuthenticated) {
        debugPrint("⚠️ Cannot listen to activities - not authenticated");
        return null;
      }

      final userId = currentUserId!;

      return db!.collection('activities')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(50) // Limit to prevent excessive data
          .snapshots()
          .handleError((error) {
        debugPrint("⚠️ Activities stream error: $error");
      });
    } catch (e) {
      debugPrint("⚠️ Error setting up activities listener: $e");
      return null;
    }
  }

  /// ✅ Test Firestore connection
  static Future<FirestoreResult> testConnection() async {
    try {
      if (db == null) {
        return FirestoreResult.failure('Firebase not initialized');
      }

      if (!isAuthenticated) {
        return FirestoreResult.failure('User not authenticated');
      }

      // Try a simple read operation
      await db!.collection('test_data')
          .doc('connection_test')
          .set({
        'timestamp': FieldValue.serverTimestamp(),
        'userId': currentUserId,
        'test': true,
      })
          .timeout(Duration(seconds: 5));

      debugPrint("✅ Firestore connection test successful");
      return FirestoreResult.success('Firestore connection working');
    } catch (e) {
      if (e.toString().contains('permission-denied')) {
        debugPrint("⚠️ Firestore permission denied - check security rules");
        return FirestoreResult.failure(
            'Permission denied - check Firestore rules');
      } else {
        debugPrint("❌ Firestore connection test failed: $e");
        return FirestoreResult.failure('Connection failed: ${e.toString()}');
      }
    }
  }

  /// ✅ Add driver (admin function)
  static Future<FirestoreResult> addDriver({
    required String driverName,
    required String plateNumber,
    required String permitNumber,
  }) async {
    try {
      if (db == null || !isAuthenticated) {
        return FirestoreResult.failure('Authentication required');
      }

      final driverData = {
        'driverName': driverName.trim(),
        'plateNumber': plateNumber.trim().toUpperCase(),
        'permitNumber': permitNumber.trim().toUpperCase(),
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': currentUserId,
      };

      await db!.collection('drivers')
          .add(driverData)
          .timeout(Duration(seconds: 10));

      debugPrint("✅ Driver added successfully: $driverName");
      return FirestoreResult.success('Driver added successfully');
    } catch (e) {
      if (e.toString().contains('permission-denied')) {
        debugPrint("⚠️ Permission denied for adding driver");
        return FirestoreResult.failure('No permission to add driver');
      } else {
        debugPrint("❌ Error adding driver: $e");
        return FirestoreResult.failure('Failed to add driver: ${e.toString()}');
      }
    }
  }
}

/// Result class for Firestore operations
class FirestoreResult {
  final bool success;
  final String message;
  final dynamic data;

  const FirestoreResult._({
    required this.success,
    required this.message,
    this.data
  });

  factory FirestoreResult.success(String message, {dynamic data}) =>
      FirestoreResult._(success: true, message: message, data: data);

  factory FirestoreResult.failure(String message) =>
      FirestoreResult._(success: false, message: message);
}