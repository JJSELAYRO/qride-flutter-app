import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import '../models/message.dart';
import 'network_service.dart';
import 'auth_service.dart';
import '../services/hive_box_manager.dart'; // 🔥 NEW: Import HiveBoxManager

class MessageService extends ChangeNotifier {
  static final MessageService _instance = MessageService._internal();

  factory MessageService() => _instance;

  MessageService._internal();

  // Safe Firebase getter that checks if Firebase is initialized
  FirebaseFirestore? get _firestore {
    try {
      firebase_core.Firebase.app();
      return FirebaseFirestore.instance;
    } catch (e) {
      return null;
    }
  }
  final NetworkService _networkService = NetworkService();
  final AuthService _authService = AuthService();

  // 🔥 CRITICAL FIX: Use untyped box to prevent casting errors
  Box? _messageBox;

  List<Message> _messages = [];
  bool _isInitialized = false;

  // Getters
  List<Message> get allMessages => _messages;

  List<Message> get sentMessages =>
      _messages.where((msg) => msg.status == 'sent').toList();

  List<Message> get failedMessages =>
      _messages.where((msg) => msg.status == 'failed').toList();

  List<Message> get pendingMessages =>
      _messages.where((msg) => msg.status == 'pending').toList();
  bool get isInitialized => _isInitialized;

  /// Initialize message service
  Future<void> initialize() async {
    try {
      // 🔥 Use HiveBoxManager to prevent already open/open box errors
      final boxManager = HiveBoxManager();
      _messageBox = boxManager.getExistingBox('messages');

      if (_messageBox == null) {
        debugPrint('MessageService: messages box not available');
      } else {
        await _loadLocalMessages();
      }

      if (_networkService.isConnected && _firestore != null) {
        await _setupFirestoreListeners();
        await _processPendingMessages();
      }

      _isInitialized = true;
      notifyListeners();

      if (kDebugMode) {
        print('MessageService: Initialized successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('MessageService: Error initializing: $e');
      }
      rethrow;
    }
  }

  /// Send emergency message for safety backup (app-to-app)
  Future<MessageResult> sendEmergencyMessage(String recipientId,
      String emergencyContent) async {
    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        return MessageResult.failure('User not authenticated');
      }

      // 🔥 FIXED: Clean emergency content to remove any problematic characters for Firebase
      final cleanedContent = _cleanMessageContentForFirebase(emergencyContent);

      // Create emergency message using existing Message model
      final emergencyMessage = Message(
        id: DateTime
            .now()
            .millisecondsSinceEpoch
            .toString(),
        userId: currentUser.id,
        rideLogId: 'emergency_${DateTime
            .now()
            .millisecondsSinceEpoch}',
        content: cleanedContent,
        // Use cleaned content
        messageType: 'emergency_safety',
        recipient: recipientId,
        status: 'pending',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        isSynced: false,
      );

      // Save locally first
      await _messageBox!.add(emergencyMessage);
      _messages.add(emergencyMessage);

      if (_networkService.isConnected && _firestore != null) {
        try {
          // 🔥 FIXED: Send Firebase-safe message data
          final firebaseSafeData = _createFirebaseSafeMessageData(
              emergencyMessage);

          // Send immediately via Firestore (app-to-app)
          await _firestore!
              .collection('messages')
              .doc(emergencyMessage.id)
              .set(firebaseSafeData);

          // Also add to recipient's inbox
          await _firestore!
              .collection('users')
              .doc(recipientId)
              .collection('messages')
              .doc(emergencyMessage.id)
              .set(firebaseSafeData);

          // Mark as sent and synced
          final updatedMessage = emergencyMessage.copyWith(
            status: 'sent',
            isSynced: true,
            updatedAt: DateTime.now(),
          );
          await updatedMessage.save();

          // Update local list
          final index = _messages.indexWhere((m) =>
          m.id == emergencyMessage.id);
          if (index != -1) {
            _messages[index] = updatedMessage;
          }

          if (kDebugMode) {
            print('Emergency message sent immediately to $recipientId');
          }
        } catch (e) {
          if (kDebugMode) {
            print(
                'Failed to send emergency message immediately, will retry later: $e');
          }
        }
      } else {
        if (kDebugMode) {
          print('Emergency message queued for later delivery to $recipientId');
        }
      }

      notifyListeners();
      return MessageResult.success('Emergency message processed');
    } catch (e) {
      if (kDebugMode) {
        print('MessageService: Error sending emergency message: $e');
      }
      return MessageResult.failure(
          'Failed to send emergency message: ${e.toString()}');
    }
  }

  /// Send emergency message to selected friends (app-to-app)
  Future<Map<String, dynamic>> sendEmergencyMessageToSelectedFriends(
      List<String> selectedFriendIds,
      String emergencyContent) async {
    try {
      final currentUser = _authService.currentUser;
      if (currentUser == null) {
        return {
          'success': false,
          'message': 'User not authenticated',
          'successCount': 0,
          'failureCount': 0,
        };
      }

      if (selectedFriendIds.isEmpty) {
        return {
          'success': false,
          'message': 'No friends selected',
          'successCount': 0,
          'failureCount': 0,
        };
      }

      // 🔥 FIXED: Clean emergency content to remove any problematic characters for Firebase
      final cleanedContent = _cleanMessageContentForFirebase(emergencyContent);

      int successCount = 0;
      int failureCount = 0;
      final List<String> failedFriends = [];

      for (final friendId in selectedFriendIds) {
        try {
          // Create emergency message for this specific friend
          final emergencyMessage = Message(
            id: '${DateTime
                .now()
                .millisecondsSinceEpoch}_$friendId',
            userId: currentUser.id,
            rideLogId: 'emergency_${DateTime
                .now()
                .millisecondsSinceEpoch}',
            content: cleanedContent,
            messageType: 'emergency_safety',
            recipient: friendId,
            status: 'pending',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
            isSynced: false,
          );

          // Save locally first
          if (_messageBox != null) {
            await _messageBox!.add(emergencyMessage);
          }
          _messages.add(emergencyMessage);

          if (_networkService.isConnected && _firestore != null) {
            try {
              // 🔥 FIXED: Send Firebase-safe message data
              final firebaseSafeData = _createFirebaseSafeMessageData(
                  emergencyMessage);

              // Send immediately via Firestore (app-to-app)
              await _firestore!
                  .collection('messages')
                  .doc(emergencyMessage.id)
                  .set(firebaseSafeData);

              // Also add to recipient's inbox
              await _firestore!
                  .collection('users')
                  .doc(friendId)
                  .collection('messages')
                  .doc(emergencyMessage.id)
                  .set(firebaseSafeData);

              // Mark as sent and synced
              final updatedMessage = emergencyMessage.copyWith(
                status: 'sent',
                isSynced: true,
                updatedAt: DateTime.now(),
              );
              await updatedMessage.save();

              // Update local list
              final index = _messages.indexWhere((m) =>
              m.id == emergencyMessage.id);
              if (index != -1) {
                _messages[index] = updatedMessage;
              }

              successCount++;
              if (kDebugMode) {
                print('Emergency message sent successfully to $friendId');
              }
            } catch (e) {
              failureCount++;
              failedFriends.add(friendId);
              if (kDebugMode) {
                print('Failed to send emergency message to $friendId: $e');
              }
            }
          } else {
            // Offline - message will be queued for later
            successCount++;
            if (kDebugMode) {
              print('Emergency message queued for later delivery to $friendId');
            }
          }
        } catch (e) {
          failureCount++;
          failedFriends.add(friendId);
          if (kDebugMode) {
            print('Error creating message for $friendId: $e');
          }
        }
      }

      notifyListeners();

      final totalCount = successCount + failureCount;
      final isFullSuccess = failureCount == 0;
      final isPartialSuccess = successCount > 0 && failureCount > 0;

      String resultMessage;
      if (isFullSuccess) {
        resultMessage = _networkService.isConnected
            ? 'Successfully sent emergency alerts to $successCount friend${successCount ==
            1 ? '' : 's'}'
            : 'Emergency alerts queued for $successCount friend${successCount ==
            1 ? '' : 's'} (will send when online)';
      } else if (isPartialSuccess) {
        resultMessage = 'Sent to $successCount friend${successCount == 1
            ? ''
            : 's'}, failed to send to $failureCount friend${failureCount == 1
            ? ''
            : 's'}';
      } else {
        resultMessage =
        'Failed to send emergency alerts to all selected friends';
      }

      return {
        'success': isFullSuccess || isPartialSuccess,
        'message': resultMessage,
        'successCount': successCount,
        'failureCount': failureCount,
        'failedFriends': failedFriends,
        'totalCount': totalCount,
      };
    } catch (e) {
      if (kDebugMode) {
        print(
            'MessageService: Error sending emergency messages to selected friends: $e');
      }
      return {
        'success': false,
        'message': 'Failed to send emergency messages: ${e.toString()}',
        'successCount': 0,
        'failureCount': selectedFriendIds.length,
        'failedFriends': selectedFriendIds,
        'totalCount': selectedFriendIds.length,
      };
    }
  }

  /// Load local messages from Hive
  Future<void> _loadLocalMessages() async {
    if (_messageBox == null) {
      debugPrint('MessageService: No message box available for loading');
      return;
    }

    try {
      final localMessages = _messageBox!.values.cast<Message>().toList();
      _messages = localMessages;
      _messages.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      notifyListeners();

      if (kDebugMode) {
        print('MessageService: Loaded ${_messages
            .length} messages from local storage');
      }
    } catch (e) {
      if (kDebugMode) {
        print('MessageService: Error loading local messages: $e');
      }
      // Initialize empty list if loading fails
      _messages = [];
    }
  }

  /// Setup Firestore real-time listeners
  Future<void> _setupFirestoreListeners() async {
    final currentUser = _authService.currentUser;
    if (currentUser == null || _firestore == null) return;

    try {
      // Listen for incoming messages with proper error handling
      _firestore!
          .collection('users')
          .doc(currentUser.id)
          .collection('messages')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen(
            (snapshot) {
          _handleIncomingMessages(snapshot);
        },
        onError: (error) {
          _handleFirestoreStreamError(error);
        },
        cancelOnError: false, // Keep the stream alive
      );

      if (kDebugMode) {
        print('MessageService: Firestore listeners setup');
      }
    } catch (e) {
      if (kDebugMode) {
        print('MessageService: Error setting up listeners: $e');
      }
      _handleFirestoreStreamError(e);
    }
  }

  /// Handle incoming messages from Firestore
  void _handleIncomingMessages(QuerySnapshot snapshot) {
    try {
      for (final change in snapshot.docChanges) {
        final data = change.doc.data() as Map<String, dynamic>;
        final message = Message.fromJson(data);

        switch (change.type) {
          case DocumentChangeType.added:
            if (!_messages.any((m) => m.id == message.id)) {
              _messages.add(message);
              _messageBox!.add(message);
            }
            break;
          case DocumentChangeType.modified:
            final index = _messages.indexWhere((m) => m.id == message.id);
            if (index != -1) {
              _messages[index] = message;
              _messages[index].save();
            }
            break;
          case DocumentChangeType.removed:
            _messages.removeWhere((m) => m.id == message.id);
            break;
        }
      }

      _messages.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('MessageService: Error handling incoming messages: $e');
      }
    }
  }

  /// Handle Firestore stream errors gracefully
  void _handleFirestoreStreamError(dynamic error) {
    final errorString = error.toString().toLowerCase();

    if (errorString.contains('permission-denied') ||
        errorString.contains('permission_denied')) {
      if (kDebugMode) {
        print(
            '🔒 MessageService: Firestore permission denied - working offline');
        print('💡 Solution: Update Firestore security rules and redeploy');
      }
    } else if (errorString.contains('unauthenticated')) {
      if (kDebugMode) {
        print('🔐 MessageService: User not authenticated - working offline');
      }
    } else if (errorString.contains('network') ||
        errorString.contains('unavailable')) {
      if (kDebugMode) {
        print('📱 MessageService: Network error - working offline');
      }
    } else {
      if (kDebugMode) {
        print('❌ MessageService: Firestore stream error: $error');
      }
    }

    // Continue working with local data only
    notifyListeners();
  }

  /// Process pending messages (retry failed sends)
  Future<void> _processPendingMessages() async {
    try {
      final pendingMsgs = pendingMessages;
      if (pendingMsgs.isEmpty) return;

      if (kDebugMode) {
        print('MessageService: Processing ${pendingMsgs
            .length} pending messages');
      }

      for (final message in pendingMsgs) {
        try {
          if (message.messageType == 'emergency_safety') {
            // Retry emergency message
            await _retryEmergencyMessage(message);
          }
          // Add other message types as needed
        } catch (e) {
          if (kDebugMode) {
            print(
                'MessageService: Failed to process message ${message.id}: $e');
          }
        }
      }

      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('MessageService: Error processing pending messages: $e');
      }
    }
  }

  /// Retry emergency message delivery
  Future<void> _retryEmergencyMessage(Message message) async {
    try {
      if (_firestore == null) throw Exception('Firebase not initialized');

      // 🔥 FIXED: Send Firebase-safe message data
      final firebaseSafeData = _createFirebaseSafeMessageData(message);

      await _firestore!
          .collection('messages')
          .doc(message.id)
          .set(firebaseSafeData);

      await _firestore!
          .collection('users')
          .doc(message.recipient)
          .collection('messages')
          .doc(message.id)
          .set(firebaseSafeData);

      // Mark as sent
      final updatedMessage = message.copyWith(
        status: 'sent',
        isSynced: true,
        updatedAt: DateTime.now(),
      );
      await updatedMessage.save();

      // Update local list
      final index = _messages.indexWhere((m) => m.id == message.id);
      if (index != -1) {
        _messages[index] = updatedMessage;
      }

      if (kDebugMode) {
        print('Successfully retried emergency message ${message.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Failed to retry emergency message ${message.id}: $e');
      }
      rethrow;
    }
  }

  /// Sync pending messages to Firebase
  Future<void> syncPendingMessages() async {
    if (!_networkService.isConnected || _firestore == null) return;

    await _processPendingMessages();
  }

  /// Get messages for a specific conversation
  List<Message> getConversation(String otherUserId) {
    final currentUser = _authService.currentUser;
    if (currentUser == null) return [];

    return _messages.where((message) =>
    (message.userId == currentUser.id && message.recipient == otherUserId) ||
        (message.userId == otherUserId && message.recipient == currentUser.id)
    ).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  /// Get messages for a specific ride
  List<Message> getMessagesForRide(String rideLogId) {
    return allMessages.where((msg) => msg.rideLogId == rideLogId).toList();
  }

  /// Get messages by status
  List<Message> getMessagesByStatus(String status) {
    return allMessages.where((msg) => msg.status == status).toList();
  }

  /// Delete message
  Future<void> deleteMessage(Message message) async {
    try {
      await message.delete();
      _messages.removeWhere((m) => m.id == message.id);
      notifyListeners();

      if (kDebugMode) {
        print('MessageService: Message deleted: ${message.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('MessageService: Error deleting message: $e');
      }
    }
  }

  /// Clear all messages (for testing)
  Future<void> clearAllMessages() async {
    try {
      await _messageBox!.clear();
      _messages.clear();
      notifyListeners();

      if (kDebugMode) {
        print('MessageService: All messages cleared');
      }
    } catch (e) {
      if (kDebugMode) {
        print('MessageService: Error clearing messages: $e');
      }
    }
  }

  /// Get message statistics
  Map<String, int> get messageStatistics {
    return {
      'total': allMessages.length,
      'sent': sentMessages.length,
      'failed': failedMessages.length,
      'pending': pendingMessages.length,
      'sms': allMessages
          .where((msg) => msg.messageType == 'sms')
          .length,
      'app_chat': allMessages
          .where((msg) => msg.messageType == 'app_chat')
          .length,
      'emergency_safety': allMessages
          .where((msg) => msg.messageType == 'emergency_safety')
          .length,
    };
  }
}

/// 🔥 NEW: Clean message content to be Firebase-safe
String _cleanMessageContentForFirebase(String content) {
  // Remove or replace problematic characters that might cause Firebase issues
  String cleaned = content
  // Remove problematic Unicode characters
      .replaceAll(RegExp(r'[^\x00-\x7F]'), '') // Remove non-ASCII
  // Replace common problematic characters
      .replaceAll('🚨', '*** ALERT ***')
      .replaceAll('📱', '[MOBILE]')
      .replaceAll('🔔', '[NOTIFICATION]')
      .replaceAll('⚡', '[URGENT]')
      .replaceAll('🚗', '[VEHICLE]')
      .replaceAll('📍', '[LOCATION]')
      .replaceAll('⏰', '[TIME]')
      .replaceAll('🔒', '[SECURE]')
  // Remove any remaining emojis
      .replaceAll(RegExp(r'[^\u0000-\u007F]'), '')
  // Clean up multiple spaces and newlines
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  // Ensure content isn't empty after cleaning
  if (cleaned.isEmpty) {
    cleaned = 'Emergency alert from QRide user';
  }

  return cleaned;
}

/// 🔥 NEW: Create Firebase-safe message data
Map<String, dynamic> _createFirebaseSafeMessageData(Message message) {
  return {
    'id': message.id,
    'userId': message.userId,
    'rideLogId': message.rideLogId,
    'content': _cleanMessageContentForFirebase(message.content),
    'messageType': message.messageType,
    'recipient': message.recipient,
    'status': message.status,
    'createdAt': Timestamp.fromDate(message.createdAt),
    'updatedAt': Timestamp.fromDate(message.updatedAt),
    'isSynced': message.isSynced,
    // Add metadata for tracking
    'cleanedForFirebase': true,
    'originalLength': message.content.length,
  };
}

class MessageResult {
  final bool success;
  final String message;

  const MessageResult._({required this.success, required this.message});

  factory MessageResult.success(String message) =>
      MessageResult._(success: true, message: message);

  factory MessageResult.failure(String message) =>
      MessageResult._(success: false, message: message);
}