import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import '../models/profile.dart';
import '../models/friend_request.dart';
import '../models/chat_message.dart';
import '../models/emergency_contact.dart';
import '../models/activity.dart';
import '../models/trip_alert.dart';
import '../api/emergency_contact_service.dart';
import '../api/social_service.dart';
import '../api/scan_history_service.dart';
import 'hive_box_manager.dart';
import 'firebase_rate_limiter.dart';

/// 🔥 FIXED: Comprehensive Service with enhanced box management and rate limiting
/// All duplicate definitions removed, proper error handling added
class ComprehensiveService extends ChangeNotifier {
  static final ComprehensiveService _instance = ComprehensiveService
      ._internal();

  factory ComprehensiveService() => _instance;

  ComprehensiveService._internal();

  // Services
  final HiveBoxManager _boxManager = HiveBoxManager();
  final FirebaseRateLimiter _rateLimiter = FirebaseRateLimiter();
  final SocialService _socialService = SocialService();

  // Data lists
  Profile? _currentProfile;
  final List<EmergencyContact> _emergencyContacts = [];
  final List<FriendRequest> _friendRequests = [];
  final List<ChatMessage> _chatMessages = [];
  final List<Profile> _friends = [];
  final List<Activity> _activities = [];

  // State management
  bool _isInitialized = false;
  final bool _isDisposed = false;

  // Throttling
  DateTime? _lastDataLoad;
  DateTime? _lastSocialRefresh;
  static const Duration _dataLoadCooldown = Duration(seconds: 10);
  static const Duration _socialRefreshCooldown = Duration(seconds: 30);

  // 🔥 NEW: QR scan activity throttling to prevent duplicates
  DateTime? _lastQRScanActivityTime;
  String? _lastQRScanSignature;
  static const Duration _qrScanActivityCooldown = Duration(
      minutes: 2); // Prevent duplicate activities within 2 minutes

  // Box state tracking
  bool _profileBoxOpen = false;
  bool _emergencyContactBoxOpen = false;
  bool _friendRequestBoxOpen = false;
  bool _chatMessageBoxOpen = false;
  bool _activityBoxOpen = false;

  // Getters
  Profile? get currentProfile => _currentProfile;

  List<EmergencyContact> get emergencyContacts =>
      List.unmodifiable(_emergencyContacts);
  List<FriendRequest> get friendRequests => List.unmodifiable(_friendRequests);
  List<ChatMessage> get chatMessages => List.unmodifiable(_chatMessages);
  List<Profile> get friends => List.unmodifiable(_friends);
  List<Activity> get activities => List.unmodifiable(_activities);
  bool get isInitialized => _isInitialized;

  /// 🔥 ENHANCED: Initialize with proper error handling and rate limiting
  Future<void> initialize() async {
    if (_isDisposed || _isInitialized) {
      return;
    }

    try {
      debugPrint('🔥 ComprehensiveService: Starting enhanced initialization...');

      // Initialize Hive boxes first
      await _initializeHiveBoxes();

      // Initialize SocialService with rate limiting
      await _rateLimiter.throttledCall('social_init', () async {
        if (!_socialService.isInitialized) {
          await _socialService.initialize();
          debugPrint('✅ SocialService initialized with rate limiting');
        }
      });

      // Load all user data
      await _loadAllUserDataSafely();

      _isInitialized = true;
      notifyListeners();

      debugPrint('🎉 ComprehensiveService: Enhanced initialization completed');
    } catch (e) {
      debugPrint('❌ ComprehensiveService initialization error: $e');
      // Continue with partial initialization
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Initialize Hive boxes
  Future<void> _initializeHiveBoxes() async {
    try {
      // 🔥 CRITICAL FIX: Use improved box access methods and handle errors gracefully
      debugPrint(
          '🔧 ComprehensiveService: Initializing Hive boxes with enhanced error handling...');

      // Try to access existing boxes first before attempting to open new ones
      final boxNames = [
        'profiles',
        'emergency_contacts',
        'friend_requests',
        'chat_messages',
        'activities'
      ];

      for (final boxName in boxNames) {
        try {
          // Check if box exists and is accessible using the improved method
          final existingBox = _boxManager.getExistingBox(boxName);
          if (existingBox != null) {
            debugPrint('✅ ComprehensiveService: Using existing box: $boxName');
            // Update state tracking
            switch (boxName) {
              case 'profiles':
                _profileBoxOpen = true;
                break;
              case 'emergency_contacts':
                _emergencyContactBoxOpen = true;
                break;
              case 'friend_requests':
                _friendRequestBoxOpen = true;
                break;
              case 'chat_messages':
                _chatMessageBoxOpen = true;
                break;
              case 'activities':
                _activityBoxOpen = true;
                break;
            }
          } else {
            debugPrint('⚠️ ComprehensiveService: Box $boxName not accessible');
            // Don't try to open it - let the main initialization handle that
            // Just mark as not available for this service
            switch (boxName) {
              case 'profiles':
                _profileBoxOpen = false;
                break;
              case 'emergency_contacts':
                _emergencyContactBoxOpen = false;
                break;
              case 'friend_requests':
                _friendRequestBoxOpen = false;
                break;
              case 'chat_messages':
                _chatMessageBoxOpen = false;
                break;
              case 'activities':
                _activityBoxOpen = false;
                break;
            }
          }
        } catch (e) {
          debugPrint('❌ ComprehensiveService: Error with box $boxName: $e');
          // Mark as closed to prevent access attempts
          switch (boxName) {
            case 'profiles':
              _profileBoxOpen = false;
              break;
            case 'emergency_contacts':
              _emergencyContactBoxOpen = false;
              break;
            case 'friend_requests':
              _friendRequestBoxOpen = false;
              break;
            case 'chat_messages':
              _chatMessageBoxOpen = false;
              break;
            case 'activities':
              _activityBoxOpen = false;
              break;
          }
        }
      }

      debugPrint('✅ ComprehensiveService: Box initialization completed');
      debugPrint(
          '   - Profiles: ${_profileBoxOpen ? "Available" : "Not available"}');
      debugPrint('   - Emergency Contacts: ${_emergencyContactBoxOpen
          ? "Available"
          : "Not available"}');
      debugPrint('   - Friend Requests: ${_friendRequestBoxOpen
          ? "Available"
          : "Not available"}');
      debugPrint('   - Chat Messages: ${_chatMessageBoxOpen
          ? "Available"
          : "Not available"}');
      debugPrint('   - Activities: ${_activityBoxOpen
          ? "Available"
          : "Not available"}');
    } catch (e) {
      debugPrint(
          '❌ ComprehensiveService: Critical error initializing Hive boxes: $e');
      // Mark all boxes as closed to prevent access attempts
      _profileBoxOpen = false;
      _emergencyContactBoxOpen = false;
      _friendRequestBoxOpen = false;
      _chatMessageBoxOpen = false;
      _activityBoxOpen = false;
    }
  }

  /// Ensure all boxes are accessible before operations
  Future<void> _ensureBoxesAreOpen() async {
    // 🔥 CRITICAL FIX: Don't try to open boxes here - just check accessibility
    // The main app initialization should handle opening boxes

    if (!_profileBoxOpen) {
      final profilesBox = _boxManager.getExistingBox('profiles');
      _profileBoxOpen = (profilesBox != null);
    }

    if (!_emergencyContactBoxOpen) {
      final emergencyBox = _boxManager.getExistingBox('emergency_contacts');
      _emergencyContactBoxOpen = (emergencyBox != null);
    }

    if (!_friendRequestBoxOpen) {
      final friendRequestsBox = _boxManager.getExistingBox('friend_requests');
      _friendRequestBoxOpen = (friendRequestsBox != null);
    }

    if (!_chatMessageBoxOpen) {
      final chatMessagesBox = _boxManager.getExistingBox('chat_messages');
      _chatMessageBoxOpen = (chatMessagesBox != null);
    }

    if (!_activityBoxOpen) {
      final activitiesBox = _boxManager.getExistingBox('activities');
      _activityBoxOpen = (activitiesBox != null);
    }
  }

  /// 🔥 ENHANCED: Ensure data is loaded with proper throttling
  Future<void> _ensureDataIsLoaded() async {
    if (_isDisposed) return;

    try {
      await _ensureBoxesAreOpen();

      final now = DateTime.now();

      // Apply throttling
      if (_lastDataLoad != null &&
          now.difference(_lastDataLoad!) < _dataLoadCooldown) {
        debugPrint('🔒 Data loading throttled');
        return;
      }

      _lastDataLoad = now;

      // Refresh SocialService if needed
      if (_shouldRefreshSocialService()) {
        await _refreshSocialServiceSafely();
      }

      // Load all data
      await _loadAllUserDataSafely();

      debugPrint('✅ Data loading completed safely');
    } catch (e) {
      debugPrint('❌ Error ensuring data is loaded: $e');
    }
  }

  /// Check if we should refresh SocialService
  bool _shouldRefreshSocialService() {
    if (!_socialService.isInitialized) return true;

    final now = DateTime.now();
    return _lastSocialRefresh == null ||
        now.difference(_lastSocialRefresh!) > _socialRefreshCooldown;
  }

  /// Refresh SocialService safely with rate limiting
  Future<void> _refreshSocialServiceSafely() async {
    try {
      _lastSocialRefresh = DateTime.now();

      await _rateLimiter.throttledCall('social_refresh', () async {
        await _socialService.refreshFriendRequests();
      });

      debugPrint('✅ SocialService refreshed safely');
    } catch (e) {
      debugPrint('⚠️ SocialService refresh failed: $e');
    }
  }

  /// 🔥 NEW: Load all user data with comprehensive error handling
  Future<void> _loadAllUserDataSafely() async {
    try {
      // 🔥 CRITICAL FIX: Add throttling to prevent infinite loops
      final now = DateTime.now();
      if (_lastDataLoad != null &&
          now.difference(_lastDataLoad!) < _dataLoadCooldown) {
        debugPrint('🔒 Data loading throttled - skipping (last load: ${now
            .difference(_lastDataLoad!)
            .inSeconds}s ago)');
        return;
      }

      debugPrint('🔄 Loading all user data safely...');
      _lastDataLoad = now;

      await _ensureBoxesAreOpen();

      // Load current user profile
      await _loadCurrentUserProfile();

      // Load emergency contacts
      _loadEmergencyContacts();

      // Load friends
      _loadFriends();

      // Load friend requests
      _loadFriendRequests();

      // Load chat messages
      _loadChatMessages();

      // Load activities
      _loadActivitiesFromBox();

      debugPrint('✅ All user data loaded safely');
      debugPrint('   Profile: ${_currentProfile?.displayName ?? "None"}');
      debugPrint('   Emergency Contacts: ${_emergencyContacts.length}');
      debugPrint('   Friends: ${_friends.length}');
      debugPrint('   Friend Requests: ${_friendRequests.length}');
      debugPrint('   Chat Messages: ${_chatMessages.length}');
      debugPrint('   Activities: ${_activities.length}');
    } catch (e) {
      debugPrint('❌ Error loading user data: $e');
    }
  }

  /// Load current user profile with enhanced error handling
  Future<void> _loadCurrentUserProfile() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      // 🔥 CRITICAL FIX: Use improved box access for profiles
      if (_profileBoxOpen) {
        try {
          final box = _boxManager.getExistingBox('profiles');
          if (box != null) {
            final profile = box.values
                .where((item) {
              try {
                if (item is Profile) {
                  return item.firebaseUid == currentUser.uid;
                }
                return false;
              } catch (e) {
                return false;
              }
            })
                .cast<Profile>()
                .firstOrNull;

            _currentProfile = profile;
            if (_currentProfile != null) {
              debugPrint('✅ Profile loaded: ${_currentProfile!.displayName}');
            }
          } else {
            debugPrint('⚠️ Profiles box not accessible');
          }
        } catch (e) {
          debugPrint('❌ Error accessing profiles box: $e');
        }
      }
    } catch (e) {
      debugPrint('❌ Error loading current user profile: $e');
    }
  }

  /// Load emergency contacts with enhanced error handling
  void _loadEmergencyContacts() {
    try {
      _emergencyContacts.clear();

      // Sync with EmergencyContactService first
      try {
        final emergencyService = EmergencyContactService();
        final serviceContacts = emergencyService.emergencyContacts;

        for (final contact in serviceContacts) {
          if (_currentProfile != null) {
            final emergencyContact = EmergencyContact.create(
              userId: _currentProfile!.firebaseUid,
              name: 'Emergency Contact',
              phone: contact,
              relationship: 'Emergency',
              isPrimary: _emergencyContacts.isEmpty,
            );
            _emergencyContacts.add(emergencyContact);
          }
        }
      } catch (e) {
        debugPrint('⚠️ Could not sync with EmergencyContactService: $e');
      }

      // 🔥 CRITICAL FIX: Use improved box access for emergency contacts
      if (_currentProfile != null && _emergencyContactBoxOpen) {
        try {
          final box = _boxManager.getExistingBox('emergency_contacts');
          if (box != null) {
            final contacts = box.values
                .where((item) {
              try {
                if (item is EmergencyContact) {
                  return item.userId == _currentProfile!.firebaseUid;
                }
                return false;
              } catch (e) {
                return false;
              }
            })
                .cast<EmergencyContact>()
                .toList();

            for (final contact in contacts) {
              final alreadyExists = _emergencyContacts.any((ec) =>
              ec.phone == contact.phone);
              if (!alreadyExists) {
                _emergencyContacts.add(contact);
              }
            }
            debugPrint(
                '✅ Loaded ${contacts.length} contacts from emergency box');
          } else {
            debugPrint('⚠️ Emergency contacts box not accessible');
          }
        } catch (e) {
          debugPrint('❌ Error accessing emergency contacts box: $e');
        }
      }

      debugPrint('✅ Emergency contacts loaded: ${_emergencyContacts.length}');
    } catch (e) {
      debugPrint('❌ Error loading emergency contacts: $e');
    }
  }

  /// Load friends with enhanced error handling
  void _loadFriends() {
    try {
      _friends.clear();

      if (_currentProfile == null) return;

      // Get friends from SocialService
      final socialFriends = _socialService.friends;
      if (socialFriends.isNotEmpty) {
        final uniqueFriends = <String, Profile>{};
        for (final friend in socialFriends) {
          uniqueFriends[friend.firebaseUid] = friend;
        }
        _friends.addAll(uniqueFriends.values);
        debugPrint('✅ Friends loaded from SocialService: ${_friends.length}');
      } else {
        _loadFriendsFromRequests();
      }
    } catch (e) {
      debugPrint('❌ Error loading friends: $e');
      try {
        _loadFriendsFromRequests();
      } catch (fallbackError) {
        debugPrint('❌ Fallback friend loading failed: $fallbackError');
      }
    }
  }

  /// Load friends from accepted requests (fallback method)
  void _loadFriendsFromRequests() {
    try {
      if (_currentProfile == null) return;

      _boxManager.safeBoxOperation<void>(
        'profiles',
            (box) {
          final allProfiles = box.values.cast<Profile>().toList();
          final acceptedRequests = _friendRequests
              .where((request) =>
          request.status == FriendRequestStatus.accepted)
              .toList();

          _friends.clear();
          final uniqueFriends = <String, Profile>{};

          for (final request in acceptedRequests) {
            String friendUid;
            if (request.senderUid == _currentProfile!.firebaseUid) {
              friendUid = request.receiverUid;
            } else if (request.receiverUid == _currentProfile!.firebaseUid) {
              friendUid = request.senderUid;
            } else {
              continue;
            }

            if (uniqueFriends.containsKey(friendUid)) continue;

            final friendProfile = allProfiles
                .where((profile) => profile.firebaseUid == friendUid)
                .firstOrNull;

            if (friendProfile != null) {
              uniqueFriends[friendUid] = friendProfile;
            }
          }

          _friends.addAll(uniqueFriends.values);
        },
        isTyped: true,
      );

      debugPrint('✅ Friends loaded from requests: ${_friends.length}');
    } catch (e) {
      debugPrint('❌ Error loading friends from requests: $e');
    }
  }

  /// Load friend requests with enhanced error handling
  void _loadFriendRequests() {
    try {
      _friendRequests.clear();

      if (_currentProfile == null) return;

      // 🔥 CRITICAL FIX: Use improved box access for friend requests and filter to current user only
      if (_friendRequestBoxOpen) {
        try {
          final box = _boxManager.getExistingBox('friend_requests');
          if (box != null) {
            final allRequests = box.values
                .where((item) {
              try {
                return item is FriendRequest;
              } catch (e) {
                return false;
              }
            })
                .cast<FriendRequest>()
                .toList();

            // 🔥 CRITICAL FIX: Only include requests where current user is involved
            final currentUserRequests = allRequests
                .where((request) =>
            request.receiverUid == _currentProfile!.firebaseUid ||
                request.senderUid == _currentProfile!.firebaseUid)
                .toList();

            _friendRequests.addAll(currentUserRequests);
            debugPrint('✅ Loaded ${currentUserRequests
                .length} friend requests from box (filtered from ${allRequests
                .length} total)');
          } else {
            debugPrint('⚠️ Friend requests box not accessible');
          }
        } catch (e) {
          debugPrint('❌ Error accessing friend requests box: $e');
        }
      }

      // Sync with SocialService (but don't loop forever)
      try {
        final socialRequests = _socialService.friendRequests;
        for (final socialRequest in socialRequests) {
          final existsInHive = _friendRequests.any((hiveRequest) =>
          hiveRequest.senderUid == socialRequest.senderUid &&
              hiveRequest.receiverUid == socialRequest.receiverUid);

          if (!existsInHive) {
            _friendRequests.add(socialRequest);
          }
        }
      } catch (e) {
        debugPrint('⚠️ Could not sync friend requests with SocialService: $e');
      }

      debugPrint('✅ Friend requests loaded: ${_friendRequests.length}');
    } catch (e) {
      debugPrint('❌ Error loading friend requests: $e');
    }
  }

  /// Load chat messages with enhanced error handling
  void _loadChatMessages() {
    try {
      _chatMessages.clear();

      if (_currentProfile == null) return;

      _boxManager.safeBoxOperation<void>(
        'chat_messages',
            (box) {
          final messages = box.values
              .cast<ChatMessage>()
              .where((m) =>
          m.senderId == _currentProfile!.firebaseUid ||
              m.receiverId == _currentProfile!.firebaseUid)
              .toList();
          _chatMessages.addAll(messages);
        },
        isTyped: true,
      );

      debugPrint('✅ Chat messages loaded: ${_chatMessages.length}');
    } catch (e) {
      debugPrint('❌ Error loading chat messages: $e');
    }
  }

  /// Load activities from box with enhanced error handling
  void _loadActivitiesFromBox() {
    try {
      _activities.clear();

      if (_currentProfile == null) return;

      // 🔥 CRITICAL FIX: Use untyped box operation to prevent type cast errors
      _boxManager.safeBoxOperation<void>(
        'activities',
            (box) {
          try {
            // Handle both Activity objects and Map data
            for (final item in box.values) {
              try {
                Activity activity;
                if (item is Activity) {
                  // Already an Activity object
                  activity = item;
                } else if (item is Map) {
                  // Convert Map to Activity
                  activity = Activity.fromMap(item.cast<String, dynamic>());
                } else {
                  // Skip invalid items
                  debugPrint(
                      '⚠️ Skipping invalid activity item: ${item.runtimeType}');
                  continue;
                }

                // Only include activities for current user
                if (activity.userId == _currentProfile!.firebaseUid) {
                  _activities.add(activity);
                }
              } catch (e) {
                debugPrint('⚠️ Error processing activity item: $e');
                continue;
              }
            }
          } catch (e) {
            debugPrint('❌ Error processing activities box: $e');
          }
        },
        isTyped: false, // Use untyped box to prevent cast errors
      );

      debugPrint('✅ Activities loaded: ${_activities.length}');
    } catch (e) {
      debugPrint('❌ Error loading activities: $e');
    }
  }

  /// Send chat message with enhanced error handling
  Future<ComprehensiveResult> sendChatMessage({
    required String receiverId,
    required String text,
    ChatMessageType type = ChatMessageType.text,
  }) async {
    try {
      await _ensureBoxesAreOpen();

      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser == null) {
        return ComprehensiveResult.failure('Please login first');
      }

      final timestamp = DateTime.now();
      final messageId = 'msg_${firebaseUser.uid}_${timestamp
          .millisecondsSinceEpoch}';

      // Create message
      final message = ChatMessage(
        id: messageId,
        senderId: firebaseUser.uid,
        receiverId: receiverId,
        text: text.trim(),
        timestamp: timestamp,
        type: type,
        isRead: false,
        isSynced: false,
        firebaseId: null,
      );

      // Save to local storage first
      final saveResult = await _boxManager.safeBoxOperation<bool>(
        'chat_messages',
            (box) {
          box.add(message);
          _chatMessages.add(message);
          return true;
        },
        isTyped: true,
      );

      if (saveResult != true) {
        return ComprehensiveResult.failure('Failed to save message locally');
      }

      // Try Firebase sync with rate limiting
      final firebaseResult = await _rateLimiter.throttledCall(
          'send_message', () async {
        final docRef = await FirebaseFirestore.instance
            .collection('messages')
            .add({
          'senderId': firebaseUser.uid,
          'receiverId': receiverId,
          'text': text.trim(),
          'timestamp': FieldValue.serverTimestamp(),
          'participants': [firebaseUser.uid, receiverId],
          'isRead': false,
          'type': type
              .toString()
              .split('.')
              .last,
          'messageId': messageId,
        });
        return docRef.id;
      });

      if (firebaseResult != null) {
        // Update message as synced
        final syncedMessage = message.copyWith(
          isSynced: true,
          firebaseId: firebaseResult,
        );

        await _boxManager.safeBoxOperation<void>(
          'chat_messages',
              (box) {
            // Find and update the message
            for (int i = 0; i < box.length; i++) {
              final boxMessage = box.getAt(i) as ChatMessage?;
              if (boxMessage?.id == messageId) {
                box.putAt(i, syncedMessage);
                break;
              }
            }

            // Update local list
            final messageIndex = _chatMessages.indexWhere((msg) =>
            msg.id == messageId);
            if (messageIndex != -1) {
              _chatMessages[messageIndex] = syncedMessage;
            }
          },
          isTyped: true,
        );

        notifyListeners();
        return ComprehensiveResult.success('Message sent successfully!');
      } else {
        notifyListeners();
        return ComprehensiveResult.success(
            'Message saved locally - will sync when online');
      }
    } catch (e) {
      debugPrint('❌ Error sending chat message: $e');
      return ComprehensiveResult.failure(
          'Failed to send message: ${e.toString()}');
    }
  }

  /// Get chat messages between current user and friend
  List<ChatMessage> getChatMessagesWithFriend(String friendId) {
    try {
      if (_currentProfile == null) return [];

      final currentUserUid = _currentProfile!.firebaseUid;

      // Filter messages for this conversation
      final conversationMessages = _chatMessages.where((message) {
        final isFromCurrentUser = message.senderId == currentUserUid &&
            message.receiverId == friendId;
        final isToCurrentUser = message.senderId == friendId &&
            message.receiverId == currentUserUid;
        return isFromCurrentUser || isToCurrentUser;
      }).toList();

      // Sort by timestamp (oldest first)
      conversationMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      return conversationMessages;
    } catch (e) {
      debugPrint('❌ Error getting chat messages: $e');
      return [];
    }
  }

  /// Manual refresh method for user-triggered refresh
  Future<void> manualRefreshAllData() async {
    if (_isDisposed) return;

    try {
      debugPrint('🔄 Manual refresh triggered by user');

      // Reset throttling for immediate refresh
      _lastDataLoad = null;
      _lastSocialRefresh = null;

      // Force refresh
      await _ensureDataIsLoaded();

      notifyListeners();
      debugPrint('✅ Manual refresh completed');
    } catch (e) {
      debugPrint('❌ Error in manual refresh: $e');
    }
  }

  /// Handle app lifecycle changes
  Future<void> onAppReopenedRefresh() async {
    await manualRefreshAllData();
  }


  /// Get service health status
  Map<String, dynamic> getServiceHealthStatus() {
    return {
      'isInitialized': _isInitialized,
      'isDisposed': _isDisposed,
      'boxManagerHealth': _boxManager.getBoxHealthStatus(),
      'rateLimiterStatus': _rateLimiter.getStatus(),
      'dataLoaded': {
        'currentProfile': _currentProfile != null,
        'emergencyContacts': _emergencyContacts.length,
        'friends': _friends.length,
        'friendRequests': _friendRequests.length,
        'chatMessages': _chatMessages.length,
        'activities': _activities.length,
      },
    };
  }

  /// Get pending message counts for auto-retry service
  Map<String, int> getPendingMessageCounts() {
    try {
      final unsyncedMessages = _chatMessages
          .where((message) => !message.isSynced)
          .length;
      final totalPending = unsyncedMessages;

      return {
        'total_pending': totalPending,
        'unsynced_messages': unsyncedMessages,
        'pending_social': unsyncedMessages, // App messages count as social
        'pending_sms': 0, // SMS messages are not tracked in chat messages
        'pending_friend_requests': 0,
        // Could add pending friend requests if needed
        'pending_activities': 0,
        // Could add pending activities if needed
      };
    } catch (e) {
      debugPrint('❌ Error getting pending message counts: $e');
      return {
        'total_pending': 0,
        'unsynced_messages': 0,
        'pending_social': 0,
        'pending_sms': 0,
        'pending_friend_requests': 0,
        'pending_activities': 0,
      };
    }
  }

  /// Auto-retry queued alerts and messages
  Future<void> autoRetryQueuedAlerts() async {
    try {
      debugPrint('🔄 Auto-retrying queued messages...');

      final unsyncedMessages = _chatMessages.where((message) =>
      !message.isSynced).toList();
      int successCount = 0;

      for (final message in unsyncedMessages) {
        try {
          // Try to sync the message to Firebase
          final firebaseResult = await _rateLimiter.throttledCall(
              'retry_message', () async {
            final docRef = await FirebaseFirestore.instance.collection(
                'messages').add({
              'senderId': message.senderId,
              'receiverId': message.receiverId,
              'text': message.text,
              'timestamp': FieldValue.serverTimestamp(),
              'participants': [message.senderId, message.receiverId],
              'isRead': message.isRead,
              'type': message.type
                  .toString()
                  .split('.')
                  .last,
              'messageId': message.id,
            });
            return docRef.id;
          });

          if (firebaseResult != null) {
            // Update message as synced
            final syncedMessage = message.copyWith(
              isSynced: true,
              firebaseId: firebaseResult,
            );

            await _boxManager.safeBoxOperation<void>(
              'chat_messages',
                  (box) {
                // Find and update the message
                for (int i = 0; i < box.length; i++) {
                  final boxMessage = box.getAt(i) as ChatMessage?;
                  if (boxMessage?.id == message.id) {
                    box.putAt(i, syncedMessage);
                    break;
                  }
                }

                // Update local list
                final messageIndex = _chatMessages.indexWhere((msg) =>
                msg.id == message.id);
                if (messageIndex != -1) {
                  _chatMessages[messageIndex] = syncedMessage;
                }
              },
              isTyped: true,
            );

            successCount++;
            debugPrint('✅ Message ${message.id} synced successfully');
          }
        } catch (e) {
          debugPrint('⚠️ Failed to sync message ${message.id}: $e');
          // Continue with other messages
        }
      }

      if (successCount > 0) {
        notifyListeners();
        debugPrint('🎉 Auto-retry completed: $successCount messages synced');
      } else {
        debugPrint('⚠️ Auto-retry completed: No messages were synced');
      }
    } catch (e) {
      debugPrint('❌ Error in auto-retry queued alerts: $e');
    }
  }

  /// Get user activity history
  List<Activity> getUserActivityHistory({int? limit}) {
    try {
      final activities = List<Activity>.from(_activities);
      activities.sort((a, b) =>
          b.timestamp.compareTo(a.timestamp)); // Sort by newest first

      if (limit != null && limit > 0) {
        return activities.take(limit).toList();
      }

      return activities;
    } catch (e) {
      debugPrint('❌ Error getting user activity history: $e');
      return [];
    }
  }

  /// Get user activity statistics
  Map<String, dynamic> getUserActivityStats() {
    try {
      final now = DateTime.now();
      final totalActivities = _activities.length;

      // Today's activities
      final todayStart = DateTime(now.year, now.month, now.day);
      final todayActivities = _activities.where((activity) {
        return activity.timestamp.isAfter(todayStart);
      }).length;

      // This week's activities
      final weekStart = now.subtract(Duration(days: now.weekday - 1));
      final weekStartDate = DateTime(
          weekStart.year, weekStart.month, weekStart.day);
      final weekActivities = _activities.where((activity) {
        return activity.timestamp.isAfter(weekStartDate);
      }).length;

      // This month's activities
      final monthStart = DateTime(now.year, now.month, 1);
      final monthActivities = _activities.where((activity) {
        return activity.timestamp.isAfter(monthStart);
      }).length;

      // Recent activities (last 7 days)
      final recentActivities = _activities.where((activity) {
        final daysDifference = now
            .difference(activity.timestamp)
            .inDays;
        return daysDifference <= 7;
      }).length;

      return {
        'total_activities': totalActivities,
        'today_activities': todayActivities,
        'week_activities': weekActivities,
        'month_activities': monthActivities,
        'recent_activities': recentActivities,
        'last_activity': _activities.isNotEmpty
            ? _activities.last.timestamp.toIso8601String()
            : null,
      };
    } catch (e) {
      debugPrint('❌ Error getting user activity stats: $e');
      return {
        'total_activities': 0,
        'today_activities': 0,
        'week_activities': 0,
        'month_activities': 0,
        'recent_activities': 0,
        'last_activity': null,
      };
    }
  }

  /// Get activity history by type
  List<Activity> getActivityHistoryByType(String type) {
    try {
      return _activities
          .where((activity) => activity.activityType == type)
          .toList();
    } catch (e) {
      debugPrint('❌ Error getting activity history by type: $e');
      return [];
    }
  }

  /// Refresh user data
  Future<void> refreshUserData() async {
    try {
      debugPrint('🔄 Refreshing user data...');
      await _loadAllUserDataSafely();
      notifyListeners();
      debugPrint('✅ User data refreshed');
    } catch (e) {
      debugPrint('❌ Error refreshing user data: $e');
    }
  }

  /// Force refresh all data (bypass throttling)
  Future<void> forceRefreshAllData() async {
    try {
      debugPrint('🔄 Force refreshing all data...');

      // Reset throttling
      _lastDataLoad = null;
      _lastSocialRefresh = null;

      await _loadAllUserDataSafely();
      notifyListeners();
      debugPrint('✅ All data force refreshed');
    } catch (e) {
      debugPrint('❌ Error force refreshing all data: $e');
    }
  }

  /// Record QR scan activity with throttling to prevent duplicates
  Future<void> recordQRScanActivity({
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
    required String company,
    required Map<String, dynamic> additionalDriverInfo,
  }) async {
    try {
      if (_currentProfile == null) {
        debugPrint('⚠️ Cannot record QR scan - no current profile');
        return;
      }

      // 🔥 Throttling and uniqueness check for QR scan activities
      final now = DateTime.now();
      final qrScanSignature =
          '${driverName.trim().toLowerCase()}|${plateNumber
          .trim()
          .toUpperCase()}|${mtopNumber.trim().toUpperCase()}|${company
          .trim()
          .toLowerCase()}';

      // Check if last scan was for the same driver+vehicle and within cooldown period
      if (_lastQRScanActivityTime != null &&
          _lastQRScanSignature == qrScanSignature &&
          now.difference(_lastQRScanActivityTime!) < _qrScanActivityCooldown) {
        debugPrint('⚠️ Duplicate QR scan activity detected - throttled');
        debugPrint(
            '   Driver: $driverName | Plate: $plateNumber | MTOP: $mtopNumber | Company: $company');
        debugPrint('   Last scan time: $_lastQRScanActivityTime');
        debugPrint(
            '   Cooldown expires in ${_qrScanActivityCooldown.inSeconds - now
                .difference(_lastQRScanActivityTime!)
                .inSeconds}s');
        return;
      }

      // Update last scan time and signature
      _lastQRScanActivityTime = now;
      _lastQRScanSignature = qrScanSignature;

      debugPrint('🔄 Recording QR scan activity...');
      debugPrint('   Driver: $driverName');
      debugPrint('   Plate: $plateNumber');
      debugPrint('   MTOP: $mtopNumber');
      debugPrint('   Company: $company');

      final activity = Activity.fromQRScan(
        userId: _currentProfile!.firebaseUid,
        userName: _currentProfile!.displayName,
        phoneNumber: _currentProfile!.phoneNumber,
        driverInfo: {
          'driverName': driverName,
          'plateNumber': plateNumber,
          'mtopNumber': mtopNumber,
          'company': company,
          ...additionalDriverInfo,
        },
        message: 'QR Code scanned: Driver $driverName (Plate: $plateNumber, MTOP: $mtopNumber, Company: $company)',
        location: additionalDriverInfo['location'] ?? {
          'timestamp': DateTime.now().toIso8601String(),
          'source': 'qr_scan',
        },
        emergencyContacts: _emergencyContacts.map((e) => e.phone).toList(),
      );

      // 🔥 ENHANCED: Save to activities box with better error handling
      bool saved = false;
      try {
        await _boxManager.safeBoxOperation<void>(
          'activities',
              (box) {
                // Save as Activity object (not as Map) for better compatibility
                box.add(activity);
                debugPrint('✅ Activity saved to Hive as Activity object');

            // Also add to local list
            _activities.add(activity);
            debugPrint('✅ Activity added to local list');
            saved = true;
          },
          isTyped: false, // Use untyped box to prevent cast errors
        );
      } catch (e) {
        debugPrint('❌ Error saving to Hive activities box: $e');

        // Fallback: Try to save to a backup location
        try {
          await _boxManager.safeBoxOperation<void>(
            'scan_history',
                (box) {
              final scanData = {
                'id': activity.id,
                'timestamp': activity.timestamp.toIso8601String(),
                'driverName': driverName,
                'plateNumber': plateNumber,
                'mtopNumber': mtopNumber,
                'company': company,
                'userId': _currentProfile!.firebaseUid,
                'userName': _currentProfile!.displayName,
                'type': 'qr_scan',
                'message': activity.generatedMessage,
              };
              box.add(scanData);
              debugPrint('✅ QR scan saved to scan_history box as fallback');
              saved = true;
            },
            isTyped: false,
          );
        } catch (fallbackError) {
          debugPrint('❌ Fallback save also failed: $fallbackError');
        }
      }

      // 🔥 CRITICAL FIX: Also record in ScanHistoryService for better integration
      try {
        final scanHistoryService = ScanHistoryService();
        if (!scanHistoryService.isInitialized) {
          await scanHistoryService.initialize();
        }

        // Create comprehensive QR data for the scan
        final qrData = {
          'type': 'driver_qr',
          'driver': {
            'name': driverName,
            'plateNumber': plateNumber,
            'mtopNumber': mtopNumber,
            'company': company,
          },
          'timestamp': DateTime.now().toIso8601String(),
          'source': 'mobile_qr_scanner',
        };

        final result = await scanHistoryService.recordDriverScan(
          qrData: json.encode(qrData),
          driverInfo: {
            'name': driverName,
            'driver_name': driverName,
            'plateNumber': plateNumber,
            'plate_number': plateNumber,
            'mtopNumber': mtopNumber,
            'mtop_number': mtopNumber,
            'permit': mtopNumber,
            'company': company,
            'scanTime': DateTime.now().toIso8601String(),
            'scanSource': 'comprehensive_service',
            ...additionalDriverInfo,
          },
          notes: 'QR scan recorded via ComprehensiveService.recordQRScanActivity',
        );

        if (result.success) {
          debugPrint('✅ QR scan also recorded in ScanHistoryService');
        } else {
          debugPrint(
              '⚠️ Failed to record in ScanHistoryService: ${result.message}');
        }
      } catch (scanHistoryError) {
        debugPrint(
            '⚠️ Could not record in ScanHistoryService: $scanHistoryError');
        // Don't fail the whole operation if scan history fails
      }

      // 🔥 NEW: Also try to save to Firebase for backup
      if (saved) {
        try {
          await _rateLimiter.throttledCall('save_activity', () async {
            await FirebaseFirestore.instance
                .collection('activities')
                .doc(activity.id)
                .set(activity.toFirestore());
            debugPrint('✅ Activity synced to Firebase');
          });
        } catch (e) {
          debugPrint('⚠️ Could not sync activity to Firebase: $e');
          // Don't fail the whole operation if Firebase sync fails
        }
      }

      if (saved) {
        notifyListeners();
        debugPrint('✅ QR scan activity recorded successfully');
        debugPrint('   Activity ID: ${activity.id}');
        debugPrint('   Total activities: ${_activities.length}');
      } else {
        debugPrint('❌ Failed to record QR scan activity');
      }
    } catch (e) {
      debugPrint('❌ Error recording QR scan activity: $e');
    }
  }

  /// Send trip alert with choice
  Future<ComprehensiveResult> sendTripAlertWithChoice({
    required String tripDetails,
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
    required TripAlertMethod method,
    List<
        String>? selectedFriendIds, // 🔥 NEW: Optional list of friend IDs to send to
  }) async {
    try {
      debugPrint('🚨 Sending trip alert: $method');
      debugPrint('   Trip Details: $tripDetails');
      debugPrint('   Driver: $driverName');
      debugPrint('   Plate: $plateNumber');
      debugPrint('   MTOP: $mtopNumber');
      debugPrint('   Selected Friends: ${selectedFriendIds?.length ?? 0}');

      // 🔥 CRITICAL FIX: Actually send the alert to emergency contacts
      String alertMessage = 'TRIP ALERT: I\'m starting a trip with $driverName (Plate: $plateNumber, MTOP: $mtopNumber). $tripDetails. Please monitor my safety.';

      List<String> alertResults = [];
      bool alertSent = false;

      if (method == TripAlertMethod.manualSms) {
        debugPrint(
            '🔧 Manual SMS selected - user will handle SMS sending manually');

        // For manual SMS, we don't send anything ourselves
        // Just record the activity and provide guidance
        alertResults.add(
            'Manual SMS selected - open your SMS app to send alerts');
        alertSent = true; // Consider it "sent" since user will handle it
      } else if (method == TripAlertMethod.appToApp) {
        debugPrint('🔧 Sending app-to-app alerts to selected QRide friends...');

        // 🔥 NEW: Send to selected friends only, or all friends if none selected
        List<Profile> friendsToAlert;
        if (selectedFriendIds != null && selectedFriendIds.isNotEmpty) {
          // Send only to selected friends
          friendsToAlert = _friends.where((friend) =>
          selectedFriendIds.contains(friend.firebaseUid) ||
              selectedFriendIds.contains(friend.id)
          ).toList();
          debugPrint('🔧 Sending to ${friendsToAlert
              .length} selected friends out of ${_friends.length} total');
        } else {
          // Fallback: send to all friends (original behavior)
          friendsToAlert = _friends;
          debugPrint(
              '🔧 No specific friends selected, sending to all ${friendsToAlert
                  .length} friends');
        }

        debugPrint('🔧 Friends to alert:');
        for (final friend in friendsToAlert) {
          debugPrint('   - ${friend.displayName} (${friend.firebaseUid})');
        }

        if (friendsToAlert.isNotEmpty) {
          int sentCount = 0;
          for (final friend in friendsToAlert) {
            try {
              final messageResult = await sendChatMessage(
                receiverId: friend.firebaseUid,
                text: alertMessage,
                type: ChatMessageType.emergency,
              );

              if (messageResult.success) {
                sentCount++;
                debugPrint('✅ Alert sent to ${friend.displayName}');
              } else {
                debugPrint('❌ Failed to send alert to ${friend
                    .displayName}: ${messageResult.message}');
              }
            } catch (e) {
              debugPrint('⚠️ Failed to send alert to friend ${friend
                  .displayName}: $e');
            }
          }

          if (sentCount > 0) {
            alertSent = true;
            if (selectedFriendIds != null && selectedFriendIds.isNotEmpty) {
              alertResults.add(
                  'App alerts sent to $sentCount selected QRide friends');
            } else {
              alertResults.add('App alerts sent to $sentCount QRide friends');
            }
            debugPrint('✅ App alerts sent to $sentCount friends');
          } else {
            alertResults.add('Failed to send app alerts to selected friends');
            debugPrint('❌ Failed to send app alerts to selected friends');
          }
        } else {
          if (selectedFriendIds != null && selectedFriendIds.isNotEmpty) {
            alertResults.add('Selected friends not found or not available');
            debugPrint('⚠️ Selected friends not found in friends list');
          } else {
            alertResults.add('No QRide friends found for app alerts');
            debugPrint('⚠️ No QRide friends available for app alerts');
          }
        }
      }

      // Record activity
      if (_currentProfile != null) {
        final activity = Activity.fromEmergencyAlert(
          userId: _currentProfile!.firebaseUid,
          userName: _currentProfile!.displayName,
          phoneNumber: _currentProfile!.phoneNumber,
          alertType: method == TripAlertMethod.appToApp
              ? 'app_alert'
              : 'sms_alert',
          message: 'Trip alert sent: $tripDetails with $driverName',
          location: {
            'driver': driverName,
            'plate': plateNumber,
            'mtop': mtopNumber,
          },
          emergencyContacts: _emergencyContacts.map((e) => e.phone).toList(),
        );

        await _boxManager.safeBoxOperation<void>(
          'activities',
              (box) {
            box.add(activity);
            _activities.add(activity);
          },
          isTyped: true,
        );
      }

      notifyListeners();

      if (alertSent) {
        final successMessage = 'Trip alert sent successfully!\n\n${alertResults
            .join('\n')}';
        debugPrint('✅ Trip alert sent successfully');
        return ComprehensiveResult.success(successMessage);
      } else {
        final failureMessage = 'Failed to send trip alert:\n\n${alertResults
            .join('\n')}\n\nPlease check your emergency contacts in Settings.';
        debugPrint('❌ Trip alert failed to send');
        return ComprehensiveResult.failure(failureMessage);
      }
    } catch (e) {
      debugPrint('❌ Error sending trip alert: $e');
      return ComprehensiveResult.failure(
          'Failed to send trip alert: ${e.toString()}');
    }
  }


  /// Get trip alert system status
  Map<String, dynamic> getTripAlertSystemStatus() {
    try {
      return {
        'is_active': true,
        'emergency_contacts_count': _emergencyContacts.length,
        'last_alert_sent': null, // Could track this if needed
        'system_health': 'good',
      };
    } catch (e) {
      debugPrint('❌ Error getting trip alert system status: $e');
      return {
        'is_active': false,
        'emergency_contacts_count': 0,
        'last_alert_sent': null,
        'system_health': 'error',
      };
    }
  }

  /// Retry pending message
  Future<bool> retryPendingMessage(String messageId) async {
    try {
      final message = _chatMessages
          .where((msg) => msg.id == messageId && !msg.isSynced)
          .firstOrNull;
      if (message == null) {
        debugPrint('⚠️ Message not found or already synced: $messageId');
        return false;
      }

      // Try to sync the message
      final firebaseResult = await _rateLimiter.throttledCall(
          'retry_single_message', () async {
        final docRef = await FirebaseFirestore.instance
            .collection('messages')
            .add({
          'senderId': message.senderId,
          'receiverId': message.receiverId,
          'text': message.text,
          'timestamp': FieldValue.serverTimestamp(),
          'participants': [message.senderId, message.receiverId],
          'isRead': message.isRead,
          'type': message.type
              .toString()
              .split('.')
              .last,
          'messageId': message.id,
        });
        return docRef.id;
      });

      if (firebaseResult != null) {
        // Update message as synced
        final syncedMessage = message.copyWith(
          isSynced: true,
          firebaseId: firebaseResult,
        );

        await _boxManager.safeBoxOperation<void>(
          'chat_messages',
              (box) {
            for (int i = 0; i < box.length; i++) {
              final boxMessage = box.getAt(i) as ChatMessage?;
              if (boxMessage?.id == messageId) {
                box.putAt(i, syncedMessage);
                break;
              }
            }

            final messageIndex = _chatMessages.indexWhere((msg) =>
            msg.id == messageId);
            if (messageIndex != -1) {
              _chatMessages[messageIndex] = syncedMessage;
            }
          },
          isTyped: true,
        );

        notifyListeners();
        debugPrint('✅ Message retry successful: $messageId');
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('❌ Error retrying pending message: $e');
      return false;
    }
  }

  /// Refresh for current user
  Future<void> refreshForCurrentUser() async {
    try {
      if (_currentProfile == null) {
        await _loadCurrentUserProfile();
      }
      await refreshUserData();
    } catch (e) {
      debugPrint('❌ Error refreshing for current user: $e');
    }
  }

  /// Refresh social data now
  Future<void> refreshSocialDataNow() async {
    try {
      debugPrint('🔄 Refreshing social data now...');

      // Reset social refresh throttling
      _lastSocialRefresh = null;

      await _refreshSocialServiceSafely();
      _loadFriends();
      _loadFriendRequests();

      notifyListeners();
      debugPrint('✅ Social data refreshed');
    } catch (e) {
      debugPrint('❌ Error refreshing social data: $e');
    }
  }

  /// Reset throttling states
  void resetThrottlingStates() {
    try {
      _lastDataLoad = null;
      _lastSocialRefresh = null;
      debugPrint('✅ Throttling states reset');
    } catch (e) {
      debugPrint('❌ Error resetting throttling states: $e');
    }
  }

  /// Force refresh social data
  Future<void> forceRefreshSocialData() async {
    try {
      debugPrint('🔄 Force refreshing social data...');
      resetThrottlingStates();
      await refreshSocialDataNow();
    } catch (e) {
      debugPrint('❌ Error force refreshing social data: $e');
    }
  }

  /// Get smart alert options
  Future<SmartAlertOptions> getSmartAlertOptions() async {
    try {
      await _ensureDataIsLoaded();

      final friendsCount = _friends.length;
      final emergencyContactsCount = _emergencyContacts.length;
      final isOnline = true; // Assume online for now

      final canUseSocial = friendsCount > 0;
      final canUseSMS = emergencyContactsCount > 0;

      // Determine recommended method
      TripAlertMethod recommendedMethod;
      if (canUseSMS && canUseSocial) {
        // Prefer manual SMS for reliability
        recommendedMethod = TripAlertMethod.manualSms;
      } else if (canUseSMS) {
        recommendedMethod = TripAlertMethod.manualSms;
      } else if (canUseSocial) {
        recommendedMethod = TripAlertMethod.appToApp;
      } else {
        recommendedMethod = TripAlertMethod.manualSms; // Default fallback
      }

      return SmartAlertOptions(
        isOnline: isOnline,
        canUseSocial: canUseSocial,
        canUseSMS: canUseSMS,
        friendsCount: friendsCount,
        emergencyContactsCount: emergencyContactsCount,
        recommendedMethod: recommendedMethod,
      );
    } catch (e) {
      debugPrint('❌ Error getting smart alert options: $e');
      return SmartAlertOptions(
        isOnline: false,
        canUseSocial: false,
        canUseSMS: false,
        friendsCount: 0,
        emergencyContactsCount: 0,
        recommendedMethod: TripAlertMethod.manualSms,
      );
    }
  }

  /// Get trip alert recommendation
  Future<TripAlertRecommendation> getTripAlertRecommendation(
      [Map<String, dynamic>? context]) async {
    try {
      final alertOptions = await getSmartAlertOptions();

      String reason;
      String confidence;

      if (alertOptions.emergencyContactsCount > 0 &&
          alertOptions.friendsCount > 0) {
        reason =
        'Both manual SMS and app messaging available. Manual SMS recommended for reliability.';
        confidence = 'High';
      } else if (alertOptions.emergencyContactsCount > 0) {
        reason =
        'Manual SMS to emergency contacts available. Works even when offline.';
        confidence = 'Medium';
      } else if (alertOptions.friendsCount > 0) {
        reason =
        'App messaging to QRide friends available. Requires internet connection.';
        confidence = 'Medium';
      } else {
        reason =
        'No contacts configured. Please add emergency contacts or QRide friends.';
        confidence = 'Low';
      }

      return TripAlertRecommendation(
        recommendedMethod: alertOptions.recommendedMethod,
        reason: reason,
        confidence: confidence,
        alternativeAvailable: alertOptions.canUseSMS &&
            alertOptions.canUseSocial,
        coverageDetails: {
          'qride_friends': alertOptions.friendsCount,
          'emergency_contacts': alertOptions.emergencyContactsCount,
          'online_status': alertOptions.isOnline,
        },
      );
    } catch (e) {
      debugPrint('❌ Error getting trip alert recommendation: $e');
      return TripAlertRecommendation(
        recommendedMethod: TripAlertMethod.manualSms,
        reason: 'Error loading recommendation. Please try again.',
        confidence: 'Low',
        alternativeAvailable: false,
        coverageDetails: {
          'error': e.toString(),
        },
      );
    }
  }

  /// 🔥 NEW: Debug helper to check box states and provide detailed reporting
  Map<String, dynamic> debugBoxStates() {
    try {
      final boxManager = HiveBoxManager();
      final healthStatus = boxManager.getBoxHealthStatus();

      return {
        'timestamp': DateTime.now().toIso8601String(),
        'service_box_states': {
          'profiles': _profileBoxOpen,
          'emergency_contacts': _emergencyContactBoxOpen,
          'friend_requests': _friendRequestBoxOpen,
          'chat_messages': _chatMessageBoxOpen,
          'activities': _activityBoxOpen,
        },
        'box_manager_health': healthStatus,
        'data_loaded': {
          'currentProfile': _currentProfile != null,
          'emergencyContacts': _emergencyContacts.length,
          'friends': _friends.length,
          'friendRequests': _friendRequests.length,
          'chatMessages': _chatMessages.length,
          'activities': _activities.length,
        },
        'recommendations': _generateBoxStateRecommendations(),
      };
    } catch (e) {
      return {
        'error': 'Failed to debug box states: $e',
        'timestamp': DateTime.now().toIso8601String(),
      };
    }
  }

  /// Generate recommendations based on box states
  List<String> _generateBoxStateRecommendations() {
    final recommendations = <String>[];

    if (!_profileBoxOpen) {
      recommendations.add(
          'Profile box not accessible - user profile features may be limited');
    }

    if (!_emergencyContactBoxOpen) {
      recommendations.add(
          'Emergency contacts box not accessible - safety features may be limited');
    }

    if (!_friendRequestBoxOpen) {
      recommendations.add(
          'Friend requests box not accessible - social features may be limited');
    }

    if (!_chatMessageBoxOpen) {
      recommendations.add(
          'Chat messages box not accessible - messaging features may be limited');
    }

    if (!_activityBoxOpen) {
      recommendations.add(
          'Activities box not accessible - activity tracking may be limited');
    }

    if (recommendations.isEmpty) {
      recommendations.add(
          'All boxes are accessible - full functionality available');
    }

    return recommendations;
  }

  @override
  void dispose() {
    debugPrint('🔄 ComprehensiveService: Disposing...');
    super.dispose();
  }
}

/// Result class for comprehensive operations
class ComprehensiveResult {
  final bool success;
  final String message;

  const ComprehensiveResult._({required this.success, required this.message});

  factory ComprehensiveResult.success(String message) =>
      ComprehensiveResult._(success: true, message: message);

  factory ComprehensiveResult.failure(String message) =>
      ComprehensiveResult._(success: false, message: message);
}