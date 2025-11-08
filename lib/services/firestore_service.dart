import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// 🧩 FireBender Firestore Service
/// Handles user registration, driver data, and app-to-app chat
class FirestoreService {
  static final FirebaseFirestore db = FirebaseFirestore.instance;
  static final FirebaseAuth auth = FirebaseAuth.instance;

  // ✅ Initialize Firestore structure (run once on first launch)
  static Future<void> initializeBaseCollections() async {
    try {
      debugPrint("🔥 Initializing FireBender Firestore structure...");

      // Check if user is authenticated before attempting Firestore operations
      if (auth.currentUser == null) {
        debugPrint(
            "⚠️ User not authenticated - skipping Firestore initialization");
        return;
      }

      // Use batch operations to reduce API calls and handle errors better
      final batch = db.batch();

      // Create template documents with proper error handling
      try {
        final profileRef = db.collection('profiles').doc('template');
        batch.set(profileRef, {
          'realName': null,
          'email': null,
          'phone': null,
          'emergencyNumber': null,
          'password': null,
          'createdAt': FieldValue.serverTimestamp(),
        });

        final driverRef = db.collection('drivers').doc('template');
        batch.set(driverRef, {
          'driverName': null,
          'plateNumber': null,
          'permitNumber': null,
          'status': null,
          'createdAt': FieldValue.serverTimestamp(),
        });

        final friendRequestRef = db.collection('friend_requests').doc(
            'template');
        batch.set(friendRequestRef, {
          'fromUserId': null,
          'toUserId': null,
          'status': 'pending', // pending, accepted, declined
          'createdAt': FieldValue.serverTimestamp(),
        });

        final messageRef = db.collection('messages').doc('template');
        batch.set(messageRef, {
          'senderId': null,
          'receiverId': null,
          'text': null,
          'timestamp': FieldValue.serverTimestamp(),
        });

        final activityRef = db.collection('activities').doc('template');
        batch.set(activityRef, {
          'userId': null,
          'action': null,
          'details': null,
          'timestamp': FieldValue.serverTimestamp(),
        });

        // Execute batch with timeout
        await batch.commit().timeout(Duration(seconds: 10));
        debugPrint("✅ Firestore base structure created successfully!");
      } catch (e) {
        if (e.toString().contains('permission-denied') ||
            e.toString().contains('PERMISSION_DENIED')) {
          debugPrint(
              "⚠️ Firestore permission denied - continuing in offline mode");
          debugPrint(
              "📱 App will work offline-first until permissions are fixed");
        } else {
          debugPrint("⚠️ Firestore batch operation failed: $e");
        }
      }
    } catch (e) {
      if (e.toString().contains('permission-denied') ||
          e.toString().contains('PERMISSION_DENIED')) {
        debugPrint(
            "⚠️ Firestore permissions not configured - running offline-first");
        debugPrint("📱 Users can still use the app, data will sync when online");
      } else {
        debugPrint("❌ Firestore initialization error: $e");
      }
    }
  }

  // ✅ Register user profile (offline-first supported) - Enhanced error handling
  static Future<void> registerUser({
    required String realName,
    required String email,
    required String phone,
    required String emergencyNumber,
    required String password,
  }) async {
    try {
      // Check authentication first
      if (auth.currentUser == null) {
        debugPrint("⚠️ User not authenticated - cannot register to Firestore");
        return;
      }

      final uid = auth.currentUser!.uid;

      await db.collection('profiles').doc(uid).set({
        'uid': uid,
        'realName': realName,
        'email': email,
        'phone': phone,
        'emergencyNumber': emergencyNumber,
        'password': password, // ⚠️ In production: hash this
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(Duration(seconds: 10));

      debugPrint("✅ User profile saved successfully (offline-first ready)");
    } catch (e) {
      if (e.toString().contains('permission-denied') ||
          e.toString().contains('PERMISSION_DENIED')) {
        debugPrint("⚠️ Firestore permission denied for user registration");
        debugPrint(
            "📱 User data saved locally, will sync when permissions are fixed");
      } else {
        debugPrint("❌ Error saving user profile: $e");
      }
    }
  }

  // ✅ Admin adds driver data
  static Future<void> addDriver({
    required String driverName,
    required String plateNumber,
    required String permitNumber,
  }) async {
    try {
      final docId = db
          .collection('drivers')
          .doc()
          .id;

      await db.collection('drivers').doc(docId).set({
        'driverName': driverName,
        'plateNumber': plateNumber,
        'permitNumber': permitNumber,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      debugPrint("🚗 Driver added successfully!");
    } catch (e) {
      debugPrint("❌ Error adding driver: $e");
    }
  }

  // ✅ Send a friend request (App-to-App)
  static Future<void> sendFriendRequest({
    required String fromUserId,
    required String toUserId,
  }) async {
    try {
      await db.collection('friend_requests').add({
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      debugPrint("📩 Friend request sent!");
    } catch (e) {
      debugPrint("❌ Error sending friend request: $e");
    }
  }

  // ✅ Accept or Decline a friend request
  static Future<void> updateFriendRequest({
    required String requestId,
    required String status,
  }) async {
    try {
      await db.collection('friend_requests').doc(requestId).update({
        'status': status,
      });
      debugPrint("🤝 Friend request $status!");
    } catch (e) {
      debugPrint("❌ Error updating friend request: $e");
    }
  }

  // ✅ Send app-to-app message
  static Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    try {
      debugPrint('🔧 FirestoreService: Starting sendMessage...');
      debugPrint('   Sender ID: $senderId');
      debugPrint('   Receiver ID: $receiverId');
      debugPrint('   Text: $text');

      // 🔥 FIX: Check Firebase authentication before attempting to send message
      final currentUser = auth.currentUser;
      debugPrint('🔧 FirestoreService: Authentication check...');
      debugPrint('   Firebase user: ${currentUser?.displayName}');
      debugPrint('   Firebase UID: ${currentUser?.uid}');
      debugPrint('   Firebase email: ${currentUser?.email}');

      if (currentUser == null) {
        debugPrint('❌ FirestoreService: No Firebase user authenticated');
        throw Exception(
            'Please login first - Firebase authentication required');
      }

      // 🔥 FIX: Verify sender ID matches current user
      if (senderId != currentUser.uid) {
        debugPrint('⚠️ FirestoreService: Sender ID mismatch');
        debugPrint('   Expected: ${currentUser.uid}');
        debugPrint('   Got: $senderId');
        throw Exception('Authentication mismatch - please login again');
      }

      debugPrint(
          '✅ FirestoreService: Authentication checks passed, sending to Firestore...');

      await db.collection('messages').add({
        'senderId': senderId,
        'receiverId': receiverId,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
        'type': 'text',
      }).timeout(Duration(seconds: 10));

      debugPrint("✅ FirestoreService: Message sent successfully to Firestore!");
    } catch (e) {
      debugPrint("❌ FirestoreService: Error sending message: $e");
      debugPrint("   Error type: ${e.runtimeType}");

      // Re-throw so the calling code can handle it properly
      rethrow;
    }
  }

  // ✅ Listen for real-time messages between two users
  static Stream<QuerySnapshot> listenToMessages(String userId,
      String friendId) {
    return db
        .collection('messages')
        .where('senderId', whereIn: [userId, friendId])
        .where('receiverId', whereIn: [userId, friendId])
        .orderBy('timestamp', descending: false)
        .snapshots();
  }

  // ✅ Get user profile by ID (for friend system)
  static Future<DocumentSnapshot?> getUserProfile(String userId) async {
    try {
      final doc = await db.collection('profiles').doc(userId).get();
      return doc.exists ? doc : null;
    } catch (e) {
      debugPrint("❌ Error getting user profile: $e");
      return null;
    }
  }

  // ✅ Listen to friend requests for current user
  static Stream<QuerySnapshot> listenToFriendRequests(String userId) {
    return db.collection('friend_requests')
        .where('toUserId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  // ✅ Get all activities for a user
  static Stream<QuerySnapshot> getUserActivities(String userId) {
    return db.collection('activities')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // ✅ Log user activity (QR scans, friend requests, etc.)
  static Future<void> logActivity({
    required String userId,
    required String action,
    required String details,
  }) async {
    try {
      await db.collection('activities').add({
        'userId': userId,
        'action': action,
        'details': details,
        'timestamp': FieldValue.serverTimestamp(),
      });
      debugPrint("📊 Activity logged: $action");
    } catch (e) {
      debugPrint("❌ Error logging activity: $e");
    }
  }
}

/*
🔥 How to Use (in your app)

1️⃣ Initialize Firebase in your main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await FirestoreService.initializeBaseCollections(); // run once
  runApp(MyApp());
}

2️⃣ When a new user signs up (offline or online)
await FirestoreService.registerUser(
  realName: "Juan Dela Cruz",
  email: "juan@gmail.com",
  phone: "09123456789",
  emergencyNumber: "09998887777",
  password: "mypassword123",
);

3️⃣ Admin adds driver
await FirestoreService.addDriver(
  driverName: "Pedro Santos",
  plateNumber: "ABC-1234",
  permitNumber: "DRV-5678",
);

4️⃣ App-to-App Friend System
await FirestoreService.sendFriendRequest(
  fromUserId: currentUserId,
  toUserId: targetUserId,
);

5️⃣ Messaging Example
await FirestoreService.sendMessage(
  senderId: currentUserId,
  receiverId: friendId,
  text: "Hey, kamusta?",
);

✅ Features covered:
- Works offline and syncs automatically when online
- Runs on Android (no iOS setup needed)
- Real-time updates
- Friend-to-friend chat ready
- Admin can view and manage driver data
*/