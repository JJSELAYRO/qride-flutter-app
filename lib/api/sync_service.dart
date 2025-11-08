import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import 'dart:async';

import '../models/profile.dart';
import '../models/friend_request.dart';
import '../models/activity.dart';
import '../models/ride_log.dart';
import '../models/message.dart';
import '../models/driver.dart';
import 'network_service.dart';
import 'auth_service.dart';
import 'sms_service.dart';
import 'message_service.dart';
import '../services/hive_box_manager.dart';

class SyncService extends ChangeNotifier {
  static final SyncService _instance = SyncService._internal();

  factory SyncService() => _instance;

  SyncService._internal();

  final NetworkService _networkService = NetworkService();
  final AuthService _authService = AuthService();

  /// Background sync interval in seconds
  static const int backgroundSyncIntervalSeconds = 120; // 🔥 CHANGED: Reduced from every 30s to every 2 minutes
  Timer? _backgroundSyncTimer;

  // Safe Firebase getter that checks if Firebase is initialized
  FirebaseFirestore? get _firestore {
    try {
      firebase_core.Firebase.app();
      return FirebaseFirestore.instance;

    } catch (e) {
      if (kDebugMode) {
        debugPrint(
            'SyncService: Firebase not initialized, Firestore unavailable: $e');
      }
      return null;
    }
  }

  // Check if Firebase is available
  bool get _isFirebaseAvailable {
    try {
      firebase_core.Firebase.app();
      return true;
    } catch (e) {
      return false;
    }
  }

  // 🔥 CRITICAL FIX: Use untyped boxes to prevent casting errors
  Box? _rideBox;
  Box? _messageBox;
  Box? _driverBox;
  bool _isInitialized = false;
  bool _isSyncing = false;
  DateTime? _lastSyncTime;

  // Sync statistics - removed unused fields
  String _syncStatus = 'idle'; // 'idle', 'syncing', 'completed', 'error'
  String? _syncError;

  // 🔥 NEW: Activity sync throttling to prevent excessive syncing
  DateTime? _lastActivitySyncTime;
  Set<String> _recentlySyncedActivityIds = {};
  static const Duration _activitySyncCooldown = Duration(
      minutes: 5); // Only sync activities every 5 minutes
  static const int _maxActivitiesToSync = 10; // Limit batch size to prevent overwhelming Firebase

  // Getters
  bool get isInitialized => _isInitialized;

  bool get isSyncing => _isSyncing;

  DateTime? get lastSyncTime => _lastSyncTime;

  String get syncStatus => _syncStatus;

  String? get syncError => _syncError;

  double get syncProgress {
    if (_isSyncing) {
      // Estimate progress (based on unsynced items)
      final totalItems = (_rideBox?.length ?? 0) + (_messageBox?.length ?? 0) +
          (_driverBox?.length ?? 0);

      int unsyncedRides = 0;
      int unsyncedMessages = 0;
      int unsyncedDrivers = 0;

      // Count unsynced items with safe casting
      if (_rideBox != null) {
        try {
          final rideValues = _rideBox!.values.cast<RideLog>();
          unsyncedRides = rideValues
              .where((ride) => !ride.isSynced)
              .length;
        } catch (e) {
          debugPrint('SyncService: Error counting rides in syncProgress: $e');
        }
      }

      if (_messageBox != null) {
        try {
          final messageValues = _messageBox!.values.cast<Message>();
          unsyncedMessages = messageValues
              .where((msg) => !msg.isSynced)
              .length;
        } catch (e) {
          debugPrint(
              'SyncService: Error counting messages in syncProgress: $e');
        }
      }

      if (_driverBox != null) {
        try {
          final driverValues = _driverBox!.values.cast<Driver>();
          unsyncedDrivers = driverValues.where((driver) {
            final lastUpdated = driver.lastUpdated;
            return lastUpdated == null || lastUpdated.isBefore(
                DateTime.now().subtract(const Duration(minutes: 5)));
          }).length;
        } catch (e) {
          debugPrint('SyncService: Error counting drivers in syncProgress: $e');
        }
      }

      final unsynced = unsyncedRides + unsyncedMessages + unsyncedDrivers;
      if (totalItems == 0) return 1.0;
      return ((totalItems - unsynced) / totalItems).clamp(0.0, 1.0);
    } else {
      return 1.0;
    }
  }

  Future<void> initialize() async {
    try {
      // 🔥 CRITICAL FIX: Use HiveBoxManager to get existing boxes safely
      final boxManager = HiveBoxManager();
      _rideBox = boxManager.getExistingBox('rides');
      _messageBox = boxManager.getExistingBox('messages');
      _driverBox = boxManager.getExistingBox('drivers_admin');

      if (_rideBox == null) {
        debugPrint('SyncService: rides box not available');
      }
      if (_messageBox == null) {
        debugPrint('SyncService: messages box not available');
      }
      if (_driverBox == null) {
        debugPrint('SyncService: drivers_admin box not available');
      }

      _isInitialized = true;

      // Setup network connectivity listener
      _networkService.addOnlineCallback(_onNetworkOnline);

      // Load last sync time
      await _loadLastSyncTime();

      // Start background sync loop for offline changes (100% coverage)
      _startBackgroundSync();

      notifyListeners();

      if (kDebugMode) {
        debugPrint('SyncService: Initialized - Last sync: $_lastSyncTime');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SyncService: Error initializing: $e');
      }
      rethrow;
    }
  }

  Future<void> _loadLastSyncTime() async {
    try {
      final settingsBox = Hive.box('settings');
      final lastSyncTimestamp = settingsBox.get('last_sync_time');
      if (lastSyncTimestamp != null) {
        _lastSyncTime = DateTime.fromMillisecondsSinceEpoch(lastSyncTimestamp);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SyncService: Error loading last sync time: $e');
      }
    }
  }

  Future<void> _saveLastSyncTime() async {
    try {
      final settingsBox = Hive.box('settings');
      _lastSyncTime = DateTime.now();
      await settingsBox.put(
          'last_sync_time', _lastSyncTime!.millisecondsSinceEpoch);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SyncService: Error saving last sync time: $e');
      }
    }
  }

  void _onNetworkOnline() {
    // When network comes online, start auto sync immediately
    autoSync();
    // Ensure background sync is running if not already started
    _startBackgroundSync();
  }

  // Start automatic sync when conditions are met
  Future<void> autoSync() async {
    if (!_networkService.isConnected ||
        _authService.currentUser?.firebaseUid == null) {
      return;
    }

    // Check if sync is needed (has unsynced data or last sync was more than 1 hour ago)
    final needsSync = _hasUnsyncedData() || _isLastSyncStale();

    if (needsSync && !_isSyncing) {
      await syncAll();
    }
  }

  /// 100% Background Sync: Start a periodic timer that checks for and syncs offline changes
  void _startBackgroundSync() {
    // If already running, don't restart
    if (_backgroundSyncTimer != null && _backgroundSyncTimer!.isActive) return;

    _backgroundSyncTimer = Timer.periodic(
      Duration(seconds: backgroundSyncIntervalSeconds),
          (timer) async {
        if (!_isInitialized) return;
        if (!_networkService.isConnected) return;
        if (_authService.currentUser?.firebaseUid == null) return;
        if (_isSyncing) return;

        // Any unsynced data? If so, sync!
        if (_hasUnsyncedData()) {
          if (kDebugMode) {
            debugPrint(
                'SyncService: [Background] Detected unsynced data, running syncAll()...');
          }
          await syncAll();
        }
      },
    );
    if (kDebugMode) {
      debugPrint(
          'SyncService: Background sync started. Interval: $backgroundSyncIntervalSeconds seconds');
    }
  }

  /// 100% Background Sync: Stop the timer (if needed)
  void _stopBackgroundSync() {
    _backgroundSyncTimer?.cancel();
    _backgroundSyncTimer = null;
    if (kDebugMode) {
      debugPrint('SyncService: Background sync stopped.');
    }
  }

  bool _hasUnsyncedData() {
    int unsyncedRides = 0;
    int unsyncedMessages = 0;
    int unsyncedDrivers = 0;
    int unsyncedActivities = 0; // 🔥 NEW: Track activities separately

    // Count unsynced rides with safe casting
    if (_rideBox != null) {
      try {
        final rideValues = _rideBox!.values.cast<RideLog>();
        unsyncedRides = rideValues
            .where((ride) => !ride.isSynced)
            .length;
      } catch (e) {
        debugPrint('SyncService: Error counting unsynced rides: $e');
      }
    }

    // Count unsynced messages with safe casting
    if (_messageBox != null) {
      try {
        final messageValues = _messageBox!.values.cast<Message>();
        unsyncedMessages = messageValues
            .where((msg) => !msg.isSynced)
            .length;
      } catch (e) {
        debugPrint('SyncService: Error counting unsynced messages: $e');
      }
    }

    // Count unsynced drivers with safe casting
    if (_driverBox != null) {
      try {
        final driverValues = _driverBox!.values.cast<Driver>();
        unsyncedDrivers = driverValues.where((driver) {
          final lastUpdated = driver.lastUpdated;
          return lastUpdated == null || lastUpdated.isBefore(
              DateTime.now().subtract(const Duration(minutes: 5)));
        }).length;
      } catch (e) {
        debugPrint('SyncService: Error counting unsynced drivers: $e');
      }
    }

    // 🔥 ENHANCED: Count unsynced activities with throttling consideration
    try {
      if (Hive.isBoxOpen('activities')) {
        final activitiesBox = Hive.box('activities');

        // Only check for unsynced activities if cooldown has passed
        final now = DateTime.now();
        if (_lastActivitySyncTime == null ||
            now.difference(_lastActivitySyncTime!) >= _activitySyncCooldown) {
          unsyncedActivities = activitiesBox.values.where((activity) {
            // Check if activity has a synced property and it's false
            if (activity is Map) {
              return activity['synced'] != true;
            }
            // For other types, assume they have a synced property
            try {
              return !(activity.synced ?? false);
            } catch (e) {
              return false;
            }
          }).length;

          // Apply activity sync limit
          if (unsyncedActivities > _maxActivitiesToSync) {
            unsyncedActivities = _maxActivitiesToSync;
          }
        } else {
          // Still in cooldown, don't count activities as needing sync
          unsyncedActivities = 0;
        }
      }
    } catch (e) {
      debugPrint('SyncService: Error counting unsynced activities: $e');
    }

    final hasUnsyncedData = unsyncedRides > 0 || unsyncedMessages > 0 ||
        unsyncedDrivers > 0 || unsyncedActivities > 0;

    if (kDebugMode && hasUnsyncedData) {
      debugPrint(
          'SyncService: Unsynced data detected - Rides: $unsyncedRides, Messages: $unsyncedMessages, Drivers: $unsyncedDrivers, Activities: $unsyncedActivities');
    }

    return hasUnsyncedData;
  }

  bool _isLastSyncStale() {
    if (_lastSyncTime == null) return true;
    final oneHourAgo = DateTime.now().subtract(const Duration(hours: 1));
    return _lastSyncTime!.isBefore(oneHourAgo);
  }

  Future<SyncResult> syncAll() async {
    try {
      // Check if Firebase is available before attempting sync
      if (!_isFirebaseAvailable) {
        if (kDebugMode) {
          debugPrint('SyncService: Firebase not available, skipping sync');
        }
        return SyncResult.success('Sync skipped - Firebase not available');
      }

      _isSyncing = true;
      notifyListeners();

      if (kDebugMode) {
        debugPrint('SyncService: Starting comprehensive sync...');
      }

      // Sync ride logs
      await _syncRideLogs();

      // Sync activities
      await _syncActivities();

      // Sync profiles
      await _syncProfiles();

      // Sync friend requests
      await _syncFriendRequests();

      // Sync pending messages (NEW - Enhanced messaging system)
      await _syncPendingMessages();

      _lastSyncTime = DateTime.now();
      _isSyncing = false;
      notifyListeners();

      if (kDebugMode) {
        debugPrint('SyncService: Comprehensive sync completed successfully');
      }

      return SyncResult.success(
          'All data synced successfully, including pending messages');
    } catch (e) {
      _isSyncing = false;
      notifyListeners();

      if (kDebugMode) {
        debugPrint('SyncService: Sync failed with error: $e');
      }

      return SyncResult.failure('Sync failed: ${e.toString()}');
    }
  }

  /// Sync ride logs to Firebase
  Future<void> _syncRideLogs() async {
    if (_rideBox == null || !_isFirebaseAvailable) return;

    final currentUser = _authService.currentUser;
    final firebaseUid = currentUser?.firebaseUid;
    if (firebaseUid == null) return;

    List<RideLog> unsyncedRides = [];

    // Get unsynced rides with safe casting
    try {
      final rideValues = _rideBox!.values.cast<RideLog>();
      unsyncedRides = rideValues.where((ride) => !ride.isSynced).toList();
    } catch (e) {
      debugPrint('SyncService: Error getting unsynced rides: $e');
      return;
    }

    for (final ride in unsyncedRides) {
      try {
        await _syncRideToFirestore(ride, firebaseUid);
      } catch (e) {
        debugPrint('Failed to sync ride ${ride.id}: $e');
      }
    }

    if (kDebugMode) {
      debugPrint('SyncService: Synced ${unsyncedRides.length} ride logs');
    }
  }

  /// Sync activities to Firebase
  Future<void> _syncActivities() async {
    if (!_isFirebaseAvailable) return;

    // 🔥 Activity sync throttling logic
    final now = DateTime.now();
    if (_lastActivitySyncTime != null &&
        now.difference(_lastActivitySyncTime!) < _activitySyncCooldown) {
      if (kDebugMode) {
        debugPrint(
            'SyncService: Skipping activity sync (cooldown not elapsed)');
      }
      return;
    }

    final currentUser = _authService.currentUser;
    final firebaseUid = currentUser?.firebaseUid;
    if (firebaseUid == null) return;

    final unsyncedActivities = await _getUnsyncedActivities();

    // Filter out recently synced activities (by ID)
    final List<dynamic> freshActivities = [];
    int checkedCount = 0;
    for (final activity in unsyncedActivities) {
      String? activityId;
      if (activity is Map && activity['id'] != null) {
        activityId = activity['id'].toString();
      } else if (activity is Map<String, dynamic> && activity['id'] != null) {
        activityId = activity['id'].toString();
      } else if (activity is Activity) {
        activityId = activity.id;
      } else {
        try {
          activityId = activity.id?.toString();
        } catch (_) {
          activityId = null;
        }
      }
      if (activityId == null) continue;
      if (!_recentlySyncedActivityIds.contains(activityId)) {
        freshActivities.add(activity);
        _recentlySyncedActivityIds.add(activityId);
        checkedCount++;
      }
      if (freshActivities.length >= _maxActivitiesToSync) {
        break;
      }
    }

    // Sync only allowed batch
    for (final activity in freshActivities) {
      try {
        await _syncActivityToFirestore(activity, firebaseUid);
      } catch (e) {
        debugPrint('Failed to sync activity: $e');
      }
    }

    // Prune the _recentlySyncedActivityIds if it grows too large
    if (_recentlySyncedActivityIds.length > 200) {
      _recentlySyncedActivityIds =
          _recentlySyncedActivityIds.take(200).toSet();
    }

    _lastActivitySyncTime = DateTime.now();

    if (kDebugMode) {
      debugPrint('SyncService: Synced ${freshActivities
          .length} activities (checked $checkedCount, cooldown: $_activitySyncCooldown)');
    }
    // 🔥 NEW: Add a summary message when sync is complete
    if (freshActivities.isNotEmpty) {
      debugPrint(
          'SyncService: Activity sync completed successfully - this is normal throttled operation');
    }
  }

  /// Sync profiles to Firebase
  Future<void> _syncProfiles() async {
    try {
      // 🔥 FIX: Use untyped box to prevent "already open" and casting errors
      Box profilesBox;
      if (Hive.isBoxOpen('profiles')) {
        try {
          profilesBox = Hive.box('profiles');
          debugPrint('SyncService: Using existing profiles box');
        } catch (e) {
          debugPrint('SyncService: Error accessing existing profiles box: $e');
          return;
        }
      } else {
        try {
          profilesBox = await Hive.openBox('profiles');
          debugPrint('SyncService: Opened new profiles box');
        } catch (e) {
          debugPrint('SyncService: Error opening profiles box: $e');
          return;
        }
      }

      final currentUser = _authService.currentUser;
      final firebaseUid = currentUser?.firebaseUid;
      if (firebaseUid == null) return;

      // Get unsynced profiles with safe casting
      final unsyncedProfiles = <Profile>[];
      for (final value in profilesBox.values) {
        try {
          if (value is Profile) {
            if (value.isSynced == false) {
              unsyncedProfiles.add(value);
            }
          } else if (value is Map) {
            // Convert Map to Profile if needed
            final profile = Profile.fromJson(Map<String, dynamic>.from(value));
            if (profile.isSynced == false) {
              unsyncedProfiles.add(profile);
            }
          }
        } catch (e) {
          debugPrint('SyncService: Error processing profile data: $e');
          continue;
        }
      }

      for (final profile in unsyncedProfiles) {
        try {
          await _syncProfileToFirestore(profile, firebaseUid);
        } catch (e) {
          debugPrint('Failed to sync profile: $e');
        }
      }

      if (kDebugMode) {
        debugPrint('SyncService: Synced ${unsyncedProfiles.length} profiles');
      }
    } catch (e) {
      debugPrint('Error syncing profiles: $e');
    }
  }

  /// Sync friend requests to Firebase
  Future<void> _syncFriendRequests() async {
    try {
      // 🔥 FIX: Use untyped box to prevent "already open" and casting errors
      Box friendRequestsBox;
      if (Hive.isBoxOpen('friend_requests')) {
        try {
          friendRequestsBox = Hive.box('friend_requests');
          debugPrint('SyncService: Using existing friend_requests box');
        } catch (e) {
          debugPrint(
              'SyncService: Error accessing existing friend_requests box: $e');
          return;
        }
      } else {
        try {
          friendRequestsBox = await Hive.openBox('friend_requests');
          debugPrint('SyncService: Opened new friend_requests box');
        } catch (e) {
          debugPrint('SyncService: Error opening friend_requests box: $e');
          return;
        }
      }

      final currentUser = _authService.currentUser;
      final firebaseUid = currentUser?.firebaseUid;
      if (firebaseUid == null) return;

      // Get unsynced friend requests with safe casting
      final unsyncedRequests = <FriendRequest>[];
      for (final value in friendRequestsBox.values) {
        try {
          if (value is FriendRequest) {
            if (!(value.isSynced)) {
              unsyncedRequests.add(value);
            }
          } else if (value is Map) {
            // Convert Map to FriendRequest if needed
            final request = FriendRequest.fromJson(
                Map<String, dynamic>.from(value));
            if (!(request.isSynced)) {
              unsyncedRequests.add(request);
            }
          }
        } catch (e) {
          debugPrint('SyncService: Error processing friend request data: $e');
          continue;
        }
      }

      for (final request in unsyncedRequests) {
        try {
          await _syncFriendRequestToFirestore(request, firebaseUid);
        } catch (e) {
          debugPrint('Failed to sync friend request: $e');
        }
      }

      if (kDebugMode) {
        debugPrint(
            'SyncService: Synced ${unsyncedRequests.length} friend requests');
      }
    } catch (e) {
      debugPrint('Error syncing friend requests: $e');
    }
  }

  /// Sync profile to Firestore
  Future<void> _syncProfileToFirestore(Profile profile,
      String userFirebaseUid) async {
    try {
      final profileData = profile.toJson();
      final profileId = profile.id;

      final firestore = _firestore;
      if (firestore == null) {
        throw Exception('Firebase is not initialized');
      }
      await firestore
          .collection('users')
          .doc(userFirebaseUid)
          .collection('profiles')
          .doc(profileId)
          .set(profileData, SetOptions(merge: true));

      // 🔥 FIX: Mark as synced locally using proper untyped box operations
      try {
        if (profile.isInBox) {
          profile.isSynced = true;
          await profile.save();
        } else {
          // Find the profile in the untyped box and update it
          if (Hive.isBoxOpen('profiles')) {
            final profilesBox = Hive.box('profiles');
            final profileKey = profilesBox.keys.firstWhere(
                  (key) {
                final boxProfile = profilesBox.get(key);
                if (boxProfile is Profile) {
                  return boxProfile.id == profile.id;
                } else if (boxProfile is Map) {
                  return boxProfile['id'] == profile.id;
                }
                return false;
              },
              orElse: () => null,
            );

            if (profileKey != null) {
              final existingProfile = profilesBox.get(profileKey);
              if (existingProfile is Profile) {
                existingProfile.isSynced = true;
                await existingProfile.save();
              } else {
                // For Map objects, update the map
                profile.isSynced = true;
                await profilesBox.put(profileKey, profile);
              }
            }
          }
        }
        debugPrint('Profile synced to Firestore: $profileId');
      } catch (e) {
        debugPrint('Could not mark profile as synced locally: $e');
        // Still consider the Firebase sync successful
        debugPrint(
            'Profile synced to Firestore (local update failed): $profileId');
      }
    } catch (e) {
      debugPrint('Error syncing profile to Firestore: $e');
      rethrow;
    }
  }

  /// Sync friend request to Firestore
  Future<void> _syncFriendRequestToFirestore(FriendRequest friendRequest,
      String userFirebaseUid) async {
    try {
      final requestData = friendRequest.toJson();
      final requestId = friendRequest.id;

      final firestore = _firestore;
      if (firestore == null) {
        throw Exception('Firebase is not initialized');
      }
      await firestore
          .collection('users')
          .doc(userFirebaseUid)
          .collection('friend_requests')
          .doc(requestId)
          .set(requestData, SetOptions(merge: true));

      // 🔥 FIX: Mark as synced locally using proper untyped box operations
      try {
        if (friendRequest.isInBox) {
          friendRequest.isSynced = true;
          await friendRequest.save();
        } else {
          // Find the friend request in the untyped box and update it
          if (Hive.isBoxOpen('friend_requests')) {
            final friendRequestsBox = Hive.box('friend_requests');
            final requestKey = friendRequestsBox.keys.firstWhere(
                  (key) {
                final boxRequest = friendRequestsBox.get(key);
                if (boxRequest is FriendRequest) {
                  return boxRequest.id == friendRequest.id;
                } else if (boxRequest is Map) {
                  return boxRequest['id'] == friendRequest.id;
                }
                return false;
              },
              orElse: () => null,
            );

            if (requestKey != null) {
              final existingRequest = friendRequestsBox.get(requestKey);
              if (existingRequest is FriendRequest) {
                existingRequest.isSynced = true;
                await existingRequest.save();
              } else {
                // For Map objects, update with the synced object
                friendRequest.isSynced = true;
                await friendRequestsBox.put(requestKey, friendRequest);
              }
            }
          }
        }
        debugPrint('Friend request synced to Firestore: $requestId');
      } catch (e) {
        debugPrint('Could not mark friend request as synced locally: $e');
        // Still consider the Firebase sync successful
        debugPrint(
            'Friend request synced to Firestore (local update failed): $requestId');
      }
    } catch (e) {
      debugPrint('Error syncing friend request to Firestore: $e');
      rethrow;
    }
  }

  /// Sync pending messages (Enhanced messaging system)
  Future<void> _syncPendingMessages() async {
    try {
      // Get SMS service to retry pending SMS and app messages
      final smsService = SMSService();
      await smsService.retryPendingMessages();

      // Get message service to sync pending app messages
      final messageService = MessageService();
      await messageService.syncPendingMessages();

      if (kDebugMode) {
        debugPrint('SyncService: Pending messages sync completed');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SyncService: Failed to sync pending messages: $e');
      }
      // Don't rethrow - allow other syncs to continue
    }
  }

  /// Returns the current location as latitude/longitude map if available, otherwise null.
  Future<Map<String, dynamic>?> _getCurrentLocationSafely() async {
    try {
      // For now, return null as a safe fallback
      // In production, you would implement actual location service here
      return null;
    } catch (e) {
      debugPrint('Could not get location: $e');
      return null;
    }
  }

  // Sync individual ride to Firestore with enhanced passenger name resolution
  Future<void> _syncRideToFirestore(RideLog ride,
      String userFirebaseUid) async {
    try {
      final firestore = _firestore;
      if (firestore == null) {
        throw Exception('Firebase is not initialized');
      }

      // 🔥 ENHANCED: Resolve passenger's real name from multiple sources
      String passengerName = 'Passenger'; // Default fallback
      String passengerEmail = '';

      try {
        // First, ensure current user profile is synced to Firestore
        final currentUser = _authService.currentUser;
        if (currentUser != null) {
          // Sync current user profile to Firestore for future lookups
          final profileData = {
            'displayName': currentUser.displayName ??
                currentUser.email.split('@')[0],
            'fullName': currentUser.displayName ??
                currentUser.email.split('@')[0],
            'name': currentUser.displayName ?? currentUser.email.split('@')[0],
            'email': currentUser.email,
            'phoneNumber': currentUser.phoneNumber,
            'lastUpdated': FieldValue.serverTimestamp(),
            'syncSource': 'mobile_app_sync',
          };

          // Save to both collections for maximum compatibility
          await Future.wait([
            firestore
                .collection('profiles')
                .doc(userFirebaseUid)
                .set(profileData, SetOptions(merge: true)),
            firestore
                .collection('users')
                .doc(userFirebaseUid)
                .set(profileData, SetOptions(merge: true)),
          ]);

          // Use the synced name
          passengerName = profileData['displayName'] as String;
          passengerEmail = currentUser.email;

          debugPrint('🔥 Synced user profile to Firestore: $passengerName');
        }

        // If we still don't have a good name, try to fetch from Firestore
        if (passengerName == 'Passenger') {
          final profileDoc = await firestore
              .collection('profiles')
              .doc(userFirebaseUid)
              .get();

          if (profileDoc.exists) {
            final profileData = profileDoc.data() as Map<String, dynamic>;
            passengerName = profileData['displayName'] ??
                profileData['fullName'] ??
                profileData['name'] ?? 'Passenger';
            passengerEmail = profileData['email'] ?? '';
          }
        }

        debugPrint('🔥 Resolved passenger name for sync: $passengerName');
      } catch (e) {
        debugPrint(
            '⚠️ Failed to sync/fetch passenger profile, using fallback: $e');
        // Use fallback from AuthService
        final currentUser = _authService.currentUser;
        if (currentUser != null) {
          passengerName =
              currentUser.displayName ?? currentUser.email.split('@')[0];
          passengerEmail = currentUser.email;
        }
      }

      // 🔥 ENHANCED: Create comprehensive ride data with proper passenger identification
      final enhancedRideData = {
        'userId': ride.userId,
        'passengerName': passengerName,
        'passengerEmail': passengerEmail,
        'driverName': ride.driverName,
        'plateNumber': ride.plateNumber,
        'mtopNumber': ride.mtopNumber,
        'permitNumber': ride.mtopNumber, // Alias for admin queries
        'rideStartTime': Timestamp.fromDate(ride.rideStartTime),
        'rideTime': Timestamp.fromDate(ride.rideStartTime), // Alias for admin
        'rideEndTime': ride.rideEndTime != null ? Timestamp.fromDate(
            ride.rideEndTime!) : null,
        'messageSent': ride.messageSent,
        'messageStatus': ride.messageStatus,
        'qrCodeData': ride.qrCodeData,
        'timestamp': Timestamp.fromDate(ride.rideStartTime), // For sorting
        'createdAt': Timestamp.fromDate(ride.createdAt),
        'updatedAt': FieldValue.serverTimestamp(),
        'appVersion': '2.0',
        'dataSource': 'mobile_app',
        'syncedAt': FieldValue.serverTimestamp(),
      };

      if (ride.firebaseId != null) {
        // Update existing document
        await firestore
            .collection('users')
            .doc(userFirebaseUid)
            .collection('rides')
            .doc(ride.firebaseId!)
            .update(enhancedRideData);
      } else {
        // Create new document
        final docRef = await firestore
            .collection('users')
            .doc(userFirebaseUid)
            .collection('rides')
            .add(enhancedRideData);

        // 🔥 FIX: Properly update ride with Firebase ID using Hive box
        if (_rideBox != null) {
          // Find the ride in the box and update it
          final rideKey = _rideBox!.keys.firstWhere(
                (key) => _rideBox!.get(key)?.id == ride.id,
            orElse: () => null,
          );

          if (rideKey != null) {
            final existingRide = _rideBox!.get(rideKey);
            if (existingRide != null) {
              // Update the existing ride object
              existingRide.firebaseId = docRef.id;
              existingRide.isSynced = true;
              existingRide.updatedAt = DateTime.now();
              await existingRide
                  .save(); // This will work because it's in the box
            }
          }
        }
      }

      // 🔥 ENHANCED: Also save to global rideHistory collection for admin monitoring
      final location = await _getCurrentLocationSafely();
      final rideHistoryData = {
        'userId': userFirebaseUid,
        'passengerName': passengerName,
        'passengerEmail': passengerEmail,
        'driverName': ride.driverName,
        'plateNumber': ride.plateNumber,
        'permitNumber': ride.mtopNumber,
        'rideTime': Timestamp.fromDate(ride.rideStartTime),
        'timestamp': Timestamp.fromDate(ride.rideStartTime),
        'location': location,
        'status': 'active',
        'messageStatus': ride.messageStatus,
        'syncedAt': FieldValue.serverTimestamp(),
        'source': 'mobile_app_enhanced',
        'appVersion': '2.0',
      };

      // Generate unique ride history ID
      final rideHistoryId = '${userFirebaseUid}_${ride.rideStartTime
          .millisecondsSinceEpoch}';

      await firestore
          .collection('rideHistory')
          .doc(rideHistoryId)
          .set(rideHistoryData, SetOptions(merge: true));

      // 🔥 FIX: Mark as synced properly using Hive box operations
      if (_rideBox != null) {
        // Find the ride in the box and mark it as synced
        final rideKey = _rideBox!.keys.firstWhere(
              (key) => _rideBox!.get(key)?.id == ride.id,
          orElse: () => null,
        );

        if (rideKey != null) {
          final existingRide = _rideBox!.get(rideKey);
          if (existingRide != null) {
            existingRide.isSynced = true;
            existingRide.updatedAt = DateTime.now();
            await existingRide.save(); // This will work because it's in the box
          }
        }
      }

      debugPrint('✅ Enhanced ride sync completed: $passengerName -> ${ride
          .driverName}');
    } catch (e) {
      debugPrint('❌ Error syncing ride ${ride.id}: $e');
      rethrow;
    }
  }


  // Download data from Firebase to local storage
  Future<SyncResult> downloadFromFirebase() async {
    if (!_networkService.isConnected) {
      return SyncResult.failure('No internet connection');
    }

    if (!_isFirebaseAvailable) {
      return SyncResult.failure('Firebase is not available');
    }

    final currentUser = _authService.currentUser;
    if (currentUser?.firebaseUid == null) {
      return SyncResult.failure('Firebase authentication required');
    }

    try {
      _isSyncing = true;
      _syncStatus = 'syncing';
      notifyListeners();

      int itemsDownloaded = 0;

      // Download rides
      final firestore = _firestore;
      if (firestore == null) {
        throw Exception('Firebase is not initialized');
      }
      final ridesSnapshot = await firestore
          .collection('users')
          .doc(currentUser!.firebaseUid!)
          .collection('rides')
          .get();

      for (final doc in ridesSnapshot.docs) {
        await _createOrUpdateLocalRide(doc);
        itemsDownloaded++;
      }

      // Download messages
      final messagesSnapshot = await firestore
          .collection('users')
          .doc(currentUser.firebaseUid!)
          .collection('messages')
          .get();

      for (final doc in messagesSnapshot.docs) {
        await _createOrUpdateLocalMessage(doc);
        itemsDownloaded++;
      }

      // Download drivers from the global drivers collection
      try {
        final driversSnapshot = await firestore
            .collection('drivers')
            .orderBy('dateRegistered', descending: true)
            .get();

        for (final doc in driversSnapshot.docs) {
          await _createOrUpdateLocalDriver(doc);
          itemsDownloaded++;
        }
      } catch (e) {
        debugPrint('Error downloading drivers: $e');
        // Continue with other syncing operations
      }

      await _saveLastSyncTime();

      _syncStatus = 'completed';
      _isSyncing = false;
      notifyListeners();

      if (kDebugMode) {
        debugPrint(
            'SyncService: Download completed - $itemsDownloaded items downloaded');
      }

      return SyncResult.success(
          'Download completed successfully', itemsDownloaded);
    } catch (e) {
      _syncStatus = 'error';
      _syncError = e.toString();
      _isSyncing = false;
      notifyListeners();

      if (kDebugMode) {
        debugPrint('SyncService: Download failed: $e');
      }

      return SyncResult.failure('Download failed: ${e.toString()}');
    }
  }

  Future<void> _createOrUpdateLocalRide(QueryDocumentSnapshot doc) async {
    try {
      final data = doc.data() as Map<String, dynamic>;

      // Check if ride already exists locally
      final existingRide = _rideBox?.values
          .where((ride) => ride.firebaseId == doc.id)
          .firstOrNull;

      if (existingRide != null) {
        // 🔥 FIX: Update existing ride using proper Hive box operations
        if (existingRide.isInBox) {
          // Update the existing ride object
          existingRide.driverName = data['driverName'];
          existingRide.plateNumber = data['plateNumber'];
          existingRide.mtopNumber = data['mtopNumber'];
          existingRide.rideStartTime =
              (data['rideStartTime'] as Timestamp).toDate();
          existingRide.rideEndTime = data['rideEndTime'] != null
              ? (data['rideEndTime'] as Timestamp).toDate()
              : null;
          existingRide.messageSent = data['messageSent'] ?? false;
          existingRide.messageStatus = data['messageStatus'];
          existingRide.qrCodeData = data['qrCodeData'];
          existingRide.isSynced = true;
          existingRide.updatedAt = DateTime.now();
          await existingRide.save();
        } else {
          // Find the ride in the box by key and update it
          final rideKey = _rideBox!.keys.firstWhere(
                (key) => _rideBox!.get(key)?.firebaseId == doc.id,
            orElse: () => null,
          );

          if (rideKey != null) {
            final rideToUpdate = _rideBox!.get(rideKey);
            if (rideToUpdate != null) {
              rideToUpdate.driverName = data['driverName'];
              rideToUpdate.plateNumber = data['plateNumber'];
              rideToUpdate.mtopNumber = data['mtopNumber'];
              rideToUpdate.rideStartTime =
                  (data['rideStartTime'] as Timestamp).toDate();
              rideToUpdate.rideEndTime = data['rideEndTime'] != null
                  ? (data['rideEndTime'] as Timestamp).toDate()
                  : null;
              rideToUpdate.messageSent = data['messageSent'] ?? false;
              rideToUpdate.messageStatus = data['messageStatus'];
              rideToUpdate.qrCodeData = data['qrCodeData'];
              rideToUpdate.isSynced = true;
              rideToUpdate.updatedAt = DateTime.now();
              await rideToUpdate.save();
            }
          }
        }
      } else {
        // Create new ride
        final newRide = RideLog(
          id: DateTime
              .now()
              .millisecondsSinceEpoch
              .toString(),
          userId: data['userId'],
          driverName: data['driverName'],
          plateNumber: data['plateNumber'],
          mtopNumber: data['mtopNumber'],
          rideStartTime: (data['rideStartTime'] as Timestamp).toDate(),
          rideEndTime: data['rideEndTime'] != null
              ? (data['rideEndTime'] as Timestamp).toDate()
              : null,
          createdAt: (data['createdAt'] as Timestamp).toDate(),
          updatedAt: DateTime.now(),
          messageSent: data['messageSent'] ?? false,
          messageStatus: data['messageStatus'],
          qrCodeData: data['qrCodeData'],
          firebaseId: doc.id,
          isSynced: true,
        );
        if (_rideBox != null) {
          await _rideBox!.add(newRide);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SyncService: Error creating/updating local ride: $e');
      }
    }
  }

  Future<void> _createOrUpdateLocalMessage(QueryDocumentSnapshot doc) async {
    try {
      final data = doc.data() as Map<String, dynamic>;

      // Check if message already exists locally
      final existingMessage = _messageBox?.values
          .where((msg) => msg.firebaseId == doc.id)
          .firstOrNull;

      if (existingMessage != null) {
        // 🔥 FIX: Update existing message using proper Hive box operations
        if (existingMessage.isInBox) {
          // Update the existing message object
          existingMessage.content = data['content'];
          existingMessage.messageType = data['messageType'];
          existingMessage.recipient = data['recipient'];
          existingMessage.status = data['status'];
          existingMessage.errorMessage = data['errorMessage'];
          existingMessage.isSynced = true;
          existingMessage.updatedAt = DateTime.now();
          await existingMessage.save();
        } else {
          // Find the message in the box by key and update it
          final messageKey = _messageBox!.keys.firstWhere(
                (key) => _messageBox!.get(key)?.firebaseId == doc.id,
            orElse: () => null,
          );

          if (messageKey != null) {
            final messageToUpdate = _messageBox!.get(messageKey);
            if (messageToUpdate != null) {
              messageToUpdate.content = data['content'];
              messageToUpdate.messageType = data['messageType'];
              messageToUpdate.recipient = data['recipient'];
              messageToUpdate.status = data['status'];
              messageToUpdate.errorMessage = data['errorMessage'];
              messageToUpdate.isSynced = true;
              messageToUpdate.updatedAt = DateTime.now();
              await messageToUpdate.save();
            }
          }
        }
      } else {
        // Create new message
        final newMessage = Message(
          id: DateTime
              .now()
              .millisecondsSinceEpoch
              .toString(),
          userId: data['userId'],
          rideLogId: data['rideLogId'],
          content: data['content'],
          messageType: data['messageType'],
          recipient: data['recipient'],
          status: data['status'],
          createdAt: (data['createdAt'] as Timestamp).toDate(),
          updatedAt: DateTime.now(),
          errorMessage: data['errorMessage'],
          firebaseId: doc.id,
          isSynced: true,
        );
        if (_messageBox != null) {
          await _messageBox!.add(newMessage);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('SyncService: Error creating/updating local message: $e');
      }
    }
  }

  // Get sync statistics
  Map<String, dynamic> get syncStatistics {
    int unsyncedRides = 0;
    int unsyncedMessages = 0;
    int unsyncedDrivers = 0;

    // Count unsynced items with safe casting
    if (_rideBox != null) {
      try {
        final rideValues = _rideBox!.values.cast<RideLog>();
        unsyncedRides = rideValues
            .where((ride) => !ride.isSynced)
            .length;
      } catch (e) {
        debugPrint('SyncService: Error counting rides in statistics: $e');
      }
    }

    if (_messageBox != null) {
      try {
        final messageValues = _messageBox!.values.cast<Message>();
        unsyncedMessages = messageValues
            .where((msg) => !msg.isSynced)
            .length;
      } catch (e) {
        debugPrint('SyncService: Error counting messages in statistics: $e');
      }
    }

    if (_driverBox != null) {
      try {
        final driverValues = _driverBox!.values.cast<Driver>();
        unsyncedDrivers = driverValues.where((driver) {
          final lastUpdated = driver.lastUpdated;
          return lastUpdated == null || lastUpdated.isBefore(
              DateTime.now().subtract(const Duration(minutes: 5)));
        }).length;
      } catch (e) {
        debugPrint('SyncService: Error counting drivers in statistics: $e');
      }
    }

    return {
      'lastSyncTime': _lastSyncTime?.toIso8601String(),
      'unsyncedRides': unsyncedRides,
      'unsyncedMessages': unsyncedMessages,
      'unsyncedDrivers': unsyncedDrivers,
      'totalUnsynced': unsyncedRides + unsyncedMessages + unsyncedDrivers,
      'syncStatus': _syncStatus,
      'syncProgress': syncProgress,
      'isSyncing': _isSyncing,
    };
  }

  // Force sync specific item
  Future<SyncResult> syncRide(RideLog ride) async {
    if (!_networkService.isConnected) {
      return SyncResult.failure('No internet connection');
    }

    final currentUser = _authService.currentUser;
    final firebaseUid = currentUser?.firebaseUid;
    if (firebaseUid == null) {
      return SyncResult.failure('Firebase authentication required');
    }

    try {
      await _syncRideToFirestore(ride, firebaseUid);
      return SyncResult.success('Ride synced successfully', 1);
    } catch (e) {
      return SyncResult.failure('Failed to sync ride: ${e.toString()}');
    }
  }

  // Force sync specific driver
  Future<SyncResult> syncDriver(Driver driver) async {
    if (!_networkService.isConnected) {
      return SyncResult.failure('No internet connection');
    }

    try {
      await _syncDriverToFirestore(driver);
      return SyncResult.success('Driver synced successfully', 1);
    } catch (e) {
      return SyncResult.failure('Failed to sync driver: ${e.toString()}');
    }
  }

  @override
  void dispose() {
    _networkService.removeOnlineCallback(_onNetworkOnline);
    _stopBackgroundSync();
    super.dispose();
  }


  /// Get unsynced activities from Hive box
  Future<List<dynamic>> _getUnsyncedActivities() async {
    try {
      // 🔥 FIX: Properly handle box opening to prevent "already open" errors
      Box activitiesBox;
      if (Hive.isBoxOpen('activities')) {
        activitiesBox = Hive.box('activities');
        debugPrint('SyncService: Using existing activities box');
      } else {
        try {
          activitiesBox = await Hive.openBox('activities');
          debugPrint('SyncService: Opened new activities box');
        } catch (e) {
          // If opening fails, try to get the box if it's already open
          if (Hive.isBoxOpen('activities')) {
            activitiesBox = Hive.box('activities');
            debugPrint('SyncService: Fallback to existing activities box');
          } else {
            debugPrint('SyncService: Could not access activities box: $e');
            return [];
          }
        }
      }

      final unsyncedActivities = activitiesBox.values.where((activity) {
        // Check if activity has a synced property and it's false
        if (activity is Map) {
          return activity['synced'] != true;
        }
        // For other types, assume they have a synced property
        try {
          return !(activity.synced ?? false);
        } catch (e) {
          debugPrint(
              'SyncService: Could not check sync status for activity: $e');
          return false;
        }
      }).toList();

      debugPrint('SyncService: Found ${unsyncedActivities
          .length} unsynced activities');
      return unsyncedActivities;
    } catch (e) {
      debugPrint('SyncService: Error getting unsynced activities: $e');
      return [];
    }
  }

  // Sync individual driver to Firestore
  Future<void> _syncDriverToFirestore(Driver driver) async {
    try {
      // Sync to the main drivers collection
      final firestore = _firestore;
      if (firestore == null) {
        throw Exception('Firebase is not initialized');
      }
      await firestore
          .collection('drivers')
          .doc(driver.id)
          .set(driver.toFirestore(), SetOptions(merge: true));

      // Update the driver's lastUpdated timestamp locally
      final updatedDriver = driver.copyWith(lastUpdated: DateTime.now());
      await _driverBox!.put(driver.id, updatedDriver);

      debugPrint('Driver ${driver.id} synced to Firestore successfully');
    } catch (e) {
      debugPrint('Error syncing driver ${driver.id} to Firestore: $e');
      rethrow;
    }
  }

  Future<void> _createOrUpdateLocalDriver(QueryDocumentSnapshot doc) async {
    try {
      final driver = Driver.fromFirestore(
          doc.data() as Map<String, dynamic>, doc.id);

      // Check if driver already exists locally
      final existingDriver = _driverBox?.values
          .where((d) => d.id == driver.id)
          .firstOrNull;

      if (existingDriver != null) {
        // Update existing driver if Firebase version is newer
        if (driver.lastUpdated != null &&
            (existingDriver.lastUpdated == null ||
                driver.lastUpdated!.isAfter(existingDriver.lastUpdated!))) {
          await _driverBox!.put(driver.id, driver);
          debugPrint('Updated local driver: ${driver.id}');
        }
      } else {
        // Create new local driver
        await _driverBox!.put(driver.id, driver);
        debugPrint('Created new local driver: ${driver.id}');
      }
    } catch (e) {
      debugPrint('Error creating/updating local driver: $e');
    }
  }

  /// Sync activity to Firestore with enhanced QR scan data
  Future<void> _syncActivityToFirestore(dynamic activity,
      String userFirebaseUid) async {
    try {
      Map<String, dynamic> activityData;
      String activityId;

      // Handle different activity formats
      if (activity is Map<String, dynamic>) {
        // 🔥 CRITICAL FIX: Handle Map objects properly - don't call toFirestore()
        activityData = Map<String, dynamic>.from(activity);
        activityId = activity['id']?.toString() ?? DateTime
            .now()
            .millisecondsSinceEpoch
            .toString();

        // Convert timestamp to Firestore Timestamp if it's a DateTime
        if (activityData['timestamp'] is DateTime) {
          activityData['timestamp'] =
              Timestamp.fromDate(activityData['timestamp'] as DateTime);
        } else if (activityData['timestamp'] is String) {
          try {
            final parsedDate = DateTime.parse(activityData['timestamp']);
            activityData['timestamp'] = Timestamp.fromDate(parsedDate);
          } catch (e) {
            activityData['timestamp'] = FieldValue.serverTimestamp();
          }
        } else {
          activityData['timestamp'] = FieldValue.serverTimestamp();
        }

        // Ensure required fields exist
        activityData['userId'] = activityData['userId'] ?? userFirebaseUid;
        activityData['synced'] = true;
        activityData['syncedAt'] = FieldValue.serverTimestamp();
      } else if (activity is Map) {
        // 🔥 CRITICAL FIX: Handle Map<dynamic, dynamic> objects properly
        activityData = <String, dynamic>{};

        // Convert dynamic map to string map
        activity.forEach((key, value) {
          activityData[key.toString()] = value;
        });

        activityId = activityData['id']?.toString() ?? DateTime
            .now()
            .millisecondsSinceEpoch
            .toString();

        // Convert timestamp to Firestore Timestamp if it's a DateTime
        if (activityData['timestamp'] is DateTime) {
          activityData['timestamp'] =
              Timestamp.fromDate(activityData['timestamp'] as DateTime);
        } else if (activityData['timestamp'] is String) {
          try {
            final parsedDate = DateTime.parse(activityData['timestamp']);
            activityData['timestamp'] = Timestamp.fromDate(parsedDate);
          } catch (e) {
            activityData['timestamp'] = FieldValue.serverTimestamp();
          }
        } else {
          activityData['timestamp'] = FieldValue.serverTimestamp();
        }

        // Ensure required fields exist
        activityData['userId'] = activityData['userId'] ?? userFirebaseUid;
        activityData['synced'] = true;
        activityData['syncedAt'] = FieldValue.serverTimestamp();
      } else if (activity is Activity) {
        // For Activity objects, use the toFirestore method
        activityData = activity.toFirestore();
        activityId = activity.id;
      } else {
        // Try to extract data using dynamic access
        try {
          activityData = {
            'id': activity.id ?? DateTime
                .now()
                .millisecondsSinceEpoch
                .toString(),
            'userId': activity.userId ?? userFirebaseUid,
            'userName': activity.userName ?? 'QRide User',
            'activityType': activity.activityType ?? 'unknown',
            'generatedMessage': activity.generatedMessage ?? '',
            'timestamp': activity.timestamp is DateTime
                ? Timestamp.fromDate(activity.timestamp)
                : FieldValue.serverTimestamp(),
            'messageStatus': activity.messageStatus ?? 'pending',
            'emergencyContacts': activity.emergencyContacts ?? [],
            'synced': true,
            'syncedAt': FieldValue.serverTimestamp(),
          };

          // Add optional fields if they exist
          if (activity.phoneNumber != null) {
            activityData['phoneNumber'] = activity.phoneNumber;
          }
          if (activity.driverInfo != null) {
            activityData['driverInfo'] = activity.driverInfo;
          }
          if (activity.location != null) {
            activityData['location'] = activity.location;
          }
          if (activity.incidentType != null) {
            activityData['incidentType'] = activity.incidentType;
          }

          activityId = activityData['id'] as String;
        } catch (e) {
          debugPrint('❌ Cannot extract data from activity object: $e');
          throw Exception(
              'Unsupported activity format: ${activity.runtimeType}');
        }
      }

      // Enhanced data for QR scan activities
      if (activityData['activityType'] == 'qr_scan') {
        activityData['enhanced'] = true;
        activityData['sync_timestamp'] = FieldValue.serverTimestamp();
        activityData['app_version'] = '2.0';
      }

      final firestore = _firestore;
      if (firestore == null) {
        throw Exception('Firebase is not initialized');
      }
      await firestore
          .collection('users')
          .doc(userFirebaseUid)
          .collection('activities')
          .doc(activityId)
          .set(activityData, SetOptions(merge: true));

      // 🔥 FIX: Mark as synced locally with proper error handling
      try {
        if (activity is Map<String, dynamic>) {
          // For Map activities, try to update in the activities box
          final activitiesBox = Hive.box('activities');
          final activityKey = activitiesBox.keys.firstWhere(
                (key) {
              final boxActivity = activitiesBox.get(key);
              if (boxActivity is Map<String, dynamic>) {
                return boxActivity['id'] == activityId;
              } else if (boxActivity != null) {
                try {
                  return boxActivity.id == activityId;
                } catch (e) {
                  return false;
                }
              }
              return false;
            },
            orElse: () => null,
          );

          if (activityKey != null) {
            final existingActivity = activitiesBox.get(activityKey);
            if (existingActivity is Map<String, dynamic>) {
              existingActivity['synced'] = true;
              existingActivity['syncedAt'] = DateTime.now().toIso8601String();
              await activitiesBox.put(activityKey, existingActivity);
            } else if (existingActivity != null) {
              try {
                existingActivity.synced = true;
                await existingActivity.save();
              } catch (e) {
                debugPrint('Could not mark activity as synced: $e');
              }
            }
          }
        } else if (activity is Map) {
          // For Map<dynamic, dynamic> activities, try to update in the activities box
          final activitiesBox = Hive.box('activities');
          final activityKey = activitiesBox.keys.firstWhere(
                (key) {
              final boxActivity = activitiesBox.get(key);
              if (boxActivity is Map) {
                return boxActivity['id']?.toString() == activityId;
              } else if (boxActivity != null) {
                try {
                  return boxActivity.id == activityId;
                } catch (e) {
                  return false;
                }
              }
              return false;
            },
            orElse: () => null,
          );

          if (activityKey != null) {
            final existingActivity = activitiesBox.get(activityKey);
            if (existingActivity is Map) {
              existingActivity['synced'] = true;
              existingActivity['syncedAt'] = DateTime.now().toIso8601String();
              await activitiesBox.put(activityKey, existingActivity);
            } else if (existingActivity != null) {
              try {
                existingActivity.synced = true;
                await existingActivity.save();
              } catch (e) {
                debugPrint('Could not mark activity as synced: $e');
              }
            }
          }
        } else if (activity is Activity) {
          // For Activity objects
          if (activity.isInBox) {
            activity.synced = true;
            await activity.save();
          } else {
            // Find the activity in the box and update it
            final activitiesBox = Hive.box('activities');
            final activityKey = activitiesBox.keys.firstWhere(
                  (key) {
                final boxActivity = activitiesBox.get(key);
                if (boxActivity is Activity && boxActivity.id == activityId) {
                  return true;
                }
                return false;
              },
              orElse: () => null,
            );

            if (activityKey != null) {
              final existingActivity = activitiesBox.get(
                  activityKey) as Activity;
              existingActivity.synced = true;
              await activitiesBox.put(activityKey, existingActivity);
            }
          }
        } else {
          // For other dynamic objects
          try {
            if (activity.isInBox) {
              activity.synced = true;
              await activity.save();
            }
          } catch (e) {
            debugPrint('Could not mark dynamic activity as synced: $e');
          }
        }
        debugPrint(
            '✅ Activity synced to Firestore: $activityId (sync throttling for activities is enabled: only a limited number will sync per run)');
      } catch (e) {
        debugPrint('Could not mark activity as synced locally: $e');
        // Still consider the Firebase sync successful
        debugPrint(
            'Activity synced to Firestore (local update failed): $activityId (activity sync is throttled/batched)');
      }
    } catch (e) {
      debugPrint('Error syncing activity to Firestore: $e');
      debugPrint('Activity type: ${activity.runtimeType}');
      debugPrint('Activity data: $activity');
      rethrow;
    }
  }
}

class SyncResult {
  final bool success;
  final String message;
  final int? itemCount;

  const SyncResult._(
      {required this.success, required this.message, this.itemCount});

  factory SyncResult.success(String message, [int? itemCount]) =>
      SyncResult._(success: true, message: message, itemCount: itemCount);

  factory SyncResult.failure(String message) =>
      SyncResult._(success: false, message: message);
}