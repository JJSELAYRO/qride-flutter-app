import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:qride/models/driver.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

/// If Firebase is not initialized, all Cloud Firestore calls will be disabled.
/// This helps avoid runtime crashes if Firebase.initializeApp() is not present.
bool _isFirebaseReady = false;

/// Set this flag in your main.dart *AFTER* initializing Firebase to enable Firestore calls:
/// _isFirebaseReady = true;

class DriverService extends ChangeNotifier {
  // Firebase project and collection info:
  //
  // Project ID: qride-new-2025
  // Storage Bucket: qride-new-2025.firebasestorage.app
  // Collection: drivers
  static const String driversCollection = 'drivers';
  static const int maxRetries = 3;
  static const Duration retryDelay = Duration(seconds: 2);

  // Lazily ensure Firestore is accessed only if Firebase is initialized
  FirebaseFirestore get _firestore {
    if (!_isFirebaseReady) {
      throw Exception('[core/no-app] No Firebase App \'[DEFAULT]\' has been created');
    }
    return FirebaseFirestore.instance;
  }
  late Box<Driver> _driversBox;

  List<Driver> _drivers = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _isOnline = true;
  DateTime? _lastSyncTime;

  // Getters
  List<Driver> get drivers => _drivers;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get totalDrivers => _drivers.length;

  int get activeDrivers =>
      _drivers
          .where((d) => d.isActive)
          .length;

  bool get isOnline => _isOnline;

  DateTime? get lastSyncTime => _lastSyncTime;

  // Enhanced statistics
  int get driversAddedToday {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    return _drivers
        .where((d) => d.dateRegistered.isAfter(startOfDay))
        .length;
  }

  int get driversNeedingSync {
    final fiveMinutesAgo = DateTime.now().subtract(Duration(minutes: 5));
    return _drivers.where((d) =>
    d.lastUpdated == null || d.lastUpdated!.isBefore(fiveMinutesAgo)
    ).length;
  }

  DriverService() {
    _initializeService();
  }

  /// Initialize the service and load data
  Future<void> _initializeService() async {
    try {
      _driversBox = await Hive.openBox<Driver>('drivers_admin');
      await loadDriversFromLocal();

      // Only setup Firestore sync if Firebase is enabled
      if (_isFirebaseReady) {
        _setupFirestoreListener();
        _startPeriodicSync();
      } else {
        debugPrint('WARNING: Firebase is NOT initialized; Firestore sync disabled.');
        _isOnline = false;
      }

      debugPrint('DriverService: Initialized successfully with ${_drivers.length} drivers');
    } catch (e) {
      debugPrint('Error initializing DriverService: $e');
      _setError('Failed to initialize driver service');
    }
  }

  /// Setup real-time Firestore listener
  void _setupFirestoreListener() {
    if (!_isFirebaseReady) {
      debugPrint('WARNING: Firestore listener not started because Firebase is not initialized.');
      return;
    }

    try {
      _firestore
          .collection(driversCollection)
          .orderBy('dateRegistered', descending: true)
          .snapshots()
          .listen(
            (snapshot) {
          _handleFirestoreSnapshot(snapshot);
        },
        onError: (error) {
          _handleFirestoreStreamError(error);
        },
        cancelOnError: false, // Keep the stream alive
      );
    } catch (e) {
      debugPrint('Error setting up Firestore listener: $e');
      _isOnline = false;
      notifyListeners();
    }
  }

  /// Handle Firestore stream errors gracefully
  void _handleFirestoreStreamError(dynamic error) {
    final errorString = error.toString().toLowerCase();

    if (errorString.contains('permission-denied') ||
        errorString.contains('permission_denied')) {
      debugPrint('🔒 Firestore permission denied - switching to offline mode');
      debugPrint('💡 Solution: Update Firestore security rules and redeploy');
      _isOnline = false;
    } else if (errorString.contains('unauthenticated')) {
      debugPrint('🔐 User not authenticated - switching to offline mode');
      _isOnline = false;
    } else if (errorString.contains('network') ||
        errorString.contains('unavailable')) {
      debugPrint('📱 Network error - switching to offline mode');
      _isOnline = false;
    } else {
      debugPrint('❌ Firestore listener error: $error');
      _isOnline = false;
    }

    // Continue working with local data
    notifyListeners();
  }

  /// Handle Firestore snapshot updates
  void _handleFirestoreSnapshot(QuerySnapshot snapshot) {
    try {
      final List<Driver> firestoreDrivers = [];

      for (var doc in snapshot.docs) {
        try {
          final driver = Driver.fromFirestore(
              doc.data() as Map<String, dynamic>, doc.id);
          firestoreDrivers.add(driver);

          // Update local storage
          _driversBox.put(driver.id, driver);
        } catch (e) {
          debugPrint('Error parsing driver document ${doc.id}: $e');
        }
      }

      _drivers = firestoreDrivers;
      _isOnline = true;
      _lastSyncTime = DateTime.now();
      notifyListeners();

      debugPrint(
          'DriverService: Synced ${_drivers.length} drivers from Firestore');
    } catch (e) {
      debugPrint('Error handling Firestore snapshot: $e');
      _isOnline = false;
      notifyListeners();
    }
  }

  /// Start periodic sync every 5 minutes
  void _startPeriodicSync() {
    if (!_isFirebaseReady) {
      debugPrint('WARNING: Periodic Firestore sync disabled because Firebase is not initialized.');
      return;
    }
    Stream.periodic(Duration(minutes: 5)).listen((_) {
      if (_isOnline) {
        _syncPendingDrivers();
      }
    });
  }

  /// Sync drivers that need updates to Firebase
  Future<void> _syncPendingDrivers() async {
    if (!_isFirebaseReady) {
      debugPrint('WARNING: Skipping Firestore sync because Firebase is not initialized.');
      return;
    }

    final fiveMinutesAgo = DateTime.now().subtract(Duration(minutes: 5));
    final pendingDrivers = _drivers.where((d) =>
    d.lastUpdated == null || d.lastUpdated!.isBefore(fiveMinutesAgo)
    ).toList();

    if (pendingDrivers.isEmpty) return;

    debugPrint(
        'DriverService: Syncing ${pendingDrivers.length} pending drivers...');

    for (final driver in pendingDrivers) {
      try {
        await _syncDriverToFirestore(driver);
      } catch (e) {
        debugPrint('Failed to sync driver ${driver.id}: $e');
      }
    }
  }

  /// Sync individual driver to Firestore with retry logic
  Future<void> _syncDriverToFirestore(Driver driver) async {
    if (!_isFirebaseReady) {
      debugPrint('WARNING: Cannot sync driver ${driver.id}, Firebase is not initialized.');
      return;
    }
    int retryCount = 0;

    while (retryCount < maxRetries) {
      try {
        await _firestore
            .collection(driversCollection)
            .doc(driver.id)
            .set(driver.toFirestore(), SetOptions(merge: true));

        // Update local driver with new timestamp
        final updatedDriver = driver.copyWith(lastUpdated: DateTime.now());
        await _driversBox.put(driver.id, updatedDriver);

        // Update in memory list
        final index = _drivers.indexWhere((d) => d.id == driver.id);
        if (index != -1) {
          _drivers[index] = updatedDriver;
        }

        debugPrint('DriverService: Successfully synced driver ${driver.id} to Firestore');
        return;
      } catch (e) {
        retryCount++;
        debugPrint(
            'DriverService: Sync attempt $retryCount failed for driver ${driver.id}: $e');

        if (retryCount < maxRetries) {
          await Future.delayed(retryDelay * retryCount);
        } else {
          rethrow;
        }
      }
    }
  }

  /// Generate a unique ID for a new driver
  String _generateDriverId() {
    final timestamp = DateTime
        .now()
        .millisecondsSinceEpoch
        .toString();
    final hash = sha256.convert(utf8.encode(timestamp));
    return hash.toString().substring(0, 12);
  }

  /// Add a new driver with enhanced validation and sync
  Future<bool> addDriver({
    required String fullName,
    required String plateNumber,
    required String businessPermitNumber,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      // Enhanced validation
      if (fullName.trim().isEmpty ||
          plateNumber.trim().isEmpty ||
          businessPermitNumber.trim().isEmpty) {
        _setError('All fields are required');
        return false;
      }

      // Validate plate number format (basic)
      if (plateNumber.trim().length < 3) {
        _setError('Plate number must be at least 3 characters');
        return false;
      }

      // Validate business permit format
      if (businessPermitNumber.trim().length < 5) {
        _setError('Business permit number must be at least 5 characters');
        return false;
      }

      // Check for duplicate plate number
      if (_drivers.any((driver) =>
          driver.plateNumber.toLowerCase() == plateNumber.toLowerCase().trim())) {
        _setError('A driver with this plate number already exists');
        return false;
      }

      // Check for duplicate business permit
      if (_drivers.any((driver) =>
          driver.businessPermitNumber == businessPermitNumber.trim())) {
        _setError('A driver with this business permit number already exists');
        return false;
      }

      final driverId = _generateDriverId();
      final now = DateTime.now();

      final driver = Driver(
        id: driverId,
        fullName: fullName.trim(),
        plateNumber: plateNumber.trim().toUpperCase(),
        businessPermitNumber: businessPermitNumber.trim(),
        dateRegistered: now,
        qrCodeData: '',
        lastUpdated: now,
        isActive: true,
      );

      // Generate QR code data
      driver.qrCodeData = driver.generateQRCodeData();

      // Save to Firestore with retry logic, only if enabled
      if (_isFirebaseReady) {
        await _syncDriverToFirestore(driver);
      }

      // Save to local storage
      await _driversBox.put(driverId, driver);

      // Update local list
      _drivers.add(driver);
      _drivers.sort((a, b) => b.dateRegistered.compareTo(a.dateRegistered));

      notifyListeners();

      debugPrint('DriverService: Successfully added new driver: ${driver.fullName}');
      return true;
    } catch (e) {
      debugPrint('Error adding driver: $e');
      _setError('Failed to add driver. Please check your internet connection and try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Update an existing driver with enhanced sync
  Future<bool> updateDriver(Driver updatedDriver) async {
    try {
      _setLoading(true);
      _clearError();

      // Validate input
      if (updatedDriver.fullName.trim().isEmpty ||
          updatedDriver.plateNumber.trim().isEmpty ||
          updatedDriver.businessPermitNumber.trim().isEmpty) {
        _setError('All fields are required');
        return false;
      }

      // Check for duplicate plate number (excluding current driver)
      if (_drivers.any((driver) =>
          driver.id != updatedDriver.id &&
          driver.plateNumber.toLowerCase() ==
              updatedDriver.plateNumber.toLowerCase().trim())) {
        _setError('Another driver with this plate number already exists');
        return false;
      }

      // Check for duplicate business permit (excluding current driver)
      if (_drivers.any((driver) =>
          driver.id != updatedDriver.id &&
          driver.businessPermitNumber ==
              updatedDriver.businessPermitNumber.trim())) {
        _setError('Another driver with this business permit number already exists');
        return false;
      }

      // Update driver data
      final driver = updatedDriver.copyWith(
        fullName: updatedDriver.fullName.trim(),
        plateNumber: updatedDriver.plateNumber.trim().toUpperCase(),
        businessPermitNumber: updatedDriver.businessPermitNumber.trim(),
        lastUpdated: DateTime.now(),
      );

      // Regenerate QR code data
      driver.qrCodeData = driver.generateQRCodeData();

      // Sync to Firestore, only if enabled
      if (_isFirebaseReady) {
        await _syncDriverToFirestore(driver);
      }

      // Update in local storage
      await _driversBox.put(driver.id, driver);

      // Update local list
      final index = _drivers.indexWhere((d) => d.id == driver.id);
      if (index != -1) {
        _drivers[index] = driver;
        _drivers.sort((a, b) => b.dateRegistered.compareTo(a.dateRegistered));
        notifyListeners();
      }

      debugPrint('DriverService: Successfully updated driver: ${driver.fullName}');
      return true;
    } catch (e) {
      debugPrint('Error updating driver: $e');
      _setError('Failed to update driver. Please check your internet connection and try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Delete a driver (soft delete - mark as inactive)
  Future<bool> deleteDriver(String driverId) async {
    try {
      _setLoading(true);
      _clearError();

      final driverIndex = _drivers.indexWhere((d) => d.id == driverId);
      if (driverIndex == -1) {
        _setError('Driver not found');
        return false;
      }

      final updatedDriver = _drivers[driverIndex].copyWith(
        isActive: false,
        lastUpdated: DateTime.now(),
      );

      // Sync to Firestore, only if enabled
      if (_isFirebaseReady) {
        await _syncDriverToFirestore(updatedDriver);
      }

      // Update in local storage
      await _driversBox.put(driverId, updatedDriver);

      // Update local list
      _drivers[driverIndex] = updatedDriver;
      notifyListeners();

      debugPrint('DriverService: Successfully deactivated driver: ${updatedDriver.fullName}');
      return true;
    } catch (e) {
      debugPrint('Error deleting driver: $e');
      _setError('Failed to delete driver. Please check your internet connection and try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Permanently delete a driver
  Future<bool> permanentlyDeleteDriver(String driverId) async {
    try {
      _setLoading(true);
      _clearError();

      // Delete from Firestore, only if enabled
      if (_isFirebaseReady) {
        await _firestore
            .collection(driversCollection)
            .doc(driverId)
            .delete();
      }

      // Delete from local storage
      await _driversBox.delete(driverId);

      // Remove from local list
      _drivers.removeWhere((d) => d.id == driverId);
      notifyListeners();

      return true;
    } catch (e) {
      debugPrint('Error permanently deleting driver: $e');
      _setError('Failed to permanently delete driver. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Force sync all drivers to Firebase
  Future<bool> forceSyncAll() async {
    try {
      if (!_isFirebaseReady) {
        _setError('Cannot sync, Firebase is not initialized.');
        debugPrint('WARNING: forceSyncAll called but Firebase is NOT initialized.');
        return false;
      }
      _setLoading(true);
      _clearError();

      int syncedCount = 0;
      List<String> errors = [];

      for (final driver in _drivers) {
        try {
          await _syncDriverToFirestore(driver);
          syncedCount++;
        } catch (e) {
          errors.add('${driver.fullName}: ${e.toString()}');
        }
      }

      if (errors.isEmpty) {
        debugPrint('DriverService: Successfully synced all $syncedCount drivers');
        return true;
      } else {
        _setError('Partial sync completed. ${errors.length} drivers failed to sync.');
        debugPrint('DriverService: Sync errors: ${errors.join(', ')}');
        return false;
      }
    } catch (e) {
      debugPrint('Error during force sync: $e');
      _setError('Failed to sync drivers. Please check your internet connection.');
      return false;
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  /// Get comprehensive sync status
  Map<String, dynamic> get syncStatus {
    return {
      'isOnline': _isOnline,
      'lastSyncTime': _lastSyncTime?.toIso8601String(),
      'totalDrivers': totalDrivers,
      'activeDrivers': activeDrivers,
      'driversAddedToday': driversAddedToday,
      'driversNeedingSync': driversNeedingSync,
      'isLoading': _isLoading,
      'errorMessage': _errorMessage,
    };
  }

  /// Load drivers from local storage
  Future<void> loadDriversFromLocal() async {
    try {
      final localDrivers = _driversBox.values.toList();
      _drivers = localDrivers;
      _drivers.sort((a, b) => b.dateRegistered.compareTo(a.dateRegistered));
      notifyListeners();
      debugPrint('DriverService: Loaded ${_drivers
          .length} drivers from local storage');
    } catch (e) {
      debugPrint('Error loading drivers from local: $e');
    }
  }

  /// Search drivers by name, plate number, or business permit
  List<Driver> searchDrivers(String query) {
    if (query
        .trim()
        .isEmpty) {
      return _drivers;
    }

    final lowercaseQuery = query.toLowerCase().trim();
    return _drivers.where((driver) =>
        driver.fullName.toLowerCase().contains(lowercaseQuery) ||
        driver.plateNumber.toLowerCase().contains(lowercaseQuery) ||
        driver.businessPermitNumber.toLowerCase().contains(lowercaseQuery)
    ).toList();
  }

  /// Get common local testing URLs for web-admin
  ///
  /// The Python HTTP server is running perfectly when you see:
  ///   Serving HTTP on :: port 8000 (http://[::]:8000/) ...
  ///
  /// You can open any of these links in a browser to access your web-admin:
  /// 
  /// To start the server, use:
  ///   python -m http.server 8000
  ///
  List<String> get commonWebAdminUrls => [
    'http://localhost:8000/index.html',
    'http://127.0.0.1:8000',
    'http://[::1]:8000',
    // You can also just use 'http://localhost:8000'
    // If you see "stuck" at Serving HTTP... it is not stuck, it is waiting for requests!
    // Open your browser and paste one of these URLs to view the app.
  ];

  /// Get driver by ID
  Driver? getDriverById(String id) {
    try {
      return _drivers.firstWhere((driver) => driver.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get drivers by status
  List<Driver> getDriversByStatus(bool isActive) {
    return _drivers.where((driver) => driver.isActive == isActive).toList();
  }

  /// Get recent drivers (registered in last 30 days)
  List<Driver> getRecentDrivers() {
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    return _drivers.where((driver) =>
        driver.dateRegistered.isAfter(thirtyDaysAgo)
    ).toList();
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

  /// Clear all data (for testing/reset purposes)
  Future<void> clearAllData() async {
    try {
      await _driversBox.clear();
      _drivers.clear();
      notifyListeners();
      debugPrint('DriverService: All data cleared');
    } catch (e) {
      debugPrint('Error clearing all data: $e');
    }
  }

  @override
  void dispose() {
    _driversBox.close();
    super.dispose();
  }
}