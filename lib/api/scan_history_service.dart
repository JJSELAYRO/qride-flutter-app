import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart' as firebase_core;
import 'dart:async';

import '../models/scan_history.dart';
import 'network_service.dart';
import 'auth_service.dart';

class ScanHistoryService extends ChangeNotifier {
  static final ScanHistoryService _instance = ScanHistoryService._internal();

  factory ScanHistoryService() => _instance;

  ScanHistoryService._internal();

  // 🔥 CRITICAL FIX: Remove direct service instantiation that causes Provider issues
  // These will be initialized lazily when needed
  NetworkService? _networkService;
  AuthService? _authService;

  // 🔥 NEW: Lazy getters for services to avoid Provider context issues
  NetworkService get _safeNetworkService {
    _networkService ??= NetworkService();
    return _networkService!;
  }

  AuthService get _safeAuthService {
    _authService ??= AuthService();
    return _authService!;
  }

  // 🔥 CRITICAL FIX: Use untyped Box to prevent casting errors
  Box? _scanHistoryBox;
  List<ScanHistory> _scanHistory = [];
  bool _isInitialized = false;
  String? _errorMessage;

  // Getters
  List<ScanHistory> get scanHistory => _scanHistory;

  bool get isInitialized => _isInitialized;

  String? get errorMessage => _errorMessage;

  /// Safe Firebase getter
  FirebaseFirestore? get _firestore {
    try {
      firebase_core.Firebase.app();
      return FirebaseFirestore.instance;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ScanHistoryService: Firebase not initialized - $e');
      }
      return null;
    }
  }

  bool get _isFirebaseAvailable {
    try {
      firebase_core.Firebase.app();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Initialize the scan history service
  Future<void> initialize() async {
    if (_isInitialized) {
      debugPrint('✅ ScanHistoryService: Already initialized, skipping...');
      return;
    }

    try {
      debugPrint('🔧 ScanHistoryService: Starting initialization...');

      // 🔥 NEW: Check if this is a new user account and ensure clean state
      final currentUser = _safeAuthService.currentUser;
      if (currentUser != null) {
        await _ensureCleanStateForNewUser(currentUser);
      }

      await _initializeWithTimeout();

      _isInitialized = true;
      debugPrint('✅ ScanHistoryService: Initialized successfully');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error initializing: $e');
      _errorMessage = e.toString();
      // Mark as initialized to prevent endless retries
      _isInitialized = true;
    }
  }

  /// 🔥 NEW: Ensure clean state for new user accounts
  Future<void> _ensureCleanStateForNewUser(dynamic currentUser) async {
    try {
      // Check if this is a truly new user (account created recently)
      final accountAge = DateTime.now().difference(currentUser.createdAt);
      final isNewAccount = accountAge.inMinutes <
          30; // Account created within last 30 minutes

      if (isNewAccount) {
        debugPrint(
            '🔧 ScanHistoryService: Detected new user account, ensuring clean scan history...');

        // Clear any existing scan history data
        _scanHistory.clear();

        // Clear local storage for this user
        final box = await _safeBox;
        if (box != null) {
          // Remove any existing scans that might belong to this user ID
          final keysToDelete = <dynamic>[];
          for (final entry in box
              .toMap()
              .entries) {
            try {
              final value = entry.value;
              String? scanUserId;

              if (value is ScanHistory) {
                scanUserId = value.userId;
              } else if (value is Map) {
                scanUserId = value['userId']?.toString();
              }

              if (scanUserId == currentUser.id ||
                  scanUserId == currentUser.firebaseUid) {
                keysToDelete.add(entry.key);
              }
            } catch (e) {
              // Skip invalid entries
              continue;
            }
          }

          // Delete all existing scans for this user
          for (final key in keysToDelete) {
            await box.delete(key);
          }

          debugPrint('✅ ScanHistoryService: Cleaned ${keysToDelete
              .length} existing scan entries for new user');
        }

        // Don't load any data from Firestore for new accounts initially
        // This prevents loading demo/test data
        return;
      }
    } catch (e) {
      debugPrint(
          '⚠️ ScanHistoryService: Error ensuring clean state for new user: $e');
    }
  }

  /// Initialize with timeout to prevent blocking
  Future<void> _initializeWithTimeout() async {
    try {
      await Future.any([
        _performInitialization(),
        Future.delayed(const Duration(seconds: 8), () {
          throw TimeoutException(
            'ScanHistoryService initialization timeout',
            Duration(seconds: 8),
          );
        }),
      ]);
    } catch (e) {
      if (e is TimeoutException) {
        debugPrint(
            '⏰ ScanHistoryService: Initialization timed out, continuing with minimal setup...');
        await _performMinimalSetup();
      } else {
        debugPrint('❌ ScanHistoryService: Initialization error: $e');
        await _performMinimalSetup();
      }
    }
  }

  /// Perform full initialization
  Future<void> _performInitialization() async {
    await _initializeHiveBox();
    await _loadLocalData();

    if (_safeNetworkService.isConnected && _isFirebaseAvailable) {
      await _setupFirestoreListeners();
    }
  }

  /// Perform minimal setup if full initialization fails
  Future<void> _performMinimalSetup() async {
    try {
      debugPrint('🔧 ScanHistoryService: Attempting minimal setup...');
      await _initializeHiveBox().timeout(const Duration(seconds: 3));
      await _loadLocalData().timeout(const Duration(seconds: 2));
      debugPrint('✅ ScanHistoryService: Minimal setup successful');
    } catch (e) {
      debugPrint('⚠️ ScanHistoryService: Minimal setup also failed: $e');
    }
  }

  /// Initialize Hive box for scan history
  Future<void> _initializeHiveBox() async {
    try {
      debugPrint('🔧 ScanHistoryService: Initializing Hive box...');

      // 🔥 CRITICAL FIX: Always use untyped box to avoid casting errors
      if (Hive.isBoxOpen('scan_history')) {
        try {
          // Get existing untyped box
          final existingBox = Hive.box('scan_history');
          if (existingBox.isOpen) {
            _scanHistoryBox = existingBox;
            debugPrint('✅ ScanHistoryService: Using existing untyped box');
            return;
          }
        } catch (accessError) {
          debugPrint(
              '⚠️ ScanHistoryService: Box exists but not accessible: $accessError');
          // Continue to try opening new box
        }
      }

      // Try to open as untyped box
      debugPrint('🔧 ScanHistoryService: Opening new untyped box...');
      final box = await Hive.openBox('scan_history');
      _scanHistoryBox = box;
      debugPrint(
          '✅ ScanHistoryService: Untyped scan history box opened successfully');

      if (_scanHistoryBox == null) {
        throw Exception(
            'Scan history box is not available after initialization');
      }

      debugPrint('✅ ScanHistoryService: Hive box initialized successfully');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error initializing Hive box: $e');
      _scanHistoryBox = null; // Clear reference on error
      // Don't rethrow - service can work without Hive
    }
  }

  /// 🔥 ENHANCED: Safe box getter with untyped access
  Future<Box?> get _safeBox async {
    try {
      // Check if current box is valid
      if (_scanHistoryBox != null && _scanHistoryBox!.isOpen) {
        return _scanHistoryBox;
      }

      // Try to reopen if closed - as untyped
      debugPrint(
          '🔄 ScanHistoryService: Box closed, attempting to reopen as untyped...');

      if (Hive.isBoxOpen('scan_history')) {
        final reopenedBox = Hive.box('scan_history');
        if (reopenedBox.isOpen) {
          _scanHistoryBox = reopenedBox;
          return reopenedBox;
        }
      } else {
        final newBox = await Hive.openBox('scan_history');
        _scanHistoryBox = newBox;
        return newBox;
      }

      return null;
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Could not get safe box: $e');
      return null;
    }
  }

  /// 🔥 NEW: Validate that a scan belongs to the current user
  bool _validateScanBelongsToUser(ScanHistory scan, dynamic currentUser) {
    if (scan.userId.isEmpty) return false;

    // Check against Firebase UID (primary)
    if (currentUser.firebaseUid != null &&
        scan.userId == currentUser.firebaseUid) {
      return true;
    }

    // Check against local user ID (fallback)
    if (scan.userId == currentUser.id) {
      return true;
    }

    // If none match, it doesn't belong to this user
    return false;
  }

  /// 🔥 NEW: Validate that scan data is reasonable and not corrupted/demo data
  bool _isValidScanData(ScanHistory scan) {
    try {
      // Check for obviously fake/demo data patterns
      final driverName = scan.driverName.toLowerCase();
      final plateNumber = scan.plateNumber.toLowerCase();

      // List of known demo/test data patterns
      final demoNames = [
        'mario cisco',
        'juan suplag',
        'erick hunas',
        'test driver',
        'demo driver',
        'sample driver'
      ];
      final demoPlates = [
        'abc-1234',
        'xyz-5678',
        'test-123',
        'demo-456',
        'sample-789'
      ];

      // Check if this looks like demo data
      if (demoNames.any((name) => driverName.contains(name)) ||
          demoPlates.any((plate) => plateNumber.contains(plate))) {
        return false; // This is demo data, don't load it
      }

      // Check timestamp is reasonable (not too far in past/future)
      final now = DateTime.now();
      final maxAge = Duration(days: 365); // 1 year max age
      final maxFuture = Duration(hours: 1); // Max 1 hour in future

      if (scan.scanTimestamp.isBefore(now.subtract(maxAge)) ||
          scan.scanTimestamp.isAfter(now.add(maxFuture))) {
        return false; // Unrealistic timestamp
      }

      return true;
    } catch (e) {
      return false; // If validation fails, consider it invalid
    }
  }

  /// 🔥 NEW: Clear all scan history for current user (useful for debugging/cleanup)
  Future<ScanHistoryResult> clearAllScanHistory() async {
    try {
      final currentUser = _safeAuthService.currentUser;
      if (currentUser == null) {
        return ScanHistoryResult.failure('No authenticated user');
      }

      debugPrint('🧹 ScanHistoryService: Clearing all scan history for user...');

      // Clear in-memory data
      _scanHistory.clear();

      // Clear local storage
      final box = await _safeBox;
      if (box != null) {
        final keysToDelete = <dynamic>[];

        for (final entry in box
            .toMap()
            .entries) {
          final key = entry.key;
          final value = entry.value;

          try {
            String? scanUserId;

            if (value is ScanHistory) {
              scanUserId = value.userId;
            } else if (value is Map) {
              scanUserId = value['userId']?.toString();
            }

            if (_validateUserIdMatch(scanUserId, currentUser)) {
              keysToDelete.add(key);
            }
          } catch (e) {
            // If we can't determine ownership, keep it safe
            continue;
          }
        }

        for (final key in keysToDelete) {
          await box.delete(key);
        }

        debugPrint('✅ ScanHistoryService: Cleared ${keysToDelete
            .length} local scan entries');
      }

      // Clear from Firebase if online
      if (_safeNetworkService.isConnected && _isFirebaseAvailable &&
          _firestore != null) {
        try {
          // Delete from scan_history collection
          final scanHistoryQuery = await _firestore!
              .collection('scan_history')
              .where('userId', isEqualTo: currentUser.firebaseUid)
              .get();

          for (final doc in scanHistoryQuery.docs) {
            await doc.reference.delete();
          }

          debugPrint('✅ ScanHistoryService: Cleared ${scanHistoryQuery.docs
              .length} Firestore scan entries');
        } catch (e) {
          debugPrint(
              '⚠️ ScanHistoryService: Could not clear Firestore data: $e');
        }
      }

      notifyListeners();
      return ScanHistoryResult.success('All scan history cleared successfully');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error clearing scan history: $e');
      return ScanHistoryResult.failure(
          'Failed to clear scan history: ${e.toString()}');
    }
  }

  /// 🔥 NEW: Helper method to validate user ID match
  bool _validateUserIdMatch(String? scanUserId, dynamic currentUser) {
    if (scanUserId == null || scanUserId.isEmpty) return false;

    return scanUserId == currentUser.firebaseUid ||
        scanUserId == currentUser.id;
  }

  /// Load local scan history data
  Future<void> _loadLocalData() async {
    try {
      final box = await _safeBox;
      if (box != null) {
        final currentUser = _safeAuthService.currentUser;
        if (currentUser != null) {
          // 🔥 ENHANCED: More strict user validation
          final List<ScanHistory> loadedScans = [];
          final List<dynamic> invalidEntries = [];

          for (final entry in box
              .toMap()
              .entries) {
            final key = entry.key;
            final value = entry.value;

            try {
              ScanHistory? scanHistory;

              if (value is ScanHistory) {
                // Already a ScanHistory object
                scanHistory = value;
              } else if (value is Map) {
                // Convert Map to ScanHistory
                scanHistory =
                    ScanHistory.fromMap(Map<String, dynamic>.from(value));
              } else {
                // Invalid data type, mark for removal
                invalidEntries.add(key);
                continue;
              }

              // 🔥 CRITICAL: Only add scans that DEFINITELY belong to current user
              // Use multiple validation checks
              final belongsToUser = _validateScanBelongsToUser(
                  scanHistory, currentUser);

              if (belongsToUser) {
                // 🔥 NEW: Additional validation - check if scan data makes sense
                if (_isValidScanData(scanHistory)) {
                  loadedScans.add(scanHistory);
                } else {
                  debugPrint(
                      '⚠️ ScanHistoryService: Removing invalid scan data: ${scanHistory
                          .id}');
                  invalidEntries.add(key);
                }
              } else {
                debugPrint(
                    '⚠️ ScanHistoryService: Removing scan that doesn\'t belong to user: ${scanHistory
                        .userId} vs ${currentUser.firebaseUid}');
                invalidEntries.add(key);
              }
            } catch (e) {
              debugPrint(
                  '⚠️ ScanHistoryService: Skipping invalid scan data: $e');
              invalidEntries.add(key);
              continue;
            }
          }

          // Clean up invalid entries
          for (final key in invalidEntries) {
            try {
              await box.delete(key);
            } catch (e) {
              debugPrint(
                  '⚠️ ScanHistoryService: Could not delete invalid entry: $e');
            }
          }

          _scanHistory = loadedScans;

          // Sort by newest first
          _scanHistory.sort((a, b) =>
              b.scanTimestamp.compareTo(a.scanTimestamp));

          // 🔥 Remove any remaining duplicates after loading
          _cleanupExistingDuplicates();

          debugPrint('✅ ScanHistoryService: Local data loaded - ${_scanHistory
              .length} valid scans (removed ${invalidEntries
              .length} invalid entries)');
        }
      }
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error loading local data: $e');
    }
  }

  /// Record a new scan
  Future<ScanHistoryResult> recordScan({
    required String scanType,
    required String qrData,
    required Map<String, dynamic> scannedInfo,
    Map<String, dynamic>? location,
    String? notes,
    String scanResult = 'success',
    String? errorMessage,
  }) async {
    try {
      final currentUser = _safeAuthService.currentUser;
      if (currentUser == null) {
        return ScanHistoryResult.failure('No authenticated user');
      }

      debugPrint('🔧 ScanHistoryService: Recording new scan - $scanType');

      // 🔥 NEW: Check for duplicate scans to prevent duplicates
      final isDuplicate = _isDuplicateScan(scanType, qrData, scannedInfo);
      if (isDuplicate) {
        debugPrint(
            '⚠️ ScanHistoryService: Duplicate scan detected, skipping...');
        return ScanHistoryResult.success('Scan already recorded');
      }

      // Create scan history entry
      final scanHistory = ScanHistory.create(
        userId: currentUser.firebaseUid ?? currentUser.id,
        scanType: scanType,
        qrData: qrData,
        scannedInfo: scannedInfo,
        location: location,
        notes: notes,
        scanResult: scanResult,
        errorMessage: errorMessage,
      );

      // Save locally first
      final box = await _safeBox;
      if (box != null) {
        await box.add(scanHistory);
        _scanHistory.insert(0, scanHistory); // Add to beginning (newest first)
        debugPrint('✅ ScanHistoryService: Scan saved locally');
      } else {
        return ScanHistoryResult.failure('Local storage not available');
      }

      // Sync to Firebase if online
      if (_safeNetworkService.isConnected && _isFirebaseAvailable) {
        try {
          await _syncScanToFirestore(scanHistory);
          debugPrint('✅ ScanHistoryService: Scan synced to Firebase');
        } catch (e) {
          debugPrint(
              '⚠️ ScanHistoryService: Firebase sync failed (continuing offline): $e');
        }
      }

      notifyListeners();
      return ScanHistoryResult.success('Scan recorded successfully');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error recording scan: $e');
      return ScanHistoryResult.failure(
          'Failed to record scan: ${e.toString()}');
    }
  }

  /// 🔥 NEW: Check if a scan is duplicate based on content and timing
  bool _isDuplicateScan(String scanType, String qrData,
      Map<String, dynamic> scannedInfo) {
    final now = DateTime.now();
    final fiveMinutesAgo = now.subtract(const Duration(minutes: 5));

    // Check for recent scans of the same content
    final recentSimilarScans = _scanHistory.where((scan) {
      // Must be within last 5 minutes
      if (scan.scanTimestamp.isBefore(fiveMinutesAgo)) return false;

      // Must be same scan type
      if (scan.scanType != scanType) return false;

      // For driver scans, check plate number and driver name
      if (scanType == 'driver_qr') {
        final existingPlate = scan.plateNumber.toLowerCase().trim();
        final newPlate = (scannedInfo['plateNumber'] ??
            scannedInfo['plate_number'] ?? '').toString().toLowerCase().trim();
        final existingName = scan.driverName.toLowerCase().trim();
        final newName = (scannedInfo['name'] ?? scannedInfo['driver_name'] ??
            '').toString().toLowerCase().trim();

        // Match by plate number AND driver name for accuracy
        return (existingPlate.isNotEmpty && newPlate.isNotEmpty &&
            existingPlate == newPlate) &&
            (existingName.isNotEmpty && newName.isNotEmpty &&
                existingName == newName && existingName != 'unknown driver');
      }

      // For friend scans, check by friend UID and name
      if (scanType == 'friend_qr') {
        final existingUid = scan.scannedInfo['uid']?.toString() ?? '';
        final newUid = scannedInfo['uid']?.toString() ?? '';
        final existingEmail = scan.scannedInfo['email']?.toString() ?? '';
        final newEmail = scannedInfo['email']?.toString() ?? '';

        // Match by UID or email if available
        if (existingUid.isNotEmpty && newUid.isNotEmpty &&
            existingUid == newUid) {
          return true;
        }
        if (existingEmail.isNotEmpty && newEmail.isNotEmpty &&
            existingEmail == newEmail) {
          return true;
        }

        // Fallback to name comparison
        final existingName = scan.scannedInfo['name']
            ?.toString()
            .toLowerCase()
            .trim() ?? '';
        final newName = scannedInfo['name']?.toString().toLowerCase().trim() ??
            '';
        return existingName.isNotEmpty && newName.isNotEmpty &&
            existingName == newName;
      }

      // For other types, check QR data similarity (but be more lenient due to timestamps)
      if (scan.qrData.isNotEmpty && qrData.isNotEmpty) {
        // For very similar QR data (excluding timestamps), consider it a duplicate
        final cleanExistingData = _cleanQRDataForComparison(scan.qrData);
        final cleanNewData = _cleanQRDataForComparison(qrData);
        return cleanExistingData == cleanNewData;
      }

      return false;
    }).toList();

    final isDuplicate = recentSimilarScans.isNotEmpty;
    if (isDuplicate) {
      debugPrint(
          '🔍 ScanHistoryService: Duplicate detected - ${recentSimilarScans
              .length} similar scans found in last 5 minutes');
    }

    return isDuplicate;
  }

  /// Clean QR data for comparison by removing timestamps and dynamic elements
  String _cleanQRDataForComparison(String qrData) {
    // Remove common timestamp patterns and dynamic elements
    String cleaned = qrData;

    // Remove ISO timestamps
    cleaned =
        cleaned.replaceAll(RegExp(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}'), '');

    // Remove millisecond timestamps
    cleaned = cleaned.replaceAll(RegExp(r'\d{13}'), '');

    // Remove scanTime, timestamp fields
    cleaned = cleaned.replaceAll(RegExp(r'"scanTime"[^,}]*[,}]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'"timestamp"[^,}]*[,}]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'"createdAt"[^,}]*[,}]'), '');
    cleaned = cleaned.replaceAll(RegExp(r'"updatedAt"[^,}]*[,}]'), '');

    // Remove extra whitespace and normalize
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();

    return cleaned;
  }

  /// Record driver scan
  Future<ScanHistoryResult> recordDriverScan({
    required String qrData,
    required Map<String, dynamic> driverInfo,
    Map<String, dynamic>? location,
    String? notes,
  }) async {
    return await recordScan(
      scanType: 'driver_qr',
      qrData: qrData,
      scannedInfo: driverInfo,
      location: location,
      notes: notes,
    );
  }

  /// Record friend scan
  Future<ScanHistoryResult> recordFriendScan({
    required String qrData,
    required Map<String, dynamic> friendInfo,
    Map<String, dynamic>? location,
    String? notes,
  }) async {
    return await recordScan(
      scanType: 'friend_qr',
      qrData: qrData,
      scannedInfo: friendInfo,
      location: location,
      notes: notes,
    );
  }

  /// Record failed scan
  Future<ScanHistoryResult> recordFailedScan({
    required String qrData,
    required String errorMessage,
    Map<String, dynamic>? location,
  }) async {
    return await recordScan(
      scanType: 'unknown',
      qrData: qrData,
      scannedInfo: {'error': errorMessage},
      location: location,
      scanResult: 'failed',
      errorMessage: errorMessage,
    );
  }

  /// Get scan history with filtering options
  List<ScanHistory> getScanHistory({
    String? scanType,
    DateTime? fromDate,
    DateTime? toDate,
    bool? favoritesOnly,
    String? searchQuery,
  }) {
    var history = List<ScanHistory>.from(_scanHistory);

    // Filter by scan type
    if (scanType != null && scanType.isNotEmpty) {
      history = history.where((scan) => scan.scanType == scanType).toList();
    }

    // Filter by date range
    if (fromDate != null) {
      history = history.where((scan) =>
      scan.scanTimestamp.isAfter(fromDate) ||
          scan.scanTimestamp.isAtSameMomentAs(fromDate)).toList();
    }
    if (toDate != null) {
      history = history.where((scan) =>
      scan.scanTimestamp.isBefore(toDate) ||
          scan.scanTimestamp.isAtSameMomentAs(toDate)).toList();
    }

    // Filter by favorites
    if (favoritesOnly == true) {
      history = history.where((scan) => scan.isFavorite).toList();
    }

    // Filter by search query
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final query = searchQuery.toLowerCase();
      history = history.where((scan) {
        return scan.displayTitle.toLowerCase().contains(query) ||
            scan.displaySubtitle.toLowerCase().contains(query) ||
            scan.driverName.toLowerCase().contains(query) ||
            scan.plateNumber.toLowerCase().contains(query) ||
            scan.permitNumber.toLowerCase().contains(query) ||
            scan.friendName.toLowerCase().contains(query) ||
            scan.friendEmail.toLowerCase().contains(query) ||
            (scan.notes?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    return history;
  }

  /// Get driver scans only
  List<ScanHistory> getDriverScans() {
    return getScanHistory(scanType: 'driver_qr');
  }

  /// Get friend scans only
  List<ScanHistory> getFriendScans() {
    return getScanHistory(scanType: 'friend_qr');
  }

  /// Get successful scans only
  List<ScanHistory> getSuccessfulScans() {
    return _scanHistory.where((scan) => scan.scanResult == 'success').toList();
  }

  /// Get failed scans only
  List<ScanHistory> getFailedScans() {
    return _scanHistory.where((scan) => scan.scanResult == 'failed').toList();
  }

  /// Get favorite scans
  List<ScanHistory> getFavoriteScans() {
    return getScanHistory(favoritesOnly: true);
  }

  /// Get recent scans (last 7 days)
  List<ScanHistory> getRecentScans() {
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    return getScanHistory(fromDate: sevenDaysAgo);
  }

  /// Toggle favorite status of a scan
  Future<ScanHistoryResult> toggleFavorite(String scanId) async {
    try {
      final scanIndex = _scanHistory.indexWhere((scan) => scan.id == scanId);
      if (scanIndex == -1) {
        return ScanHistoryResult.failure('Scan not found');
      }

      final scan = _scanHistory[scanIndex];
      final updatedScan = scan.isFavorite ? scan.removeFromFavorites() : scan
          .markAsFavorite();

      // Update in memory
      _scanHistory[scanIndex] = updatedScan;

      // Update in Hive
      final box = await _safeBox;
      if (box != null && scan.isInBox) {
        await box.put(scan.key, updatedScan);
      }

      // Sync to Firebase if online
      if (_safeNetworkService.isConnected && _isFirebaseAvailable) {
        await _syncScanToFirestore(updatedScan);
      }

      notifyListeners();
      return ScanHistoryResult.success(updatedScan.isFavorite
          ? 'Added to favorites'
          : 'Removed from favorites');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error toggling favorite: $e');
      return ScanHistoryResult.failure('Failed to update favorite status');
    }
  }

  /// Add notes to a scan
  Future<ScanHistoryResult> addNotes(String scanId, String notes) async {
    try {
      final scanIndex = _scanHistory.indexWhere((scan) => scan.id == scanId);
      if (scanIndex == -1) {
        return ScanHistoryResult.failure('Scan not found');
      }

      final scan = _scanHistory[scanIndex];
      final updatedScan = scan.addNotes(notes);

      // Update in memory
      _scanHistory[scanIndex] = updatedScan;

      // Update in Hive
      final box = await _safeBox;
      if (box != null && scan.isInBox) {
        await box.put(scan.key, updatedScan);
      }

      // Sync to Firebase if online
      if (_safeNetworkService.isConnected && _isFirebaseAvailable) {
        await _syncScanToFirestore(updatedScan);
      }

      notifyListeners();
      return ScanHistoryResult.success('Notes added successfully');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error adding notes: $e');
      return ScanHistoryResult.failure('Failed to add notes');
    }
  }

  /// Delete a scan from history
  Future<ScanHistoryResult> deleteScan(String scanId) async {
    try {
      final scanIndex = _scanHistory.indexWhere((scan) => scan.id == scanId);
      if (scanIndex == -1) {
        return ScanHistoryResult.failure('Scan not found');
      }

      final scan = _scanHistory[scanIndex];

      // Remove from memory
      _scanHistory.removeAt(scanIndex);

      // Remove from Hive
      final box = await _safeBox;
      if (box != null && scan.isInBox) {
        await scan.delete();
      }

      // Remove from Firebase if synced
      if (_safeNetworkService.isConnected && _isFirebaseAvailable &&
          scan.firebaseId != null) {
        try {
          await _firestore!
              .collection('scan_history')
              .doc(scan.firebaseId!)
              .delete();
        } catch (e) {
          debugPrint(
              '⚠️ ScanHistoryService: Could not delete from Firebase: $e');
        }
      }

      notifyListeners();
      return ScanHistoryResult.success('Scan deleted successfully');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error deleting scan: $e');
      return ScanHistoryResult.failure('Failed to delete scan');
    }
  }

  /// Get scan statistics
  Map<String, dynamic> getStatistics() {
    final totalScans = _scanHistory.length;
    final driverScans = _scanHistory
        .where((scan) => scan.scanType == 'driver_qr')
        .length;
    final friendScans = _scanHistory
        .where((scan) => scan.scanType == 'friend_qr')
        .length;
    final successfulScans = _scanHistory
        .where((scan) => scan.scanResult == 'success')
        .length;
    final failedScans = _scanHistory
        .where((scan) => scan.scanResult == 'failed')
        .length;
    final favoriteScans = _scanHistory
        .where((scan) => scan.isFavorite)
        .length;
    final syncedScans = _scanHistory
        .where((scan) => scan.isSynced)
        .length;

    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
    final recentScans = _scanHistory
        .where((scan) => scan.scanTimestamp.isAfter(thirtyDaysAgo))
        .length;

    return {
      'totalScans': totalScans,
      'driverScans': driverScans,
      'friendScans': friendScans,
      'successfulScans': successfulScans,
      'failedScans': failedScans,
      'favoriteScans': favoriteScans,
      'syncedScans': syncedScans,
      'recentScans': recentScans,
      'successRate': totalScans > 0 ? (successfulScans / totalScans * 100)
          .round() : 0,
      'syncRate': totalScans > 0 ? (syncedScans / totalScans * 100).round() : 0,
    };
  }

  /// Sync scan to Firestore
  Future<void> _syncScanToFirestore(ScanHistory scanHistory) async {
    if (!_isFirebaseAvailable || _firestore == null) return;

    try {
      final scanData = {
        'id': scanHistory.id,
        'userId': scanHistory.userId,
        'scanType': scanHistory.scanType,
        'qrData': scanHistory.qrData,
        'scannedInfo': scanHistory.scannedInfo,
        'scanTimestamp': Timestamp.fromDate(scanHistory.scanTimestamp),
        'location': scanHistory.location,
        'isSynced': true,
        'createdAt': Timestamp.fromDate(scanHistory.createdAt),
        'updatedAt': Timestamp.fromDate(scanHistory.updatedAt),
        'notes': scanHistory.notes,
        'isFavorite': scanHistory.isFavorite,
        'scanResult': scanHistory.scanResult,
        'errorMessage': scanHistory.errorMessage,
      };

      DocumentReference docRef;
      if (scanHistory.firebaseId != null) {
        docRef =
            _firestore!.collection('scan_history').doc(scanHistory.firebaseId);
        await docRef.set(scanData);
      } else {
        docRef = await _firestore!.collection('scan_history').add(scanData);
        // Update the scan with Firebase ID
        final updatedScan = scanHistory.markAsSynced(firebaseId: docRef.id);
        final scanIndex = _scanHistory.indexWhere((scan) =>
        scan.id == scanHistory.id);
        if (scanIndex != -1) {
          _scanHistory[scanIndex] = updatedScan;
          final box = await _safeBox;
          if (box != null && scanHistory.isInBox) {
            await box.put(scanHistory.key, updatedScan);
          }
        }
      }

      debugPrint('✅ ScanHistoryService: Scan synced to Firestore');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error syncing scan: $e');
    }
  }

  /// Setup Firestore listeners
  Future<void> _setupFirestoreListeners() async {
    if (!_isFirebaseAvailable || _firestore == null) return;

    final currentUser = _safeAuthService.currentUser;
    if (currentUser == null) return;

    try {
      debugPrint('🔧 ScanHistoryService: Setting up Firestore listeners...');

      // Listen to scan_history collection
      _firestore!
          .collection('scan_history')
          .where('userId', isEqualTo: currentUser.firebaseUid)
          .snapshots()
          .listen((snapshot) {
        _handleFirestoreUpdates(snapshot);
      }, onError: (error) {
        debugPrint(
            '❌ ScanHistoryService: Error in scan_history listener: $error');
      });

      // 🔥 NEW: Listen to user's personal activities for QR scans
      final userFirebaseUid = currentUser.firebaseUid;
      if (userFirebaseUid != null) {
        _firestore!
            .collection('users')
            .doc(userFirebaseUid)
            .collection('activities')
            .where('activityType', isEqualTo: 'qr_code_scanned')
            .snapshots()
            .listen((snapshot) {
          _handleActivityUpdates(snapshot);
        }, onError: (error) {
          debugPrint(
              '❌ ScanHistoryService: Error in activities listener: $error');
        });

        // 🔥 NEW: Listen to ride history for QR scans
        _firestore!
            .collection('rideHistory')
            .where('userId', isEqualTo: userFirebaseUid)
            .where('source', isEqualTo: 'mobile_qr_scan')
            .snapshots()
            .listen((snapshot) {
          _handleRideHistoryUpdates(snapshot);
        }, onError: (error) {
          debugPrint(
              '❌ ScanHistoryService: Error in rideHistory listener: $error');
        });
      }

      debugPrint(
          '✅ ScanHistoryService: Firestore listeners setup successfully');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error setting up listeners: $e');
    }
  }

  /// Handle Firestore updates for scan_history

  /// Handle Firestore updates for scan_history collection
  void _handleFirestoreUpdates(QuerySnapshot snapshot) {
    try {
      for (final change in snapshot.docChanges) {
        final data = change.doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        switch (change.type) {
          case DocumentChangeType.added:
          case DocumentChangeType.modified:
        // 🔥 FIX: Fire and forget async call to prevent blocking
          _handleScanUpdate(change.doc.id, data).catchError((e) {
            debugPrint('❌ ScanHistoryService: Error in scan update: $e');
          });
            break;
          case DocumentChangeType.removed:
          // 🔥 FIX: Fire and forget async call to prevent blocking
            _handleScanRemoval(change.doc.id).catchError((e) {
              debugPrint('❌ ScanHistoryService: Error in scan removal: $e');
            });
            break;
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error handling Firestore updates: $e');
    }
  }

  /// Handle activity updates from users/{userUID}/activities
  void _handleActivityUpdates(QuerySnapshot snapshot) {
    try {
      for (final change in snapshot.docChanges) {
        final data = change.doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        switch (change.type) {
          case DocumentChangeType.added:
          case DocumentChangeType.modified:
        // 🔥 FIX: Fire and forget async call to prevent blocking
          _handleActivityScanUpdate(change.doc.id, data).catchError((e) {
            debugPrint(
                '❌ ScanHistoryService: Error in activity scan update: $e');
          });
            break;
          case DocumentChangeType.removed:
          // 🔥 FIX: Fire and forget async call to prevent blocking
            _handleActivityScanRemoval(change.doc.id).catchError((e) {
              debugPrint(
                  '❌ ScanHistoryService: Error in activity scan removal: $e');
            });
            break;
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error handling activity updates: $e');
    }
  }

  /// Handle ride history updates from rideHistory
  Future<void> _handleRideHistoryUpdates(QuerySnapshot snapshot) async {
    try {
      final List<Future<void>> futures = [];
      for (final change in snapshot.docChanges) {
        final data = change.doc.data() as Map<String, dynamic>?;
        if (data == null) continue;

        switch (change.type) {
          case DocumentChangeType.added:
          case DocumentChangeType.modified:
        // 🔥 FIX: Await all updates to ensure data consistency
          futures.add(
            _handleRideHistoryScanUpdate(change.doc.id, data).catchError((e) {
              debugPrint(
                  '❌ ScanHistoryService: Error in ride history scan update: $e');
            }),
          );
            break;
          case DocumentChangeType.removed:
          // 🔥 FIX: Fire and forget async call to prevent blocking
            _handleRideHistoryScanRemoval(change.doc.id).catchError((e) {
              debugPrint(
                  '❌ ScanHistoryService: Error in ride history scan removal: $e');
            });
            break;
        }
      }

      await Future.wait(futures);

      notifyListeners();
    } catch (e) {
      debugPrint(
          '❌ ScanHistoryService: Error handling ride history updates: $e');
    }
  }

  /// Handle individual scan update from activities
  Future<void> _handleActivityScanUpdate(String activityId,
      Map<String, dynamic> data) async {
    try {
      // 🔥 FIX: Check for existing scans from other sources to prevent duplicates
      final scanTimestamp = data['timestamp'] is Timestamp
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now();

      // Create unique content hash for this scan
      final contentHash = _generateScanContentHash(data, 'activity');

      // Check if we already have this scan from any source (by content, not just activityId)
      final existingIndex = _scanHistory.indexWhere((scan) {
        // Check by activityId first
        if (scan.activityId != null && scan.activityId == activityId) {
          return true;
        }

        // Check by content hash to prevent cross-source duplicates
        final existingHash = _generateScanContentHashFromScan(scan);
        if (existingHash == contentHash) {
          // Only consider it duplicate if within 2 minutes (same QR scan session)
          final timeDiff = scanTimestamp.difference(scan.scanTimestamp).abs();
          return timeDiff.inMinutes < 2;
        }

        return false;
      });

      // Extract scan type - activities use 'qr_code_scanned' as activityType
      String scanType = 'unknown';
      if (data['driverInfo'] != null) {
        scanType = 'driver_qr';
      } else if (data['friendInfo'] != null) {
        scanType = 'friend_qr';
      }

      // Extract QR data
      String qrData = '';
      if (data['qrData'] is String) {
        qrData = data['qrData'];
      }

      // Build scanned info based on type
      Map<String, dynamic> scannedInfo = {};
      if (scanType == 'driver_qr' && data['driverInfo'] is Map) {
        scannedInfo = Map<String, dynamic>.from(data['driverInfo']);
      } else if (scanType == 'friend_qr' && data['friendInfo'] is Map) {
        scannedInfo = Map<String, dynamic>.from(data['friendInfo']);
      } else if (data['payload'] is Map) {
        scannedInfo = Map<String, dynamic>.from(data['payload']);
      }

      DateTime createdAt = scanTimestamp;
      if (data['createdAt'] is Timestamp) {
        createdAt = (data['createdAt'] as Timestamp).toDate();
      }

      // Extract location
      Map<String, dynamic>? location;
      if (data['location'] is Map<String, dynamic>) {
        location = Map<String, dynamic>.from(data['location']);
      }

      final scanHistory = ScanHistory(
        id: 'activity_$activityId',
        userId: data['userId'] ?? '',
        scanType: scanType,
        qrData: qrData,
        scannedInfo: scannedInfo,
        scanTimestamp: scanTimestamp,
        location: location,
        isSynced: true,
        firebaseId: null,
        activityId: activityId,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        notes: data['notes'],
        isFavorite: data['isFavorite'] ?? false,
        scanResult: data['messageStatus'] == 'completed'
            ? 'success'
            : (data['scanResult'] ?? 'success'),
        errorMessage: data['errorMessage'],
      );

      if (existingIndex != -1) {
        // Update existing scan - keep the most complete data
        final existing = _scanHistory[existingIndex];
        final updated = _mergeScanData(existing, scanHistory);
        _scanHistory[existingIndex] = updated;
        debugPrint(
            '🔄 ScanHistoryService: Updated existing scan from activity (merged data)');
      } else {
        // Add new scan only if it's not a duplicate
        _scanHistory.add(scanHistory);
        _scanHistory.sort((a, b) => b.scanTimestamp.compareTo(a.scanTimestamp));
        debugPrint('✅ ScanHistoryService: Added new scan from activity');
      }

      // Save to Hive
      final box = await _safeBox;
      if (box != null) {
        await box.put(scanHistory.id, scanHistory);
      }
    } catch (e) {
      debugPrint(
          '❌ ScanHistoryService: Error handling activity scan update: $e');
    }
  }

  /// Handle individual scan update from rideHistory
  Future<void> _handleRideHistoryScanUpdate(String rideId,
      Map<String, dynamic> data) async {
    try {
      // 🔥 FIX: Check for existing scans from other sources to prevent duplicates
      final scanTimestamp = data['rideTime'] is Timestamp
          ? (data['rideTime'] as Timestamp).toDate()
          : (data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now());

      // Create unique content hash for this scan
      final contentHash = _generateScanContentHash(data, 'rideHistory');

      // Check if we already have this scan from any source
      final existingIndex = _scanHistory.indexWhere((scan) {
        // Check by rideHistoryId first
        if (scan.rideHistoryId != null && scan.rideHistoryId == rideId) {
          return true;
        }

        // Check by content hash to prevent cross-source duplicates
        final existingHash = _generateScanContentHashFromScan(scan);
        if (existingHash == contentHash) {
          // Only consider it duplicate if within 2 minutes (same QR scan session)
          final timeDiff = scanTimestamp.difference(scan.scanTimestamp).abs();
          return timeDiff.inMinutes < 2;
        }

        return false;
      });

      // rideHistory primarily contains driver information
      String scanType = 'driver_qr';

      // Extract QR data from qrScanData if available
      String qrData = '';
      if (data['qrScanData'] is Map) {
        final qrScanData = data['qrScanData'] as Map<String, dynamic>;
        qrData = qrScanData['rawQRData'] ?? '';
      }

      // Build driver info from rideHistory fields
      Map<String, dynamic> scannedInfo = {};
      if (data['driverName'] != null || data['plateNumber'] != null) {
        scannedInfo = {
          'name': data['driverName'] ?? 'Unknown Driver',
          'driver_name': data['driverName'] ?? 'Unknown Driver',
          'plateNumber': data['plateNumber'] ?? '',
          'plate_number': data['plateNumber'] ?? '',
          'permitNumber': data['permitNumber'] ?? '',
          'mtop_number': data['permitNumber'] ?? '',
          'permit': data['permitNumber'] ?? '',
        };

        // Add parsed driver info if available
        if (data['qrScanData'] is Map) {
          final qrScanData = data['qrScanData'] as Map<String, dynamic>;
          if (qrScanData['parsedDriverInfo'] is Map) {
            final parsedInfo = qrScanData['parsedDriverInfo'] as Map<
                String,
                dynamic>;
            scannedInfo.addAll(parsedInfo);
          }
        }
      }

      DateTime createdAt = scanTimestamp;
      if (data['createdAt'] is Timestamp) {
        createdAt = (data['createdAt'] as Timestamp).toDate();
      }

      // Extract location
      Map<String, dynamic>? location;
      if (data['location'] is String && data['location'].isNotEmpty) {
        location = {
          'description': data['location'],
          'name': data['location'],
        };
      }

      final scanHistory = ScanHistory(
        id: 'ride_$rideId',
        userId: data['userId'] ?? '',
        scanType: scanType,
        qrData: qrData,
        scannedInfo: scannedInfo,
        scanTimestamp: scanTimestamp,
        location: location,
        isSynced: true,
        firebaseId: null,
        rideHistoryId: rideId,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        notes: data['notes'],
        isFavorite: data['isFavorite'] ?? false,
        scanResult: data['messageStatus'] == 'completed'
            ? 'success'
            : (data['status'] == 'qr_scanned' ? 'success' : 'failed'),
        errorMessage: data['errorMessage'],
      );

      if (existingIndex != -1) {
        // Update existing scan - keep the most complete data
        final existing = _scanHistory[existingIndex];
        final updated = _mergeScanData(existing, scanHistory);
        _scanHistory[existingIndex] = updated;
        debugPrint(
            '🔄 ScanHistoryService: Updated existing scan from rideHistory (merged data)');
      } else {
        // Add new scan only if it's not a duplicate
        _scanHistory.add(scanHistory);
        _scanHistory.sort((a, b) => b.scanTimestamp.compareTo(a.scanTimestamp));
        debugPrint('✅ ScanHistoryService: Added new scan from rideHistory');
      }

      // Save to Hive
      final box = await _safeBox;
      if (box != null) {
        await box.put(scanHistory.id, scanHistory);
      }
    } catch (e) {
      debugPrint(
          '❌ ScanHistoryService: Error handling ride history scan update: $e');
    }
  }

  /// Handle scan removal from activities
  Future<void> _handleActivityScanRemoval(String activityId) async {
    try {
      final scanIndex = _scanHistory.indexWhere((scan) =>
      scan.activityId != null && scan.activityId == activityId);
      if (scanIndex != -1) {
        final scan = _scanHistory[scanIndex];
        _scanHistory.removeAt(scanIndex);

        final box = await _safeBox;
        if (box != null && scan.isInBox) {
          await scan.delete();
        }
      }
    } catch (e) {
      debugPrint(
          '❌ ScanHistoryService: Error handling activity scan removal: $e');
    }
  }

  /// Handle scan removal from rideHistory
  Future<void> _handleRideHistoryScanRemoval(String rideId) async {
    try {
      final scanIndex = _scanHistory.indexWhere((scan) =>
      scan.rideHistoryId != null && scan.rideHistoryId == rideId);
      if (scanIndex != -1) {
        final scan = _scanHistory[scanIndex];
        _scanHistory.removeAt(scanIndex);

        final box = await _safeBox;
        if (box != null && scan.isInBox) {
          await scan.delete();
        }
      }
    } catch (e) {
      debugPrint(
          '❌ ScanHistoryService: Error handling ride history scan removal: $e');
    }
  }

  /// Handle individual scan update from Firestore
  Future<void> _handleScanUpdate(String firebaseId,
      Map<String, dynamic> data) async {
    try {
      // Check if we already have this scan
      final existingIndex = _scanHistory.indexWhere((scan) =>
      scan.firebaseId == firebaseId);

      final scanHistory = ScanHistory(
        id: data['id'] ?? firebaseId,
        userId: data['userId'] ?? '',
        scanType: data['scanType'] ?? 'unknown',
        qrData: data['qrData'] ?? '',
        scannedInfo: Map<String, dynamic>.from(data['scannedInfo'] ?? {}),
        scanTimestamp: (data['scanTimestamp'] as Timestamp?)?.toDate() ??
            DateTime.now(),
        location: data['location'] != null ? Map<String, dynamic>.from(
            data['location']) : null,
        isSynced: data['isSynced'] ?? true,
        firebaseId: firebaseId,
        createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
            DateTime.now(),
        updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ??
            DateTime.now(),
        notes: data['notes'],
        isFavorite: data['isFavorite'] ?? false,
        scanResult: data['scanResult'] ?? 'success',
        errorMessage: data['errorMessage'],
      );

      if (existingIndex != -1) {
        // Update existing scan
        _scanHistory[existingIndex] = scanHistory;
      } else {
        // Add new scan
        _scanHistory.add(scanHistory);
        // Sort by newest first
        _scanHistory.sort((a, b) => b.scanTimestamp.compareTo(a.scanTimestamp));
      }

      // Save to Hive
      final box = await _safeBox;
      if (box != null) {
        await box.put(scanHistory.id, scanHistory);
      }
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error handling scan update: $e');
    }
  }

  /// Handle scan removal from Firestore
  Future<void> _handleScanRemoval(String firebaseId) async {
    try {
      final scanIndex = _scanHistory.indexWhere((scan) =>
      scan.firebaseId == firebaseId);
      if (scanIndex != -1) {
        final scan = _scanHistory[scanIndex];
        _scanHistory.removeAt(scanIndex);

        // Remove from Hive
        final box = await _safeBox;
        if (box != null && scan.isInBox) {
          await scan.delete();
        }
      }
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error handling scan removal: $e');
    }
  }

  /// Generate content hash for scan data to detect cross-source duplicates
  String _generateScanContentHash(Map<String, dynamic> data, String source) {
    try {
      String driverName = '';
      String plateNumber = '';
      String permitNumber = '';
      String friendUid = '';
      String friendEmail = '';

      if (source == 'activity') {
        // Extract from activity data
        if (data['driverInfo'] is Map) {
          final driverInfo = data['driverInfo'] as Map<String, dynamic>;
          driverName = driverInfo['name'] ?? driverInfo['driver_name'] ?? '';
          plateNumber =
              driverInfo['plateNumber'] ?? driverInfo['plate_number'] ?? '';
          permitNumber =
              driverInfo['permitNumber'] ?? driverInfo['mtop_number'] ?? '';
        }
        if (data['friendInfo'] is Map) {
          final friendInfo = data['friendInfo'] as Map<String, dynamic>;
          friendUid = friendInfo['uid'] ?? '';
          friendEmail = friendInfo['email'] ?? '';
        }
      } else if (source == 'rideHistory') {
        // Extract from ride history data
        driverName = data['driverName'] ?? '';
        plateNumber = data['plateNumber'] ?? '';
        permitNumber = data['permitNumber'] ?? '';
      }

      // Create normalized hash
      final contentParts = [
        driverName.toLowerCase().trim(),
        plateNumber.toLowerCase().trim(),
        permitNumber.toLowerCase().trim(),
        friendUid.toLowerCase().trim(),
        friendEmail.toLowerCase().trim(),
      ].where((part) => part.isNotEmpty).join('|');

      return contentParts.isEmpty ? DateTime
          .now()
          .millisecondsSinceEpoch
          .toString() : contentParts;
    } catch (e) {
      return DateTime
          .now()
          .millisecondsSinceEpoch
          .toString();
    }
  }

  /// Generate content hash from existing scan for duplicate detection
  String _generateScanContentHashFromScan(ScanHistory scan) {
    try {
      final List<String> contentParts = [];

      // Only add to contentParts if not empty
      if (scan.driverName.isNotEmpty) {
        contentParts.add(scan.driverName.toLowerCase().trim());
      }
      if (scan.plateNumber.isNotEmpty) {
        contentParts.add(scan.plateNumber.toLowerCase().trim());
      }
      if (scan.permitNumber.isNotEmpty) {
        contentParts.add(scan.permitNumber.toLowerCase().trim());
      }
      if (scan.friendEmail.isNotEmpty) {
        contentParts.add(scan.friendEmail.toLowerCase().trim());
      }
      final uid = scan.scannedInfo['uid']?.toString();
      if (uid != null && uid.isNotEmpty) {
        contentParts.add(uid.toLowerCase().trim());
      }

      return contentParts.isNotEmpty ? contentParts.join('|') : scan.id;
    } catch (e) {
      return scan.id;
    }
  }

  /// Merge scan data from multiple sources, keeping the most complete information
  ScanHistory _mergeScanData(ScanHistory existing, ScanHistory newScan) {
    // Use the scan with more complete information, preferring newer data
    return ScanHistory(
      id: existing.id,
      // Keep original ID
      userId: existing.userId,
      scanType: existing.scanType,
      qrData: newScan.qrData.isNotEmpty ? newScan.qrData : existing.qrData,
      scannedInfo: {
        ...existing.scannedInfo,
        ...newScan.scannedInfo, // New data overwrites existing
      },
      scanTimestamp: existing.scanTimestamp,
      // Keep original timestamp
      location: newScan.location ?? existing.location,
      isSynced: true,
      // Mark as synced since we have Firebase data
      firebaseId: existing.firebaseId,
      activityId: existing.activityId ?? newScan.activityId,
      rideHistoryId: existing.rideHistoryId ?? newScan.rideHistoryId,
      createdAt: existing.createdAt,
      updatedAt: DateTime.now(),
      notes: newScan.notes?.isNotEmpty == true ? newScan.notes : existing.notes,
      isFavorite: existing.isFavorite || newScan.isFavorite,
      scanResult: newScan.scanResult == 'success'
          ? newScan.scanResult
          : existing.scanResult,
      errorMessage: existing.errorMessage ?? newScan.errorMessage,
    );
  }

  /// Refresh scan history from all Firestore sources (scan_history, activities, rideHistory)
  Future<void> refreshFromFirestore() async {
    if (!_safeNetworkService.isConnected || !_isFirebaseAvailable ||
        _firestore == null) {
      debugPrint(
          '⚠️ ScanHistoryService: Cannot refresh - offline or Firebase unavailable');
      return;
    }

    final currentUser = _safeAuthService.currentUser;
    if (currentUser == null) return;

    try {
      debugPrint(
          '🔄 ScanHistoryService: Refreshing from all Firestore collections...');

      // 1. Refresh from scan_history collection
      await _refreshFromScanHistory();

      // 2. Refresh from user activities
      final userFirebaseUid = currentUser.firebaseUid;
      if (userFirebaseUid != null) {
        await _refreshFromActivities(userFirebaseUid);
        await _refreshFromRideHistory(userFirebaseUid);
      }

      // Sort all scans by timestamp
      _scanHistory.sort((a, b) => b.scanTimestamp.compareTo(a.scanTimestamp));

      debugPrint('✅ ScanHistoryService: Refresh completed - ${_scanHistory
          .length} total scans');
      notifyListeners();
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error refreshing from Firestore: $e');
    }
  }

  /// Refresh from scan_history collection
  Future<void> _refreshFromScanHistory() async {
    final currentUser = _safeAuthService.currentUser;
    if (currentUser == null) return;

    try {
      // 🔥 NEW: Additional validation for new accounts
      final accountAge = DateTime.now().difference(currentUser.createdAt);
      final isNewAccount = accountAge.inHours <
          24; // Account created within last 24 hours

      if (isNewAccount) {
        debugPrint(
            '⚠️ ScanHistoryService: Skipping Firestore refresh for new account to prevent loading incorrect data');
        return;
      }

      final query = await _firestore!
          .collection('scan_history')
          .where('userId', isEqualTo: currentUser.firebaseUid)
          .orderBy('scanTimestamp', descending: true)
          .get();

      // 🔥 NEW: Double-check each document belongs to current user
      int validScans = 0;
      for (final doc in query.docs) {
        final data = doc.data();
        final docUserId = data['userId']?.toString();

        // Only process scans that definitely belong to this user
        if (docUserId == currentUser.firebaseUid ||
            docUserId == currentUser.id) {
          _handleScanUpdate(doc.id, data);
          validScans++;
        } else {
          debugPrint(
              '⚠️ ScanHistoryService: Skipped scan with mismatched userId: $docUserId vs ${currentUser
                  .firebaseUid}');
        }
      }

      debugPrint(
          '✅ ScanHistoryService: Refreshed $validScans valid scans from scan_history (${query
              .docs.length} total)');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error refreshing scan_history: $e');
    }
  }

  /// Refresh from user activities
  Future<void> _refreshFromActivities(String userUid) async {
    try {
      // 🔥 NEW: Additional validation for new accounts
      final currentUser = _safeAuthService.currentUser;
      if (currentUser != null) {
        final accountAge = DateTime.now().difference(currentUser.createdAt);
        final isNewAccount = accountAge.inHours <
            24; // Account created within last 24 hours

        if (isNewAccount) {
          debugPrint(
              '⚠️ ScanHistoryService: Skipping activities refresh for new account to prevent loading incorrect data');
          return;
        }
      }

      final query = await _firestore!
          .collection('users')
          .doc(userUid)
          .collection('activities')
          .where('activityType', isEqualTo: 'qr_code_scanned')
          .orderBy('timestamp', descending: true)
          .get();

      // 🔥 NEW: Double-check each activity belongs to current user
      int validScans = 0;
      for (final doc in query.docs) {
        final data = doc.data();
        final docUserId = data['userId']?.toString();

        // Only process activities that definitely belong to this user
        if (docUserId == userUid || docUserId == currentUser?.id) {
          _handleActivityScanUpdate(doc.id, data);
          validScans++;
        } else {
          debugPrint(
              '⚠️ ScanHistoryService: Skipped activity with mismatched userId: $docUserId vs $userUid');
        }
      }

      debugPrint(
          '✅ ScanHistoryService: Refreshed $validScans valid scans from activities (${query
              .docs.length} total)');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error refreshing activities: $e');
    }
  }

  /// Refresh from ride history
  Future<void> _refreshFromRideHistory(String userUid) async {
    try {
      // 🔥 NEW: Additional validation for new accounts
      final currentUser = _safeAuthService.currentUser;
      if (currentUser != null) {
        final accountAge = DateTime.now().difference(currentUser.createdAt);
        final isNewAccount = accountAge.inHours <
            24; // Account created within last 24 hours

        if (isNewAccount) {
          debugPrint(
              '⚠️ ScanHistoryService: Skipping rideHistory refresh for new account to prevent loading incorrect data');
          return;
        }
      }

      final query = await _firestore!
          .collection('rideHistory')
          .where('userId', isEqualTo: userUid)
          .where('source', isEqualTo: 'mobile_qr_scan')
          .orderBy('createdAt', descending: true)
          .get();

      // 🔥 NEW: Double-check each ride belongs to current user
      int validScans = 0;
      for (final doc in query.docs) {
        final data = doc.data();
        final docUserId = data['userId']?.toString();

        // Only process rides that definitely belong to this user
        if (docUserId == userUid || docUserId == currentUser?.id) {
          _handleRideHistoryScanUpdate(doc.id, data);
          validScans++;
        } else {
          debugPrint(
              '⚠️ ScanHistoryService: Skipped ride with mismatched userId: $docUserId vs $userUid');
        }
      }

      debugPrint(
          '✅ ScanHistoryService: Refreshed $validScans valid scans from rideHistory (${query
              .docs.length} total)');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error refreshing rideHistory: $e');
    }
  }

  /// Sync all local scans to Firestore
  Future<void> syncAllToFirestore() async {
    if (!_safeNetworkService.isConnected || !_isFirebaseAvailable) return;

    try {
      // 🔥 Optionally cleanup existing duplicates before syncing
      _cleanupExistingDuplicates();

      debugPrint(
          '🔄 ScanHistoryService: Syncing all local scans to Firestore...');

      final unsyncedScans = _scanHistory
          .where((scan) => !scan.isSynced)
          .toList();

      for (final scan in unsyncedScans) {
        await _syncScanToFirestore(scan);
        await Future.delayed(
            const Duration(milliseconds: 100)); // Rate limiting
      }

      debugPrint('✅ ScanHistoryService: Synced ${unsyncedScans
          .length} scans to Firestore');
    } catch (e) {
      debugPrint('❌ ScanHistoryService: Error syncing to Firestore: $e');
    }
  }

  /// 🔥 NEW: Cleanup existing duplicates from scan history (no-op)
  void _cleanupExistingDuplicates() {
    // This method is intentionally left empty after removing old duplicate logic.
    // If you want to cleanup duplicates, implement logic here.
  }
}


class ScanHistoryResult {
  final bool success;
  final String message;

  const ScanHistoryResult._({required this.success, required this.message});

  factory ScanHistoryResult.success(String message) =>
      ScanHistoryResult._(success: true, message: message);

  factory ScanHistoryResult.failure(String message) =>
      ScanHistoryResult._(success: false, message: message);
}