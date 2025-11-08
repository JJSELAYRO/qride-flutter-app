import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import 'package:hive/hive.dart';
import 'network_service.dart';

/// 🏛️ LGU ANALYTICS SERVICE
/// 
/// Comprehensive analytics system for Local Government Unit deployment
/// Tracks usage patterns, safety metrics, and community engagement
/// Provides real-time insights for LGU administrators
class LGUAnalyticsService extends ChangeNotifier {
  static final LGUAnalyticsService _instance = LGUAnalyticsService._internal();

  factory LGUAnalyticsService() => _instance;

  LGUAnalyticsService._internal();

  final NetworkService _networkService = NetworkService();
  Box<Map>? _analyticsBox;
  bool _isInitialized = false;

  // LGU Configuration
  String? _lguCode;
  String? _lguName;
  String? _deploymentRegion;

  FirebaseFirestore? get _firestore {
    try {
      firebase_core.Firebase.app();
      return FirebaseFirestore.instance;
    } catch (e) {
      debugPrint('LGUAnalytics: Firebase not available: $e');
      return null;
    }
  }

  /// Initialize analytics service with LGU configuration
  Future<void> initialize({
    required String lguCode,
    required String lguName,
    required String deploymentRegion,
  }) async {
    try {
      _lguCode = lguCode;
      _lguName = lguName;
      _deploymentRegion = deploymentRegion;

      if (!Hive.isBoxOpen('lgu_analytics')) {
        _analyticsBox = await Hive.openBox<Map>('lgu_analytics');
      } else {
        _analyticsBox = Hive.box<Map>('lgu_analytics');
      }

      _isInitialized = true;

      debugPrint('🏛️ LGU Analytics initialized for: $_lguName ($_lguCode)');

      // Report system initialization
      await _trackSystemEvent('lgu_analytics_initialized', {
        'lgu_code': lguCode,
        'lgu_name': lguName,
        'region': deploymentRegion,
        'app_version': '2.0.0',
        'platform': 'mobile',
      });
    } catch (e) {
      debugPrint('❌ LGU Analytics initialization failed: $e');
    }
  }

  /// 📊 TRACK USER REGISTRATION (for LGU community growth metrics)
  Future<void> trackUserRegistration({
    required String userId,
    required String email,
    String? barangay,
    String? municipality,
  }) async {
    await _trackEvent('user_registration', {
      'user_id': userId,
      'email_domain': email
          .split('@')
          .last,
      'barangay': barangay,
      'municipality': municipality,
      'lgu_code': _lguCode,
      'registration_source': 'mobile_app',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// 🚗 TRACK QR SCANS (for safety monitoring)
  Future<void> trackQRScan({
    required String userId,
    required String scanType, // 'driver_qr', 'friend_qr'
    required String scannedData,
    String? location,
    Map<String, dynamic>? additionalData,
  }) async {
    await _trackEvent('qr_scan_activity', {
      'user_id': userId,
      'scan_type': scanType,
      'location': location,
      'barangay': additionalData?['barangay'],
      'municipality': additionalData?['municipality'],
      'lgu_code': _lguCode,
      'success': true,
      'timestamp': FieldValue.serverTimestamp(),
      'additional_data': additionalData,
    });
  }

  /// 🚨 TRACK EMERGENCY ALERTS (critical for LGU safety monitoring)
  Future<void> trackEmergencyAlert({
    required String userId,
    required String alertType, // 'sms', 'app_to_app', 'auto'
    required Map<String, dynamic> rideData,
    required bool success,
    String? failureReason,
  }) async {
    await _trackEvent('emergency_alert_sent', {
      'user_id': userId,
      'alert_type': alertType,
      'success': success,
      'failure_reason': failureReason,
      'driver_name': rideData['driverName'],
      'plate_number': rideData['plateNumber'],
      'permit_number': rideData['mtopNumber'],
      'lgu_code': _lguCode,
      'timestamp': FieldValue.serverTimestamp(),
      'ride_data': rideData,
    });

    // Also track in special safety collection for LGU monitoring
    await _trackSafetyEvent(
        userId, alertType, rideData, success, failureReason);
  }

  /// 👥 TRACK SOCIAL ACTIVITY (for community building insights)
  Future<void> trackSocialActivity({
    required String userId,
    required String activityType, // 'friend_request_sent', 'friend_added', etc.
    Map<String, dynamic>? metadata,
  }) async {
    await _trackEvent('social_activity', {
      'user_id': userId,
      'activity_type': activityType,
      'lgu_code': _lguCode,
      'timestamp': FieldValue.serverTimestamp(),
      'metadata': metadata,
    });
  }

  /// 📱 TRACK APP USAGE PATTERNS (for optimization)
  Future<void> trackAppUsage({
    required String userId,
    required String feature, // 'dashboard', 'qr_scan', 'emergency_contacts', etc.
    required int sessionDurationSeconds,
    Map<String, dynamic>? additionalData,
  }) async {
    await _trackEvent('app_usage', {
      'user_id': userId,
      'feature': feature,
      'session_duration': sessionDurationSeconds,
      'lgu_code': _lguCode,
      'timestamp': FieldValue.serverTimestamp(),
      'additional_data': additionalData,
    });
  }

  /// 🔄 TRACK SYNC ACTIVITIES (for system health monitoring)
  Future<void> trackSyncActivity({
    required String userId,
    required String syncType, // 'profile', 'emergency_contacts', 'friend_requests'
    required bool success,
    String? errorMessage,
  }) async {
    await _trackEvent('sync_activity', {
      'user_id': userId,
      'sync_type': syncType,
      'success': success,
      'error_message': errorMessage,
      'lgu_code': _lguCode,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// 🏛️ GENERATE LGU DASHBOARD METRICS
  Future<Map<String, dynamic>> generateLGUMetrics() async {
    try {
      if (_firestore == null) {
        return {'error': 'Firebase not available'};
      }

      final now = DateTime.now();
      final last30Days = now.subtract(const Duration(days: 30));
      final last7Days = now.subtract(const Duration(days: 7));
      final last24Hours = now.subtract(const Duration(hours: 24));

      // Community Growth Metrics
      final registrationsQuery = await _firestore!
          .collection('lgu_analytics')
          .where('event_type', isEqualTo: 'user_registration')
          .where('lgu_code', isEqualTo: _lguCode)
          .where('timestamp', isGreaterThan: last30Days)
          .get();

      // Safety Alert Metrics  
      final alertsQuery = await _firestore!
          .collection('lgu_analytics')
          .where('event_type', isEqualTo: 'emergency_alert_sent')
          .where('lgu_code', isEqualTo: _lguCode)
          .where('timestamp', isGreaterThan: last30Days)
          .get();

      // Active Users (last 7 days)
      final activeUsersQuery = await _firestore!
          .collection('lgu_analytics')
          .where('lgu_code', isEqualTo: _lguCode)
          .where('timestamp', isGreaterThan: last7Days)
          .get();

      final activeUsers = activeUsersQuery.docs
          .map((doc) => doc.data()['user_id'])
          .where((userId) => userId != null)
          .toSet()
          .length;

      // QR Scan Activity
      final qrScansQuery = await _firestore!
          .collection('lgu_analytics')
          .where('event_type', isEqualTo: 'qr_scan_activity')
          .where('lgu_code', isEqualTo: _lguCode)
          .where('timestamp', isGreaterThan: last24Hours)
          .get();

      return {
        'lgu_info': {
          'code': _lguCode,
          'name': _lguName,
          'region': _deploymentRegion,
        },
        'community_growth': {
          'new_registrations_30d': registrationsQuery.docs.length,
          'active_users_7d': activeUsers,
          'total_app_users': await _getTotalUsers(),
        },
        'safety_metrics': {
          'emergency_alerts_30d': alertsQuery.docs.length,
          'successful_alerts': alertsQuery.docs
              .where((doc) => doc.data()['success'] == true)
              .length,
          'sms_alerts': alertsQuery.docs
              .where((doc) => doc.data()['alert_type'] == 'sms')
              .length,
          'app_alerts': alertsQuery.docs
              .where((doc) => doc.data()['alert_type'] == 'app_to_app')
              .length,
        },
        'engagement_metrics': {
          'qr_scans_24h': qrScansQuery.docs.length,
          'friend_qr_scans': qrScansQuery.docs
              .where((doc) => doc.data()['scan_type'] == 'friend_qr')
              .length,
          'driver_qr_scans': qrScansQuery.docs
              .where((doc) => doc.data()['scan_type'] == 'driver_qr')
              .length,
        },
        'generated_at': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      debugPrint('❌ LGU Analytics metrics generation failed: $e');
      return {'error': e.toString()};
    }
  }

  /// Get total registered users for this LGU
  Future<int> _getTotalUsers() async {
    try {
      final query = await _firestore!
          .collection('users')
          .where('lgu_code', isEqualTo: _lguCode)
          .get();
      return query.docs.length;
    } catch (e) {
      return 0;
    }
  }

  /// 🔄 BACKGROUND SYNC for offline analytics
  Future<void> syncOfflineAnalytics() async {
    if (!_networkService.isConnected || _analyticsBox == null) return;

    try {
      final offlineEvents = _analyticsBox!.values
          .where((event) => event['synced'] != true)
          .toList();

      for (final event in offlineEvents) {
        try {
          await _firestore!
              .collection('lgu_analytics')
              .add(Map<String, dynamic>.from(event));

          // Mark as synced
          event['synced'] = true;
          final key = _analyticsBox!.keys.firstWhere(
                (k) => _analyticsBox!.get(k) == event,
            orElse: () => null,
          );
          if (key != null) {
            await _analyticsBox!.put(key, event);
          }
        } catch (e) {
          debugPrint('⚠️ LGU Analytics: Failed to sync event: $e');
        }
      }

      debugPrint(
          '✅ LGU Analytics: Synced ${offlineEvents.length} offline events');
    } catch (e) {
      debugPrint('❌ LGU Analytics: Offline sync failed: $e');
    }
  }

  /// Track general events
  Future<void> _trackEvent(String eventType, Map<String, dynamic> data) async {
    try {
      final eventData = {
        'event_type': eventType,
        'lgu_code': _lguCode,
        'lgu_name': _lguName,
        'region': _deploymentRegion,
        'app_version': '2.0.0',
        'platform': 'mobile',
        'synced': false,
        ...data,
      };

      // Store locally first (offline-first approach)
      if (_analyticsBox != null) {
        await _analyticsBox!.add(eventData);
      }

      // Sync to Firebase if online
      if (_networkService.isConnected && _firestore != null) {
        eventData['synced'] = true;
        await _firestore!
            .collection('lgu_analytics')
            .add(eventData);
      }
    } catch (e) {
      debugPrint('❌ LGU Analytics: Event tracking failed: $e');
    }
  }

  /// Track system events (initialization, errors, etc.)
  Future<void> _trackSystemEvent(String eventType,
      Map<String, dynamic> data) async {
    await _trackEvent('system_$eventType', data);
  }

  /// Track safety events in special collection for LGU monitoring
  Future<void> _trackSafetyEvent(String userId,
      String alertType,
      Map<String, dynamic> rideData,
      bool success,
      String? failureReason,) async {
    try {
      if (_firestore == null) return;

      await _firestore!
          .collection('lgu_safety_alerts')
          .add({
        'user_id': userId,
        'alert_type': alertType,
        'success': success,
        'failure_reason': failureReason,
        'driver_name': rideData['driverName'],
        'plate_number': rideData['plateNumber'],
        'permit_number': rideData['mtopNumber'],
        'passenger_name': rideData['passengerName'],
        'location': rideData['location'],
        'ride_time': rideData['rideTime'],
        'lgu_code': _lguCode,
        'lgu_name': _lguName,
        'region': _deploymentRegion,
        'alert_timestamp': FieldValue.serverTimestamp(),
        'severity': success ? 'normal' : 'needs_attention',
      });
    } catch (e) {
      debugPrint('❌ LGU Safety tracking failed: $e');
    }
  }

  /// 📈 GET REAL-TIME LGU DASHBOARD DATA
  Future<Map<String, dynamic>> getLGUDashboardData() async {
    try {
      final metrics = await generateLGUMetrics();
      final systemHealth = await _getSystemHealthMetrics();
      final communityInsights = await _getCommunityInsights();

      return {
        'lgu_info': metrics['lgu_info'],
        'metrics': metrics,
        'system_health': systemHealth,
        'community_insights': communityInsights,
        'last_updated': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      return {
        'error': 'Failed to generate dashboard data: ${e.toString()}',
        'lgu_code': _lguCode,
      };
    }
  }

  /// Get system health metrics
  Future<Map<String, dynamic>> _getSystemHealthMetrics() async {
    try {
      if (_firestore == null) return {'status': 'offline'};

      final last24Hours = DateTime.now().subtract(const Duration(hours: 24));

      final errorQuery = await _firestore!
          .collection('lgu_analytics')
          .where('lgu_code', isEqualTo: _lguCode)
          .where('timestamp', isGreaterThan: last24Hours)
          .where('event_type', isEqualTo: 'system_error')
          .get();

      final syncQuery = await _firestore!
          .collection('lgu_analytics')
          .where('lgu_code', isEqualTo: _lguCode)
          .where('timestamp', isGreaterThan: last24Hours)
          .where('event_type', isEqualTo: 'sync_activity')
          .get();

      final successfulSyncs = syncQuery.docs
          .where((doc) => doc.data()['success'] == true)
          .length;
      final totalSyncs = syncQuery.docs.length;

      return {
        'status': 'healthy',
        'errors_24h': errorQuery.docs.length,
        'sync_success_rate': totalSyncs > 0 ? (successfulSyncs / totalSyncs *
            100).round() : 100,
        'total_syncs_24h': totalSyncs,
        'firebase_connected': true,
      };
    } catch (e) {
      return {
        'status': 'error',
        'error_message': e.toString(),
        'firebase_connected': false,
      };
    }
  }

  /// Get community insights
  Future<Map<String, dynamic>> _getCommunityInsights() async {
    try {
      if (_firestore == null) return {};

      final last7Days = DateTime.now().subtract(const Duration(days: 7));

      // Most active barangays
      final activityQuery = await _firestore!
          .collection('lgu_analytics')
          .where('lgu_code', isEqualTo: _lguCode)
          .where('timestamp', isGreaterThan: last7Days)
          .get();

      final Map<String, int> barangayActivity = {};
      for (final doc in activityQuery.docs) {
        final barangay = doc.data()['barangay'] as String?;
        if (barangay != null) {
          barangayActivity[barangay] = (barangayActivity[barangay] ?? 0) + 1;
        }
      }

      // Sort by activity
      final sortedBarangays = barangayActivity.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      return {
        'most_active_barangays': sortedBarangays.take(5).map((entry) =>
        {
          'barangay': entry.key,
          'activity_count': entry.value,
        }).toList(),
        'total_barangays_active': barangayActivity.keys.length,
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  /// 🚨 TRACK SYSTEM ERRORS for debugging
  Future<void> trackSystemError({
    required String errorType,
    required String errorMessage,
    required String userId,
    Map<String, dynamic>? context,
  }) async {
    await _trackSystemEvent('error', {
      'error_type': errorType,
      'error_message': errorMessage,
      'user_id': userId,
      'context': context,
      'severity': _getErrorSeverity(errorType),
    });
  }

  /// Get error severity level
  String _getErrorSeverity(String errorType) {
    if (errorType.contains('emergency') || errorType.contains('safety')) {
      return 'critical';
    } else if (errorType.contains('sync') || errorType.contains('profile')) {
      return 'high';
    } else if (errorType.contains('ui') || errorType.contains('display')) {
      return 'medium';
    } else {
      return 'low';
    }
  }

  /// 📊 EXPORT ANALYTICS FOR LGU REPORTING
  Future<Map<String, dynamic>> exportLGUReport({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      if (_firestore == null) {
        throw Exception('Firebase not available for report generation');
      }

      final query = await _firestore!
          .collection('lgu_analytics')
          .where('lgu_code', isEqualTo: _lguCode)
          .where('timestamp', isGreaterThanOrEqualTo: startDate)
          .where('timestamp', isLessThanOrEqualTo: endDate)
          .orderBy('timestamp', descending: true)
          .get();

      final events = query.docs.map((doc) =>
      {
        'id': doc.id,
        ...doc.data(),
      }).toList();

      // Generate summary statistics
      final summary = {
        'total_events': events.length,
        'user_registrations': events
            .where((e) => e['event_type'] == 'user_registration')
            .length,
        'emergency_alerts': events
            .where((e) => e['event_type'] == 'emergency_alert_sent')
            .length,
        'successful_alerts': events
            .where((e) =>
        e['event_type'] == 'emergency_alert_sent' && e['success'] == true)
            .length,
        'qr_scans': events
            .where((e) => e['event_type'] == 'qr_scan_activity')
            .length,
        'social_activities': events
            .where((e) => e['event_type'] == 'social_activity')
            .length,
      };

      return {
        'lgu_info': {
          'code': _lguCode,
          'name': _lguName,
          'region': _deploymentRegion,
        },
        'report_period': {
          'start_date': startDate.toIso8601String(),
          'end_date': endDate.toIso8601String(),
        },
        'summary': summary,
        'detailed_events': events,
        'generated_at': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      throw Exception('Failed to generate LGU report: ${e.toString()}');
    }
  }

  /// Check if service is ready for production
  bool get isProductionReady =>
      _isInitialized && _lguCode != null && _lguName != null;

  /// Get service status for admin monitoring
  Map<String, dynamic> get serviceStatus =>
      {
        'initialized': _isInitialized,
        'lgu_code': _lguCode,
        'lgu_name': _lguName,
        'region': _deploymentRegion,
        'firebase_available': _firestore != null,
        'network_connected': _networkService.isConnected,
        'offline_events_pending': _analyticsBox?.values
            .where((event) => event['synced'] != true)
            .length ?? 0,
      };
}