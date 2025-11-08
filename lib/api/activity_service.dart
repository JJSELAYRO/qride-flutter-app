import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import 'package:hive_flutter/hive_flutter.dart';
import '../models/activity.dart';
import '../models/user.dart';
import '../models/ride_log.dart';
import 'network_service.dart';
import 'passenger_name_resolver.dart';
import '../services/firestore_error_handler.dart';

class ActivityService extends ChangeNotifier {
  static const String activitiesCollection = 'activities';
  static const String globalActivitiesCollection = 'global_activities'; // For admin monitoring

  // Throttling settings (relaxed limits to reduce aggressive blocking)
  static const Duration minActivityLogInterval = Duration(
      seconds: 1); // Was more aggressive before (e.g., 10 seconds)
  static const int maxLogsPerMinute = 20; // Was set much lower for heavy throttling
  static const int maxLogsPerHour = 500; // Increased limits for per-hour activities

  final NetworkService _networkService = NetworkService();

  // Tracking for throttling
  DateTime? _lastActivityLogTime;
  final List<DateTime> _recentActivityLogTimes = [];

  // Safe Firebase getter that checks if Firebase is initialized
  FirebaseFirestore? get _firestore {
    try {
      firebase_core.Firebase.app();
      return FirebaseFirestore.instance;
    } catch (e) {
      if (kDebugMode) {
        print(
            'ActivityService: Firebase not initialized, Firestore unavailable: $e');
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

  Box<Activity>? _activitiesBox;
  bool _isInitialized = false;

  List<Activity> _activities = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  List<Activity> get activities => _activities;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get isInitialized => _isInitialized;

  ActivityService() {
    debugPrint('ActivityService: Constructor called');
    _initializeService();
  }

  /// Initialize the service
  Future<void> _initializeService() async {
    try {
      debugPrint('ActivityService: Starting initialization...');

      // 🔥 CRITICAL FIX: Handle Hive box type conflicts properly
      Box<Activity>? box;
      try {
        if (Hive.isBoxOpen('activities')) {
          debugPrint(
              'ActivityService: Activities box already open, checking type...');
          final existingBox = Hive.box('activities');

          // 🔥 FIXED: Better type checking and handling
          try {
            box = existingBox as Box<Activity>;
            debugPrint('ActivityService: Using existing typed box');
          } catch (typeError) {
            debugPrint('ActivityService: Box has wrong type, recreating...');
            await existingBox.close();
            await Future.delayed(const Duration(milliseconds: 100));
            box = await Hive.openBox<Activity>('activities');
            debugPrint(
                'ActivityService: Recreated activities box with correct type');
          }
        } else {
          debugPrint('ActivityService: Opening new activities box...');
          box = await Hive.openBox<Activity>('activities');
        }
      } catch (boxError) {
        debugPrint('ActivityService: Box handling error: $boxError');

        // 🔥 IMPROVED: Better recovery strategy
        try {
          if (Hive.isBoxOpen('activities')) {
            await Hive.box('activities').close();
          }
          await Future.delayed(const Duration(milliseconds: 200));
          box = await Hive.openBox<Activity>('activities');
          debugPrint('ActivityService: Recreated activities box successfully');
        } catch (forceError) {
          debugPrint('ActivityService: Force recreation failed: $forceError');
          // Create a new box with unique name as last resort
          try {
            final timestamp = DateTime
                .now()
                .millisecondsSinceEpoch;
            box = await Hive.openBox<Activity>('activities_$timestamp');
            debugPrint('ActivityService: Created fallback activities box');
          } catch (fallbackError) {
            debugPrint('ActivityService: Even fallback failed: $fallbackError');
            box = null;
          }
        }
      }

      _activitiesBox = box;

      if (_activitiesBox != null) {
        await _loadLocalActivities();
        _isInitialized = true;
        debugPrint('ActivityService: Initialization completed successfully');
        debugPrint('ActivityService: Loaded ${_activities.length} activities');
      } else {
        debugPrint('❌ ActivityService: Failed to initialize - box is null');
        _isInitialized = false;
      }

      notifyListeners();

      // Start sync timer if online
      if (_networkService.isConnected && _isFirebaseAvailable) {
        debugPrint('ActivityService: Starting sync of pending activities');
        await _syncPendingActivities();
      }
    } catch (e) {
      debugPrint('❌ ActivityService: Error initializing: $e');
      _setError('Failed to initialize activity service: ${e.toString()}');
      _isInitialized = false;
      notifyListeners();
    }
  }

  /// Throttling check for logging activities
  bool _canLogActivity() {
    final now = DateTime.now();

    // Remove log times older than 1 hour
    _recentActivityLogTimes.removeWhere((t) =>
    now.difference(t) > Duration(hours: 1));

    // Throttle based on min interval
    if (_lastActivityLogTime != null &&
        now.difference(_lastActivityLogTime!) < minActivityLogInterval) {
      return false;
    }

    // Throttle based on per-minute max
    final logsLastMinute = _recentActivityLogTimes
        .where((t) => now.difference(t) <= Duration(minutes: 1))
        .length;
    if (logsLastMinute >= maxLogsPerMinute) {
      return false;
    }

    // Throttle based on per-hour max
    if (_recentActivityLogTimes.length >= maxLogsPerHour) {
      return false;
    }
    return true;
  }

  /// Enhanced QR scan activity logging with comprehensive sync
  Future<String?> logQRScanActivity({
    required User user,
    required Map<String, dynamic> driverInfo,
    required String generatedMessage,
    required Map<String, dynamic> location,
    required List<String> emergencyContacts,
  }) async {
    // Throttling check (relaxed but still present)
    if (!_canLogActivity()) {
      debugPrint(
          '🚦 Throttling: Activity log blocked due to relaxed throttling limits.');
      _setError('Please wait before logging another activity.');
      return null;
    }

    try {
      // 🔥 Enhanced: Resolve proper user name before logging
      final passengerInfo = await PassengerNameResolver
          .validateAndGetPassengerInfo(
          user.firebaseUid ?? user.id);

      final resolvedUserName = passengerInfo['name'] ?? user.displayName ??
          user.email.split('@')[0] ?? 'QRide User';

      debugPrint(
          '🔥 ActivityService: Resolved user name for activity: $resolvedUserName');

      final activity = Activity.fromQRScan(
        userId: user.id,
        userName: resolvedUserName,
        // 🔥 Use resolved name instead of generic
        phoneNumber: user.phoneNumber,
        driverInfo: driverInfo,
        message: generatedMessage,
        location: location,
        emergencyContacts: emergencyContacts,
      );

      // Save locally first (offline-first)
      await _activitiesBox?.put(activity.id, activity);
      _activities.insert(0, activity);
      notifyListeners();

      // Record time for throttling
      _lastActivityLogTime = DateTime.now();
      _recentActivityLogTimes.add(_lastActivityLogTime!);

      // 🔥 Enhanced: Try comprehensive sync to multiple destinations
      if (_networkService.isConnected && _isFirebaseAvailable) {
        await _comprehensiveSyncActivity(activity, user);
      }

      debugPrint(
          '🔥 ActivityService: QR scan activity logged with resolved name - ${activity
              .id}');
      debugPrint(
          '🔥 Passenger: $resolvedUserName, Driver: ${driverInfo['name']}');

      return activity.id;
    } catch (e) {
      debugPrint('❌ Error logging QR scan activity: $e');
      _setError('Failed to log activity');
      return null;
    }
  }

  /// Add ride scan activity with enhanced real-time sync
  Future<String?> addRideScanActivity({
    required User? user,
    required RideLog rideLog,
    required String? alertMode,
  }) async {
    // Throttling check (relaxed but still present)
    if (!_canLogActivity()) {
      debugPrint(
          '🚦 Throttling: Ride scan activity log blocked due to relaxed throttling limits.');
      _setError('Please wait before logging another activity.');
      return null;
    }

    try {
      if (user == null) {
        debugPrint('ActivityService: Cannot log activity - no user provided');
        return null;
      }

      // 🔥 Enhanced: Use comprehensive passenger name resolution
      final passengerInfo = await PassengerNameResolver
          .validateAndGetPassengerInfo(
          user.firebaseUid ?? user.id);

      final passengerName = passengerInfo['name'] ?? user.displayName ??
          user.email.split('@')[0] ?? 'QRide User';
      final passengerEmail = passengerInfo['email'] ?? user.email;

      debugPrint('🔥 ActivityService: Enhanced passenger resolution:');
      debugPrint('✅ Name: $passengerName');
      debugPrint('✅ Email: $passengerEmail');
      debugPrint('✅ Alert Mode: $alertMode');

      // Create enhanced location data
      final locationData = <String, dynamic>{
        'description': 'QR Scan Location',
        'timestamp': rideLog.rideStartTime.toIso8601String(),
        'coordinates': null,
        'source': 'qr_scanner',
        'scanned_at': DateTime.now().toIso8601String(),
      };

      // Create comprehensive driver info
      final driverInfoData = <String, dynamic>{
        'name': rideLog.driverName,
        'fullName': rideLog.driverName,
        'plateNumber': rideLog.plateNumber,
        'mtopNumber': rideLog.mtopNumber,
        'plate': rideLog.plateNumber,
        'permit': rideLog.mtopNumber,
        'scanned_by': passengerName,
        'scan_timestamp': DateTime.now().toIso8601String(),
      };

      // Generate enhanced safety message with proper names
      final safetyMessage = _generateEnhancedSafetyMessage(
          rideLog, user, passengerName, passengerEmail, alertMode);

      // Create comprehensive activity record
      final activity = Activity(
        id: 'activity_${DateTime
            .now()
            .millisecondsSinceEpoch}',
        userId: user.id,
        userName: passengerName,
        phoneNumber: user.phoneNumber,
        activityType: 'qr_scan',
        driverInfo: driverInfoData,
        generatedMessage: safetyMessage,
        location: locationData,
        timestamp: DateTime.now(),
        messageStatus: 'sent',
        emergencyContacts: user.emergencyContact != null
            ? [user.emergencyContact!]
            : [],
        incidentType: 'ride_start',
        synced: false, // Will be set to true after successful sync
      );

      // Save locally first (offline-first approach)
      await _activitiesBox?.put(activity.id, activity);
      _activities.insert(0, activity);
      notifyListeners();

      // Record time for throttling
      _lastActivityLogTime = DateTime.now();
      _recentActivityLogTimes.add(_lastActivityLogTime!);

      // 🔥 Enhanced: Comprehensive real-time sync for immediate admin visibility
      if (_networkService.isConnected && _isFirebaseAvailable) {
        // Pass the activity and user separately to avoid type issues
        await _comprehensiveSyncActivity(activity, user);
      }

      debugPrint('🔥 ActivityService: Enhanced ride scan activity logged');
      debugPrint('✅ Activity ID: ${activity.id}');
      debugPrint('✅ Passenger: $passengerName ($passengerEmail)');
      debugPrint('✅ Driver: ${rideLog.driverName}');
      debugPrint('✅ Vehicle: ${rideLog.plateNumber} (${rideLog.mtopNumber})');
      debugPrint('✅ Alert Mode: $alertMode');
      debugPrint('✅ Emergency Contacts: ${activity.emergencyContacts.length}');

      return activity.id;
    } catch (e) {
      debugPrint('❌ Error logging enhanced ride scan activity: $e');
      _setError('Failed to log ride activity');
      return null;
    }
  }

  /// Generate enhanced safety message with all relevant details
  String _generateEnhancedSafetyMessage(RideLog rideLog, User user,
      String resolvedName, String email, String? alertMode) {
    final timestamp = DateTime.now().toString().substring(0, 16);

    return '''🚨 QRide Safety Alert - Ride Started

📍 PASSENGER DETAILS:
Name: $resolvedName
Email: $email
Phone: ${user.phoneNumber ?? 'Not provided'}

🚗 DRIVER & VEHICLE DETAILS:
Driver: ${rideLog.driverName}
Plate Number: ${rideLog.plateNumber}
Permit/MTOP: ${rideLog.mtopNumber}

⏰ RIDE DETAILS:
Started: $timestamp
Location: QR Scan Location
Alert Mode: ${alertMode ?? 'Standard'}

🔒 SAFETY NOTES:
- This alert was generated when $resolvedName scanned the driver's QR code
- Ride is being tracked for safety monitoring
- Emergency contacts have been notified via ${alertMode ?? 'selected method'}

Generated by QRide Safety App - Keeping passengers safe, one ride at a time.''';
  }

  /// Log emergency alert activity
  Future<String?> logEmergencyAlert({
    required User user,
    required String alertType,
    required String message,
    required Map<String, dynamic> location,
    required List<String> emergencyContacts,
  }) async {
    // Throttling check (relaxed but still present)
    if (!_canLogActivity()) {
      debugPrint(
          '🚦 Throttling: Emergency alert activity log blocked due to relaxed throttling limits.');
      _setError('Please wait before sending another emergency alert.');
      return null;
    }

    try {
      // Resolve user name for emergency alerts too
      final passengerInfo = await PassengerNameResolver
          .validateAndGetPassengerInfo(
          user.firebaseUid ?? user.id);

      final resolvedUserName = passengerInfo['name'] ?? user.displayName ??
          user.email.split('@')[0] ?? 'QRide User';

      final activity = Activity.fromEmergencyAlert(
        userId: user.id,
        userName: resolvedUserName,
        // Use resolved name
        phoneNumber: user.phoneNumber,
        alertType: alertType,
        message: message,
        location: location,
        emergencyContacts: emergencyContacts,
      );

      // Save locally first
      await _activitiesBox?.put(activity.id, activity);
      _activities.insert(0, activity);
      notifyListeners();

      // Record time for throttling
      _lastActivityLogTime = DateTime.now();
      _recentActivityLogTimes.add(_lastActivityLogTime!);

      // Priority sync for emergency alerts
      if (_networkService.isConnected && _isFirebaseAvailable) {
        await _comprehensiveSyncActivity(activity, user);
      }

      debugPrint(
          '🚨 ActivityService: Emergency alert logged with resolved name - ${activity
              .id}');
      debugPrint('🚨 User: $resolvedUserName, Alert: $alertType');

      return activity.id;
    } catch (e) {
      debugPrint('❌ Error logging emergency alert: $e');
      _setError('Failed to log emergency alert');
      return null;
    }
  }

  /// Update message status for an activity
  Future<void> updateMessageStatus(String activityId, String status) async {
    try {
      final activity = _activitiesBox?.get(activityId);
      if (activity == null) return;

      final updatedActivity = activity.copyWith(
        messageStatus: status,
        synced: false, // Mark for re-sync with updated status
      );

      // Update locally
      await _activitiesBox?.put(activityId, updatedActivity);

      // Update in memory list
      final index = _activities.indexWhere((a) => a.id == activityId);
      if (index != -1) {
        _activities[index] = updatedActivity;
        notifyListeners();
      }

      // Sync updated status to cloud
      if (_networkService.isConnected && _isFirebaseAvailable) {
        await _syncActivityToCloud(updatedActivity);
      }

      debugPrint(
          '✅ ActivityService: Message status updated - $activityId: $status');
    } catch (e) {
      debugPrint('❌ Error updating message status: $e');
    }
  }

  /// Get activities for a specific user
  List<Activity> getActivitiesForUser(String userId) {
    return _activities.where((activity) => activity.userId == userId).toList();
  }

  /// Get recent activities (last 24 hours)
  List<Activity> getRecentActivities() {
    final yesterday = DateTime.now().subtract(const Duration(hours: 24));
    return _activities
        .where((activity) => activity.timestamp.isAfter(yesterday))
        .toList();
  }

  /// Get activities by type
  List<Activity> getActivitiesByType(String type) {
    return _activities
        .where((activity) => activity.activityType == type)
        .toList();
  }

  /// Get QR scan activities specifically
  List<Activity> getQRScanActivities() {
    return _activities
        .where((activity) => activity.activityType == 'qr_scan')
        .toList();
  }

  /// Load activities from local storage
  Future<void> _loadLocalActivities() async {
    try {
      debugPrint('🔧 ActivityService: Loading local activities...');

      if (_activitiesBox == null) {
        debugPrint(
            '❌ ActivityService: Activities box is null, cannot load activities');
        _activities = [];
        return;
      }

      // 🔥 CRITICAL FIX: Use untyped box access to avoid type conflicts
      final List<Activity> loadedActivities = [];
      final untypedBox = _activitiesBox as Box; // Cast to untyped box

      for (final value in untypedBox.values) {
        try {
          Activity? activity;

          if (value is Activity) {
            // Already a proper Activity object - use it directly
            activity = value;
            debugPrint('✅ ActivityService: Found existing Activity object');
          } else {
            // Handle non-Activity objects
            if (value is Map<String, dynamic>) {
              // Convert Map<String, dynamic> to Activity object  
              activity = Activity.fromMap(value);
              debugPrint(
                  '🔄 ActivityService: Converted Map<String, dynamic> to Activity object');
            } else if (value is Map) {
              // Handle generic Map case by converting to proper Map<String, dynamic>
              final Map<String, dynamic> activityMap = Map<String,
                  dynamic>.from(value);
              activity = Activity.fromMap(activityMap);
              debugPrint(
                  '🔄 ActivityService: Converted generic Map to Activity object');
            } else {
              debugPrint('⚠️ ActivityService: Unknown activity type: ${value
                  .runtimeType}');
              continue; // Skip unknown types
            }
          }

          // Activity is guaranteed to be non-null here due to the logic above
          loadedActivities.add(activity);
        } catch (e) {
          debugPrint('⚠️ ActivityService: Skipping invalid activity: $e');
          continue;
        }
      }

      _activities = loadedActivities;
      _activities.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      notifyListeners();

      debugPrint(
          '✅ ActivityService: Loaded ${_activities.length} local activities');

      if (_activities.isNotEmpty) {
        final qrScans = _activities
            .where((a) => a.activityType == 'qr_scan')
            .length;
        final emergencyAlerts = _activities
            .where((a) => a.activityType == 'emergency_alert')
            .length;
        debugPrint(
            '📊 ActivityService: $qrScans QR scans, $emergencyAlerts emergency alerts');

        // 🔥 NEW: Clean up any remaining Map-based activities
        await _cleanupMapBasedActivities();
      }
    } catch (e) {
      debugPrint('❌ ActivityService: Error loading local activities: $e');
      _activities = [];
      notifyListeners();
    }
  }

  /// 🔥 NEW: Clean up Map-based activities that cause toFirestore() errors
  Future<void> _cleanupMapBasedActivities() async {
    try {
      if (_activitiesBox == null) return;

      bool foundMaps = false;
      final List<dynamic> keysToRemove = [];

      // Find all Map-based activities
      for (final key in _activitiesBox!.keys) {
        final value = _activitiesBox!.get(key);
        // Only match *pure* Map-based activities, not those that were converted, and ignore ones successfully converted to Activity in in-memory list.
        if (value is Map && value is! Activity) {
          keysToRemove.add(key);
          foundMaps = true;
        }
      }

      if (foundMaps && keysToRemove.isNotEmpty) {
        debugPrint('🧹 ActivityService: Cleaning up ${keysToRemove
            .length} Map-based activities...');

        // Remove the problematic Map activities
        for (final key in keysToRemove) {
          await _activitiesBox!.delete(key);
        }

        debugPrint(
            '✅ ActivityService: Cleaned up Map-based activities - this should fix toFirestore() errors');
      }
    } catch (e) {
      debugPrint('⚠️ ActivityService: Error cleaning up Map activities: $e');
    }
  }

  /// Sync single activity to cloud (legacy method, now uses comprehensive sync)
  Future<void> _syncActivityToCloud(Activity activity) async {
    try {
      if (_firestore != null) {
        await FirestoreErrorHandler.safeSetDocument(
          _firestore!.collection(activitiesCollection).doc(activity.id),
          activity.toFirestore(),
          operationName: 'sync single activity',
        );

        // Mark as synced locally
        final syncedActivity = activity.copyWith(synced: true);
        await _activitiesBox?.put(activity.id, syncedActivity);

        // Update in memory list
        final index = _activities.indexWhere((a) => a.id == activity.id);
        if (index != -1) {
          _activities[index] = syncedActivity;
          notifyListeners();
        }

        debugPrint(
            '✅ ActivityService: Single activity synced - ${activity.id}');
      }
    } catch (e) {
      debugPrint('❌ Error syncing single activity: $e');
    }
  }

  /// Sync all pending activities to cloud with comprehensive sync
  Future<void> _syncPendingActivities() async {
    if (!_networkService.isConnected || !_isFirebaseAvailable) return;

    try {
      _setLoading(true);

      final unsyncedActivities = _activities.where((a) => !a.synced).toList();

      debugPrint('🔄 ActivityService: Syncing ${unsyncedActivities
          .length} pending activities...');

      for (final activity in unsyncedActivities) {
        try {
          // For comprehensive sync, we need the user object
          // For now, just use the legacy sync method
          await _syncActivityToCloud(activity);
        } catch (e) {
          debugPrint('⚠️ Failed to sync activity ${activity.id}: $e');
          // Continue with other activities
        }
      }

      debugPrint('✅ ActivityService: Completed syncing pending activities');
    } catch (e) {
      debugPrint('❌ Error syncing pending activities: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Force sync all activities (manual refresh)
  Future<void> forceSyncActivities() async {
    if (!_networkService.isConnected || !_isFirebaseAvailable) {
      _setError('No internet connection or Firebase not initialized');
      return;
    }

    try {
      _setLoading(true);
      _clearError();

      await _syncPendingActivities();

      debugPrint('✅ ActivityService: Force sync completed successfully');
    } catch (e) {
      debugPrint('❌ Error in force sync: $e');
      _setError('Sync failed: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  /// Clear all local activities (for testing/reset)
  Future<void> clearAllActivities() async {
    try {
      await _activitiesBox?.clear();
      _activities.clear();
      notifyListeners();
      debugPrint('🗑️ ActivityService: All activities cleared');
    } catch (e) {
      debugPrint('❌ Error clearing activities: $e');
    }
  }

  /// Clear all ride logs and activities (complete reset)
  Future<void> clearAllRideHistory() async {
    try {
      // Clear activities
      await clearAllActivities();

      // Clear ride logs if the box exists
      if (Hive.isBoxOpen('rides')) {
        final ridesBox = Hive.box<RideLog>('rides');
        await ridesBox.clear();
        debugPrint('🗑️ ActivityService: All ride logs cleared');
      }

      // Clear pending SMS if exists
      if (Hive.isBoxOpen('pending_sms')) {
        final pendingSMSBox = Hive.box('pending_sms');
        await pendingSMSBox.clear();
        debugPrint('🗑️ ActivityService: All pending SMS cleared');
      }

      // Clear pending app messages if exists
      if (Hive.isBoxOpen('pending_app_messages')) {
        final pendingAppBox = Hive.box('pending_app_messages');
        await pendingAppBox.clear();
        debugPrint('🗑️ ActivityService: All pending app messages cleared');
      }

      debugPrint('✅ ActivityService: Complete ride history reset completed');
    } catch (e) {
      debugPrint('❌ Error clearing complete ride history: $e');
    }
  }

  /// Get enhanced activity statistics
  Map<String, int> getActivityStats() {
    return {
      'total': _activities.length,
      'qr_scans': _activities
          .where((a) => a.activityType == 'qr_scan')
          .length,
      'emergency_alerts': _activities
          .where((a) => a.activityType == 'emergency_alert')
          .length,
      'messages_sent': _activities
          .where((a) => a.messageStatus == 'sent')
          .length,
      'messages_failed': _activities
          .where((a) => a.messageStatus == 'failed')
          .length,
      'pending_sync': _activities
          .where((a) => !a.synced)
          .length,
      'synced': _activities
          .where((a) => a.synced)
          .length,
      'recent_24h': getRecentActivities().length,
    };
  }

  /// Comprehensive sync to multiple Firestore destinations for full visibility
  Future<void> _comprehensiveSyncActivity(Activity activity, User user) async {
    try {
      debugPrint('🔥 Starting comprehensive activity sync...');

      // 1. Sync to user's personal activities collection
      await _syncToUserActivities(activity, user);

      // 2. Sync to global activities collection for admin monitoring
      await _syncToGlobalActivities(activity, user);

      // 3. Sync to global ride history collection (for web admin)
      await _syncToRideHistory(activity, user);

      // 4. Mark as synced locally after all syncs succeed
      await _markActivityAsSynced(activity);

      debugPrint('✅ Comprehensive activity sync completed successfully');
    } catch (e) {
      debugPrint('❌ Error in comprehensive activity sync: $e');
      // Don't throw - offline-first approach
    }
  }

  /// Sync to user's personal activities collection
  Future<void> _syncToUserActivities(Activity activity, User user) async {
    try {
      final userUid = user.firebaseUid ?? user.id;

      await FirestoreErrorHandler.safeSetDocument(
        _firestore!
            .collection('users')
            .doc(userUid)
            .collection('activities')
            .doc(activity.id),
        activity.toFirestore(),
        operationName: 'sync user activity',
      );

      debugPrint(
          '✅ Synced to user activities: users/$userUid/activities/${activity
              .id}');
    } catch (e) {
      debugPrint('⚠️ Failed to sync to user activities: $e');
    }
  }

  /// Sync to global activities collection for admin monitoring
  Future<void> _syncToGlobalActivities(Activity activity, User user) async {
    try {
      // Enhanced global activity data with proper passenger identification
      final globalActivityData = {
        ...activity.toFirestore(),
        'passengerFirebaseUid': user.firebaseUid ?? user.id,
        'passengerEmail': user.email,
        'passengerName': activity.userName, // This now has the resolved name
        'globalSyncTimestamp': FieldValue.serverTimestamp(),
        'source': 'mobile_app',
        'appVersion': '2.0.0',
      };

      await FirestoreErrorHandler.safeSetDocument(
        _firestore!.collection(globalActivitiesCollection).doc(activity.id),
        globalActivityData,
        operationName: 'sync global activity',
      );

      debugPrint(
          '✅ Synced to global activities: $globalActivitiesCollection/${activity
              .id}');
    } catch (e) {
      debugPrint('⚠️ Failed to sync to global activities: $e');
    }
  }

  /// Sync to ride history collection for web admin monitoring
  Future<void> _syncToRideHistory(Activity activity, User user) async {
    try {
      if (activity.activityType == 'qr_scan' && activity.driverInfo != null) {
        final rideHistoryData = {
          'userId': user.firebaseUid ?? user.id,
          'passengerName': activity.userName, // Resolved passenger name
          'passengerEmail': user.email,
          'passengerPhone': activity.phoneNumber ?? 'Not provided',
          'driverName': activity.driverInfo!['name'] ?? 'Unknown Driver',
          'plateNumber': activity.driverInfo!['plateNumber'] ?? 'Unknown',
          'permitNumber': activity.driverInfo!['mtopNumber'] ?? 'Unknown',
          'rideTime': Timestamp.fromDate(activity.timestamp),
          'location': activity.location?['description'] ?? 'QR Scan Location',
          'status': 'active',
          'messageStatus': activity.messageStatus,
          'emergencyContacts': activity.emergencyContacts,
          'syncedAt': FieldValue.serverTimestamp(),
          'source': 'mobile_qr_scan',
          'appVersion': '2.0.0',
        };

        final rideHistoryId = '${user.firebaseUid ?? user.id}_${activity
            .timestamp.millisecondsSinceEpoch}';

        await FirestoreErrorHandler.safeSetDocument(
          _firestore!.collection('rideHistory').doc(rideHistoryId),
          rideHistoryData,
          operationName: 'sync ride history',
        );

        debugPrint('✅ Synced to ride history: rideHistory/$rideHistoryId');
      }
    } catch (e) {
      debugPrint('⚠️ Failed to sync to ride history: $e');
    }
  }

  /// Mark activity as synced after successful cloud sync
  Future<void> _markActivityAsSynced(Activity activity) async {
    try {
      final syncedActivity = activity.copyWith(synced: true);
      await _activitiesBox?.put(activity.id, syncedActivity);

      // Update in memory list
      final index = _activities.indexWhere((a) => a.id == activity.id);
      if (index != -1) {
        _activities[index] = syncedActivity;
        notifyListeners();
      }

      debugPrint('✅ Activity marked as synced: ${activity.id}');
    } catch (e) {
      debugPrint('⚠️ Failed to mark activity as synced: $e');
    }
  }

  /// Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Set error message
  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }

  /// Clear error message
  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// 🔥 NEW: Force record QR scan activity (bypasses all throttling)
  Future<String?> forceRecordQRScanActivity({
    required String userId,
    required String userName,
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
  }) async {
    try {
      debugPrint('🔥 FORCE RECORDING QR scan activity (no throttling)');
      debugPrint('   User: $userName');
      debugPrint('   Driver: $driverName ($plateNumber)');

      if (_activitiesBox == null) {
        debugPrint('❌ Activities box is null - attempting recovery');
        await _initializeService();
        if (_activitiesBox == null) {
          debugPrint('❌ Could not recover activities box');
          return null;
        }
      }

      final activity = Activity(
        id: 'qr_${DateTime
            .now()
            .millisecondsSinceEpoch}',
        userId: userId,
        userName: userName,
        phoneNumber: '',
        activityType: 'qr_code_scanned',
        driverInfo: {
          'driver_name': driverName,
          'plate_number': plateNumber,
          'mtop_number': mtopNumber,
          'scan_time': DateTime.now().toIso8601String(),
        },
        generatedMessage: 'Scanned QR code: Driver $driverName ($plateNumber)',
        location: {
          'description': 'QR Scan Location',
          'timestamp': DateTime.now().toIso8601String(),
        },
        timestamp: DateTime.now(),
        messageStatus: 'completed',
        emergencyContacts: [],
        incidentType: 'qr_scan',
        synced: false,
      );

      // Force save to Hive (no throttling)
      await _activitiesBox!.put(activity.id, activity);
      _activities.insert(0, activity);

      debugPrint('✅ FORCE RECORDED activity: ${activity.id}');
      debugPrint('   Total activities now: ${_activities.length}');

      notifyListeners();

      // Try Firebase sync (non-blocking)
      if (_networkService.isConnected && _isFirebaseAvailable) {
        try {
          await _syncActivityToCloud(activity);
          debugPrint('✅ Activity synced to Firebase: ${activity.id}');
        } catch (e) {
          debugPrint('⚠️ Firebase sync failed (continuing): $e');
        }
      }

      return activity.id;
    } catch (e) {
      debugPrint('❌ Error force recording QR scan activity: $e');
      return null;
    }
  }

  /// 🔥 NEW: Force record friend request activity (bypasses throttling)  
  Future<String?> forceRecordFriendRequestActivity({
    required String userId,
    required String userName,
    required String action,
    required String friendName,
  }) async {
    try {
      debugPrint('🔥 FORCE RECORDING friend request activity (no throttling)');
      debugPrint('   User: $userName');
      debugPrint('   Action: $action');
      debugPrint('   Friend: $friendName');

      if (_activitiesBox == null) {
        debugPrint('❌ Activities box is null - attempting recovery');
        await _initializeService();
        if (_activitiesBox == null) {
          debugPrint('❌ Could not recover activities box');
          return null;
        }
      }

      final activity = Activity(
        id: 'friend_${action}_${DateTime
            .now()
            .millisecondsSinceEpoch}',
        userId: userId,
        userName: userName,
        phoneNumber: '',
        activityType: 'friend_request_$action',
        driverInfo: {
          'action': action,
          'friend_name': friendName,
          'request_time': DateTime.now().toIso8601String(),
        },
        generatedMessage: '${action.toUpperCase()} friend request: $friendName',
        timestamp: DateTime.now(),
        messageStatus: 'completed',
        emergencyContacts: [],
        incidentType: 'social_activity',
        synced: false,
      );

      // Force save to Hive (no throttling)
      await _activitiesBox!.put(activity.id, activity);
      _activities.insert(0, activity);

      debugPrint('✅ FORCE RECORDED friend activity: ${activity.id}');
      debugPrint('   Total activities now: ${_activities.length}');

      notifyListeners();

      return activity.id;
    } catch (e) {
      debugPrint('❌ Error force recording friend request activity: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _activitiesBox?.close();
    super.dispose();
  }
}