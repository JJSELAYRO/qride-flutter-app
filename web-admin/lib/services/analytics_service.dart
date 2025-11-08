import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AnalyticsService extends ChangeNotifier {
  static final AnalyticsService _instance = AnalyticsService._internal();

  factory AnalyticsService() => _instance;

  AnalyticsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Map<String, dynamic> _analytics = {};
  bool _isLoading = false;

  Map<String, dynamic> get analytics => _analytics;
  bool get isLoading => _isLoading;

  // 🔥 FIX: Add missing getters for dashboard
  Map<String, dynamic> get driverStats =>
      {
        'total': _analytics['totalDrivers'] ?? 0,
        'today': _analytics['todayDrivers'] ?? 0,
        'active': _analytics['activeDrivers'] ?? 0,
      };

  Map<String, dynamic> get userStats =>
      {
        'total': _analytics['totalUsers'] ?? 0,
        'today': _analytics['todayUsers'] ?? 0,
        'active': _analytics['activeUsers'] ?? 0,
      };

  Map<String, dynamic> get rideStats =>
      {
        'total': _analytics['totalRides'] ?? 0,
        'today': _analytics['todayRides'] ?? 0,
        'active': _analytics['activeRides'] ?? 0,
      };

  Map<String, dynamic> get activityStats =>
      {
        'emergencyAlerts': _analytics['emergencyAlerts'] ?? 0,
        'today': _analytics['todayActivities'] ?? 0,
        'qrScans': _analytics['qrScans'] ?? 0,
      };

  Future<void> loadAnalytics() async {
    try {
      _isLoading = true;
      notifyListeners();

      // Load real analytics data from Firebase
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      // Get driver statistics
      final driversSnapshot = await _firestore.collection('drivers').get();
      final todayDrivers = driversSnapshot.docs.where((doc) {
        final data = doc.data();
        final dateRegistered = data['dateRegistered'];
        if (dateRegistered is Timestamp) {
          final regDate = dateRegistered.toDate();
          return regDate.year == today.year &&
              regDate.month == today.month &&
              regDate.day == today.day;
        }
        return false;
      }).length;

      // Get user statistics  
      final usersSnapshot = await _firestore.collection('users').get();

      // Get ride statistics
      final ridesSnapshot = await _firestore.collection('rideHistory').get();
      final todayRides = ridesSnapshot.docs.where((doc) {
        final data = doc.data();
        final timestamp = data['timestamp'];
        if (timestamp is Timestamp) {
          final rideDate = timestamp.toDate();
          return rideDate.year == today.year &&
              rideDate.month == today.month &&
              rideDate.day == today.day;
        }
        return false;
      }).length;

      final activeRides = ridesSnapshot.docs.where((doc) {
        final data = doc.data();
        return data['status'] == 'active';
      }).length;

      _analytics = {
        'totalDrivers': driversSnapshot.docs.length,
        'todayDrivers': todayDrivers,
        'activeDrivers': driversSnapshot.docs
            .where((doc) => doc.data()['isActive'] == true)
            .length,
        'totalUsers': usersSnapshot.docs.length,
        'todayUsers': 0, // Would need user registration tracking
        'activeUsers': usersSnapshot.docs.length,
        'totalRides': ridesSnapshot.docs.length,
        'todayRides': todayRides,
        'activeRides': activeRides,
        'emergencyAlerts': 0, // Would need emergency alert tracking
        'todayActivities': todayRides, // Use rides as activity proxy
        'qrScans': ridesSnapshot.docs.length, // Use rides as QR scan proxy
        'lastUpdated': DateTime.now().toIso8601String(),
      };

      debugPrint('✅ Analytics loaded');
    } catch (e) {
      debugPrint('❌ Analytics error: $e');

      // Fallback to sample data if Firebase fails
      _analytics = {
        'totalDrivers': 0,
        'todayDrivers': 0,
        'activeDrivers': 0,
        'totalUsers': 0,
        'todayUsers': 0,
        'activeUsers': 0,
        'totalRides': 0,
        'todayRides': 0,
        'activeRides': 0,
        'emergencyAlerts': 0,
        'todayActivities': 0,
        'qrScans': 0,
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // 🔥 FIX: Add missing getRecentActivities method
  List<Map<String, dynamic>> getRecentActivities({int limit = 10}) {
    // Return mock activities for now - would be replaced with real Firebase data
    return List.generate(limit, (index) =>
    {
      'id': 'activity_$index',
      'activityType': index % 2 == 0 ? 'qr_scan' : 'emergency_alert',
      'userName': 'User ${index + 1}',
      'timestamp': DateTime.now().subtract(Duration(minutes: index * 10)),
      'details': index % 2 == 0
          ? 'QR code scanned successfully'
          : 'Emergency alert sent',
    });
  }

  // 🔥 FIX: Add missing getTopDrivers method  
  List<Map<String, dynamic>> getTopDrivers({int limit = 5}) {
    // Return mock top drivers for now - would be replaced with real Firebase data
    return List.generate(limit, (index) =>
    {
      'id': 'driver_$index',
      'driverName': 'Driver ${index + 1}',
      'plateNumber': 'ABC-${1000 + index}',
      'rideCount': 50 - (index * 5),
      'rating': 4.5 + (index * 0.1),
      'lastActive': DateTime.now().subtract(Duration(hours: index)),
    });
  }

  // 🔥 NEW: Method to refresh analytics data
  Future<void> refreshAnalytics() async {
    await loadAnalytics();
  }

  // 🔥 NEW: Get analytics summary for dashboard
  Map<String, dynamic> getAnalyticsSummary() {
    return {
      'totalDrivers': driverStats['total'],
      'totalUsers': userStats['total'],
      'totalRides': rideStats['total'],
      'systemHealth': 99.5, // Mock system health percentage
      'lastUpdate': _analytics['lastUpdated'],
    };
  }
}