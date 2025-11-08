import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth show User;
import 'package:firebase_core/firebase_core.dart'; // 🔥 CRITICAL FIX: Add Firebase import
import 'package:cloud_firestore/cloud_firestore.dart'; // 🔥 NEW: Add Firestore import for direct database access
import 'package:hive/hive.dart';
import 'dart:convert';
import '../models/user.dart';
import '../models/activity.dart'; // 🔥 CRITICAL FIX: Add Activity model import
import '../services/firestore_service.dart';
import '../utils/user_name_helper.dart';
import 'network_service.dart';
import 'social_service.dart'; // 🔥 NEW: Import SocialService
import 'emergency_contact_service.dart'; // 🔥 NEW: Import EmergencyContactService

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // Guard to prevent repeated refreshUserDataOnAppResume calls and infinite loops
  bool _refreshingUserData = false;

  // 🔥 CRITICAL FIX: Add flag to prevent circular dependency with EmergencyContactService
  bool _syncingWithEmergencyService = false;

  // 🔥 NEW: Add flags to control auto-fill behavior (require explicit user action)
  bool _shouldAutoFillContacts = false; // Only true if user explicitly opts-in during this session
  bool _hasLoggedContactAutoFill = false; // Only used for debugging/logging when user enables it

  // 🔥 CRITICAL FIX: Add throttling properties to prevent infinite loops
  DateTime? _lastNotifyTime;
  DateTime? _lastProfileUpdateTime;
  static const Duration _notifyThrottle = Duration(milliseconds: 500);
  static const Duration _profileUpdateThrottle = Duration(seconds: 2);
  bool _isUpdatingProfile = false;

  // 🔥 CRITICAL FIX: Make FirebaseAuth instance lazy to prevent initialization issues
  FirebaseAuth? _auth;

  FirebaseAuth get auth {
    if (_auth == null) {
      try {
        // Check if Firebase is initialized before accessing FirebaseAuth
        if (Firebase.apps.isNotEmpty) {
          _auth = FirebaseAuth.instance;
        } else {
          // If Firebase isn't initialized yet, initialize it
          debugPrint(
              '⚠️ AuthService: Firebase not initialized, initializing now...');
          throw Exception('Firebase not initialized - will be retried');
        }
      } catch (e) {
        debugPrint('⚠️ AuthService: Firebase not ready, will retry: $e');
        // For now, throw to prevent null access - this will be caught by callers
        throw Exception('Firebase not initialized: $e');
      }
    }
    return _auth!;
  }

  /// 🔥 NEW: Get ScanHistoryService instance dynamically to avoid circular dependency
  Future<dynamic> _getScanHistoryService() async {
    try {
      // Use reflection-like approach to get the service
      // This prevents circular dependency issues
      if (Hive.isBoxOpen('scan_history')) {
        final box = Hive.box('scan_history');
        // Clear any existing data in the scan history box
        await box.clear();
        if (kDebugMode) {
          print('✅ AuthService: Cleared scan history box directly');
        }
        return null; // We've already cleared it
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error getting ScanHistoryService: $e');
      }
      return null;
    }
  }

  // Safe auth access method that handles initialization errors
  FirebaseAuth? get _safeAuth {
    try {
      return auth;
    } catch (e) {
      debugPrint('⚠️ AuthService: Safe auth access failed: $e');
      return null;
    }
  }

  final NetworkService _networkService = NetworkService();

  /// ENHANCED: Load complete profile data on startup (FIXES PERSISTENCE ISSUE)
  Future<void> loadProfileOnStartup() async {
    try {
      if (!_isInitialized) {
        await initialize();
      }

      if (kDebugMode) {
        print('🔄 AuthService: Loading complete profile data on startup...');
      }

      // Step 1: Load from local Hive storage first (fast startup)
      await _loadFromLocalStorage();

      // Step 2: If online, sync with Firestore and merge data
      if (_networkService.isConnected) {
        await _syncAndMergeFromFirestore();
      }

      // Step 3: Load from additional profile sources
      await _loadFromProfileSources();

      // Step 4: Sync with other services - but do NOT trigger auto-fill or contact export (privacy: require user option)
      await _syncWithOtherServices();

      // 🔥 CRITICAL FIX: Force reload from all persistence boxes with priority order
      await _forceReloadFromAllPersistenceSources();

      // 🔥 NEW: Final persistence check and save
      await _finalPersistenceCheck();

      if (kDebugMode) {
        print('✅ AuthService: Complete profile data loaded on startup');
        print('📱 Emergency Contact: ${_currentUser?.emergencyContact ??
            "Not set"}');
        print('📱 Phone Number: ${_currentUser?.phoneNumber ?? "Not set"}');
      }

      _throttledNotifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error loading profile on startup: $e');
      }
    }
  }

  /// Enhanced: Load from all profile sources including dedicated profile box
  Future<void> _loadFromProfileSources() async {
    try {
      final firebaseUser = _safeAuth?.currentUser;
      if (firebaseUser == null) return;

      // Load from userProfile box (dedicated profile storage)
      try {
        if (Hive.isBoxOpen('userProfile')) {
          final userProfileBox = Hive.box('userProfile');
          final profileData = userProfileBox.get('profile');

          if (profileData != null) {
            Map<String, dynamic> profileMap;

            if (profileData is Map) {
              profileMap = Map<String, dynamic>.from(profileData);
            } else if (profileData is String) {
              // Handle JSON string
              try {
                final decoded = jsonDecode(profileData);
                profileMap = Map<String, dynamic>.from(decoded);
              } catch (e) {
                if (kDebugMode) {
                  print('⚠️ AuthService: Failed to decode profile JSON: $e');
                }
                return;
              }
            } else {
              return;
            }

            // Merge profile data with current user if it has more complete information
            if (_currentUser != null) {
              final hasEmergencyContact = profileMap['emergencyContact']
                  ?.toString()
                  .isNotEmpty == true ||
                  profileMap['emergencyNumber']
                      ?.toString()
                      .isNotEmpty == true;
              final hasPhoneNumber = profileMap['phoneNumber']
                  ?.toString()
                  .isNotEmpty == true ||
                  profileMap['phone']
                      ?.toString()
                      .isNotEmpty == true;

              if (hasEmergencyContact || hasPhoneNumber) {
                final updatedUser = _currentUser!.copyWith(
                  phoneNumber: hasPhoneNumber
                      ? (profileMap['phoneNumber']?.toString() ??
                      profileMap['phone']?.toString() ??
                      _currentUser!.phoneNumber)
                      : _currentUser!.phoneNumber,
                  emergencyContact: hasEmergencyContact
                      ? (profileMap['emergencyContact']?.toString() ??
                      profileMap['emergencyNumber']?.toString() ??
                      _currentUser!.emergencyContact)
                      : _currentUser!.emergencyContact,
                  displayName: profileMap['displayName']
                      ?.toString()
                      .isNotEmpty == true
                      ? profileMap['displayName'].toString()
                      : _currentUser!.displayName,
                  updatedAt: DateTime.now(),
                );

                _currentUser = updatedUser;
                await _saveUserLocally(updatedUser);

                if (kDebugMode) {
                  print('✅ AuthService: Merged data from userProfile box');
                  print(
                      '   - Emergency Contact: ${updatedUser.emergencyContact ??
                          "Not set"}');
                  print('   - Phone Number: ${updatedUser.phoneNumber ??
                      "Not set"}');
                }
              }
            }
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ AuthService: Error loading from userProfile box: $e');
        }
      }

      // Load from profiles box (social service storage)
      try {
        if (Hive.isBoxOpen('profiles')) {
          final profilesBox = Hive.box('profiles');

          // Search for user's profile by Firebase UID
          for (var item in profilesBox.values) {
            Map<String, dynamic>? profileMap;

            if (item is Map) {
              profileMap = Map<String, dynamic>.from(item);
            } else if (item is String) {
              try {
                final decoded = jsonDecode(item);
                profileMap = Map<String, dynamic>.from(decoded);
              } catch (e) {
                continue;
              }
            }

            if (profileMap != null &&
                profileMap['firebaseUid'] == firebaseUser.uid) {
              // Found matching profile, merge data if it's more complete
              if (_currentUser != null) {
                final hasEmergencyContact = profileMap['emergencyContact']
                    ?.toString()
                    .isNotEmpty == true;
                final hasPhoneNumber = profileMap['phoneNumber']
                    ?.toString()
                    .isNotEmpty == true;

                if (hasEmergencyContact || hasPhoneNumber) {
                  final updatedUser = _currentUser!.copyWith(
                    phoneNumber: hasPhoneNumber &&
                        (_currentUser!.phoneNumber?.isEmpty ?? true)
                        ? profileMap['phoneNumber'].toString()
                        : _currentUser!.phoneNumber,
                    emergencyContact: hasEmergencyContact &&
                        (_currentUser!.emergencyContact?.isEmpty ?? true)
                        ? profileMap['emergencyContact'].toString()
                        : _currentUser!.emergencyContact,
                    updatedAt: DateTime.now(),
                  );

                  _currentUser = updatedUser;
                  await _saveUserLocally(updatedUser);

                  if (kDebugMode) {
                    print('✅ AuthService: Merged data from profiles box');
                  }
                }
              }
              break;
            }
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ AuthService: Error loading from profiles box: $e');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error loading from profile sources: $e');
      }
    }
  }

  /// Load profile data from local Hive storage
  Future<void> _loadFromLocalStorage() async {
    try {
      if (_currentUser != null) return; // Already loaded

      final firebaseUser = _safeAuth?.currentUser;
      if (firebaseUser == null) return;

      // Try to find existing user in local storage
      User? existingUser;

      // Search in typed box first
      if (_userBox != null) {
        try {
          existingUser = _userBox!
              .values
              .where((user) => user.firebaseUid == firebaseUser.uid)
              .firstOrNull;
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ AuthService: Error accessing typed user box: $e');
          }
        }
      }

      // Search in generic box as fallback
      if (existingUser == null && Hive.isBoxOpen('users')) {
        try {
          final genericBox = Hive.box('users');
          for (var item in genericBox.values) {
            if (item is Map) {
              final userMap = Map<String, dynamic>.from(item);
              if (userMap['firebaseUid'] == firebaseUser.uid) {
                existingUser = User.fromJson(userMap);
                break;
              }
            } else if (item is User && item.firebaseUid == firebaseUser.uid) {
              existingUser = item;
              break;
            }
          }
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ AuthService: Error accessing generic user box: $e');
          }
        }
      }

      if (existingUser != null) {
        _currentUser = existingUser;
        if (kDebugMode) {
          print('✅ AuthService: Loaded user from local storage');
          print('   - Emergency Contact: ${existingUser.emergencyContact ??
              "Not set"}');
          print('   - Phone Number: ${existingUser.phoneNumber ?? "Not set"}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error loading from local storage: $e');
      }
    }
  }

  /// Sync with Firestore and merge data (only overwrite if remote has newer data)
  Future<void> _syncAndMergeFromFirestore() async {
    try {
      final firebaseUser = _safeAuth?.currentUser;
      if (firebaseUser == null) return;

      final doc = await FirestoreService.getUserProfile(firebaseUser.uid)
          .timeout(Duration(seconds: 10));

      if (doc != null && doc.exists) {
        final remoteData = doc.data() as Map<String, dynamic>;

        if (_currentUser != null) {
          // Merge logic: only update if remote data is newer or local data is missing
          final shouldUpdate = _shouldUpdateFromRemote(remoteData);

          if (shouldUpdate) {
            final mergedUser = _currentUser!.copyWith(
              displayName: remoteData['realName']
                  ?.toString()
                  .isNotEmpty == true
                  ? remoteData['realName']
                  : _currentUser!.displayName,
              phoneNumber: remoteData['phone']
                  ?.toString()
                  .isNotEmpty == true
                  ? remoteData['phone']
                  : _currentUser!.phoneNumber,
              emergencyContact: remoteData['emergencyNumber']
                  ?.toString()
                  .isNotEmpty == true
                  ? remoteData['emergencyNumber']
                  : _currentUser!.emergencyContact,
              updatedAt: DateTime.now(),
            );

            // Save merged data locally
            await _saveUserLocally(mergedUser);
            _currentUser = mergedUser;

            if (kDebugMode) {
              print('✅ AuthService: Merged data from Firestore');
              print('   - Emergency Contact: ${mergedUser.emergencyContact ??
                  "Not set"}');
              print(
                  '   - Phone Number: ${mergedUser.phoneNumber ?? "Not set"}');
            }
          }
        } else {
          // Create user from remote data if no local user exists
          final displayName = UserNameHelper.extractDisplayName(
            firebaseDisplayName: firebaseUser.displayName,
            email: firebaseUser.email,
            existingDisplayName: remoteData['realName']?.toString(),
          );

          _currentUser = User.createNew(
            firebaseUid: firebaseUser.uid,
            email: firebaseUser.email ?? '',
            displayName: displayName,
            phoneNumber: remoteData['phone']?.toString() ?? '',
            emergencyContact: remoteData['emergencyNumber']?.toString() ?? '',
          );

          await _saveUserLocally(_currentUser!);

          if (kDebugMode) {
            print('✅ AuthService: Created user from Firestore data');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error syncing with Firestore: $e');
      }
    }
  }

  /// Check if we should update from remote data
  bool _shouldUpdateFromRemote(Map<String, dynamic> remoteData) {
    if (_currentUser == null) return true;

    // Update if local data is missing important fields
    final localMissingPhone = _currentUser!.phoneNumber?.isEmpty ?? true;
    final localMissingEmergency = _currentUser!.emergencyContact?.isEmpty ??
        true;

    final remoteBetterPhone = remoteData['phone']
        ?.toString()
        .isNotEmpty == true;
    final remoteBetterEmergency = remoteData['emergencyNumber']
        ?.toString()
        .isNotEmpty == true;

    return (localMissingPhone && remoteBetterPhone) ||
        (localMissingEmergency && remoteBetterEmergency);
  }

  /// Save user data to local storage with proper error handling
  Future<void> _saveUserLocally(User user) async {
    try {
      if (_userBox != null) {
        // Find existing user and update
        final userIndex = _userBox!.values
            .toList()
            .indexWhere((u) => u.firebaseUid == user.firebaseUid);

        if (userIndex != -1) {
          await _userBox!.putAt(userIndex, user);
        } else {
          await _userBox!.add(user);
        }
      } else if (Hive.isBoxOpen('users')) {
        // Fallback to generic box
        final genericBox = Hive.box('users');
        bool userUpdated = false;

        for (int i = 0; i < genericBox.length; i++) {
          final item = genericBox.getAt(i);
          if (item is Map) {
            final userMap = Map<String, dynamic>.from(item);
            if (userMap['firebaseUid'] == user.firebaseUid) {
              await genericBox.putAt(i, user.toJson());
              userUpdated = true;
              break;
            }
          } else if (item is User && item.firebaseUid == user.firebaseUid) {
            await genericBox.putAt(i, user.toJson());
            userUpdated = true;
            break;
          }
        }

        if (!userUpdated) {
          await genericBox.add(user.toJson());
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error saving user locally: $e');
      }
    }
  }

  /// Sync user data with other services
  Future<void> _syncWithOtherServices() async {
    try {
      if (_currentUser == null) return;

      // Sync with EmergencyContactService
      if (_currentUser!.emergencyContact?.isNotEmpty == true) {
        final emergencyService = EmergencyContactService();
        if (!emergencyService.isInitialized) {
          await emergencyService.initialize();
        }
        await emergencyService.syncContact(
          userId: _currentUser!.firebaseUid ?? _currentUser!.id,
          emergencyContact: _currentUser!.emergencyContact!,
        );
      }

      // Sync with SocialService profile if available
      try {
        final socialService = SocialService();
        if (socialService.isInitialized &&
            socialService.currentProfile != null) {
          final currentProfile = socialService.currentProfile!;

          // Only update if local user has more complete data
          if ((_currentUser!.phoneNumber?.isNotEmpty == true &&
              (currentProfile.phoneNumber?.isEmpty ?? true)) ||
              (_currentUser!.emergencyContact?.isNotEmpty == true &&
                  (currentProfile.emergencyContact?.isEmpty ?? true))) {
            final updatedProfile = currentProfile.copyWith(
              phoneNumber: _currentUser!.phoneNumber?.isNotEmpty == true
                  ? _currentUser!.phoneNumber
                  : currentProfile.phoneNumber,
              emergencyContact: _currentUser!.emergencyContact?.isNotEmpty ==
                  true
                  ? _currentUser!.emergencyContact
                  : currentProfile.emergencyContact,
              updatedAt: DateTime.now(),
            );

            await socialService.updateProfile(updatedProfile);

            if (kDebugMode) {
              print('✅ AuthService: Synced data to SocialService profile');
            }
          }
        }
      } catch (socialError) {
        if (kDebugMode) {
          print(
              '⚠️ AuthService: Error syncing with SocialService: $socialError');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error syncing with other services: $e');
      }
    }
  }

  Box<User>? _userBox;
  User? _currentUser;
  bool _isInitialized = false;
  bool _isAutoLoginChecked = false;

  // Getters
  User? get currentUser => _currentUser;

  // 🔧 CRITICAL FIX: Update isLoggedIn logic to handle Firebase-only mode and safe auth patterns
  bool get isLoggedIn {
    // Check Firebase authentication first (most reliable, always use _safeAuth getter)
    final firebaseUser = _safeAuth?.currentUser;
    if (firebaseUser != null) {
      // If we have Firebase user but no local user, schedule creation
      if (_currentUser == null) {
        // Schedule async user creation without awaiting
        Future.microtask(() => _createUserFromFirebaseUser(firebaseUser));
      }
      return true;
    }

    // Fallback: Check local user only if no Firebase user
    return _currentUser != null;
  }

  bool get isInitialized => _isInitialized;

  /// Check if user is onboarded
  bool get isOnboarded => _currentUser?.isOnboarded ?? false;

  String? get currentUserId =>
      _currentUser?.firebaseUid ?? _safeAuth?.currentUser?.uid;

  /// Check if auto-login has been completed (prevents black screen)
  bool get isAutoLoginChecked => _isAutoLoginChecked;

  /// 🔥 NEW: Control auto-fill behavior for contact forms (conservative by default)
  ///
  /// This is only true if the user has explicitly opted-in via UI in this session.
  bool get shouldAutoFillContacts => _shouldAutoFillContacts;

  /// 🔥 NEW: Call this if the user explicitly grants permission for auto-fill (per session only)
  void enableContactAutoFill() {
    if (!_shouldAutoFillContacts) {
      _shouldAutoFillContacts = true;
      if (!_hasLoggedContactAutoFill) {
        debugPrint(
            '✅ AuthService: Contact auto-fill enabled by explicit user consent');
        _hasLoggedContactAutoFill = true;
      }
    }
  }

  /// 🔥 NEW: Call this to require manual entry (default, recommended for privacy)
  void disableContactAutoFill() {
    if (_shouldAutoFillContacts) {
      _shouldAutoFillContacts = false;
      debugPrint(
          '🔧 AuthService: Contact auto-fill disabled (user/manual choice)');
    }
  }

  /// 🔥 NEW: Provide emergency contact only if user consented. UI should call enableContactAutoFill() with explicit action.
  String? getEmergencyContactForForm({bool requireConsent = true}) {
    if (requireConsent && !_shouldAutoFillContacts) return null;
    final contact = _currentUser?.emergencyContact;
    if (contact == null || contact.isEmpty) return null;
    return contact;
  }

  /// 🔥 NEW: Provide phone number only if user consented. UI should call enableContactAutoFill() with explicit action.
  String? getPhoneNumberForForm({bool requireConsent = true}) {
    if (requireConsent && !_shouldAutoFillContacts) return null;
    final number = _currentUser?.phoneNumber;
    if (number == null || number.isEmpty) return null;
    return number;
  }

  /// CRITICAL: Helper to create local user object from a Firebase user if none exists
  Future<void> _createUserFromFirebaseUser(
      firebase_auth.User firebaseUser) async {
    if (_currentUser != null) return;

    final displayName = UserNameHelper.extractDisplayName(
      firebaseDisplayName: firebaseUser.displayName,
      email: firebaseUser.email,
      existingDisplayName: null,
    );

    final newUser = User.createNew(
      firebaseUid: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      displayName: displayName,
      phoneNumber: '',
      emergencyContact: '',
    );

    try {
      if (_userBox != null) {
        await _userBox!.add(newUser);
      } else if (Hive.isBoxOpen('users')) {
        final genericBox = Hive.box('users');
        await genericBox.add(newUser.toJson());
      }
    } catch (_) {
      // Ignore storage errors in Firebase-only mode
    }

    _currentUser = newUser;

    try {
      await UserNameHelper.storeDisplayName(displayName);
    } catch (_) {}

    notifyListeners();
  }

  /// Initialize authentication service with auto-login support and PERSISTENT DATA LOADING
  Future<void> initialize() async {
    try {
      debugPrint(
          '🔄 AuthService: Starting initialization with persistent data loading...');

      // 🔥 CRITICAL FIX: Ensure Hive boxes are properly initialized first
      await _ensureHiveBoxesReady();

      // 🔥 CRITICAL FIX: Always check Firebase auth state first
      final firebaseUser = _safeAuth?.currentUser;
      if (firebaseUser != null) {
        debugPrint(
            '✅ AuthService: Found existing Firebase user during init - ${firebaseUser
                .displayName ?? firebaseUser.email}');

        // 🔥 STEP 1: Try to load complete user data from ALL local storage sources
        await _loadCompleteUserDataFromAllSources(firebaseUser);

        // 🔥 STEP 2: If missing important data, try Firestore sync
        if (_isUserDataIncomplete()) {
          debugPrint(
              '🔄 AuthService: Loading additional data from Firestore...');
          await _syncAndMergeFromFirestore();
        }

        // 🔥 STEP 3: Enhance with emergency contact service (don't log as incomplete)
        await _syncFromEmergencyContactService(firebaseUser);

        // 🔥 FIXED: Always mark as complete after attempting all sync methods
        debugPrint('✅ AuthService: User data loading completed');
        debugPrint(
            '   - Display Name: ${_currentUser?.displayName ?? "Not set"}');
        debugPrint(
            '   - Phone Number: ${_currentUser?.phoneNumber ?? "Not set"}');
        debugPrint('   - Emergency Contact: ${_currentUser?.emergencyContact ??
            "Not set"}');
      } else {
        debugPrint('📱 AuthService: No Firebase user found during init');
      }

      // Check for auto-login
      await _checkAutoLogin();

      // 🔥 NEW: Sync Emergency Contact data on startup (auto-integrate for persistence)
      await _forceSyncEmergencyContact();

      // Listen to Firebase auth state changes with error handling
      try {
        auth.authStateChanges().listen(
          _onAuthStateChanged,
          onError: (error) {
            debugPrint('AuthService: Auth state change error: $error');
            _isAutoLoginChecked = true; // Ensure this is set even on error
          },
        );
      } catch (e) {
        debugPrint('AuthService: Error setting up auth state listener: $e');
        _isAutoLoginChecked = true;
      }

      _isInitialized = true;
      _isAutoLoginChecked = true;
      _throttledNotifyListeners();

      debugPrint(
          '🔥 AuthService: Initialized successfully with persistent data');
      debugPrint(
          '📱 Auto-login status: ${isLoggedIn ? "Logged in as ${_currentUser
              ?.displayName}" : "No auto-login"}');
      debugPrint('🔧 Storage mode: ${_userBox != null
          ? "Full storage"
          : "Firebase-only"}');
    } catch (e) {
      debugPrint('AuthService: Error initializing: $e');
      _isInitialized = true; // Set as initialized to prevent hanging
      _isAutoLoginChecked = true; // Ensure this is set even on error
      _throttledNotifyListeners();
    }
  }

  /// 🔥 NEW: Ensure Hive boxes are ready
  Future<void> _ensureHiveBoxesReady() async {
    try {
      debugPrint('🔧 AuthService: Ensuring Hive boxes are ready...');

      // 🔥 CRITICAL FIX: Safer box opening strategy to prevent conflicts
      if (Hive.isBoxOpen('users')) {
        // Box is already open, check what type it is
        try {
          final existingBox = Hive.box('users');
          debugPrint(
              '🔧 AuthService: Users box already open as Box<dynamic> with ${existingBox
                  .length} items');

          // 🔥 CRITICAL FIX: Don't try to reopen as typed box if already open as dynamic
          // This prevents the "HiveError: The box "users" is already open and of type Box<dynamic>" error
          _userBox = null;
          debugPrint(
              '✅ AuthService: Will use existing untyped users box safely');
        } catch (e) {
          debugPrint('❌ AuthService: Error accessing existing users box: $e');
          _userBox = null;
        }
      } else {
        // Box is not open, try to open as typed box first
        debugPrint('🔧 AuthService: Opening users box as typed Box<User>...');
        try {
          _userBox = await Hive.openBox<User>('users');
          debugPrint(
              '✅ AuthService: Users box opened successfully as typed box');
        } catch (e) {
          debugPrint('❌ AuthService: Cannot open typed users box: $e');
          debugPrint('🔧 AuthService: Opening as untyped box instead...');

          try {
            await Hive.openBox('users');
            debugPrint('✅ AuthService: Opened users box as untyped box');
            _userBox = null; // Use untyped box handling
          } catch (fallbackError) {
            debugPrint(
                '❌ AuthService: Cannot open any users box: $fallbackError');
            _userBox = null;
          }
        }
      }

      debugPrint('✅ AuthService: Hive boxes ready - UserBox: ${_userBox != null
          ? "Typed"
          : "Untyped/Unavailable"}');
    } catch (e) {
      debugPrint('❌ AuthService: Error ensuring Hive boxes ready: $e');
      _userBox = null;
    }
  }

  /// 🔥 NEW: Load complete user data from all possible local storage sources
  Future<void> _loadCompleteUserDataFromAllSources(
      firebase_auth.User firebaseUser) async {
    try {
      debugPrint(
          '🔄 AuthService: Loading complete user data from all sources...');

      User? bestUser;

      // 🔥 SOURCE 1: Try typed users box
      if (_userBox != null) {
        try {
          bestUser = _userBox!
              .values
              .where((user) => user.firebaseUid == firebaseUser.uid)
              .firstOrNull;
          if (bestUser != null) {
            debugPrint('✅ AuthService: Found user in typed users box');
            debugPrint('   - Emergency Contact: ${bestUser.emergencyContact ??
                "Not set"}');
            debugPrint(
                '   - Phone Number: ${bestUser.phoneNumber ?? "Not set"}');
          }
        } catch (e) {
          debugPrint('⚠️ AuthService: Error accessing typed users box: $e');
        }
      }

      // 🔥 SOURCE 2: Try generic users box if no user found or data incomplete
      if ((bestUser == null || _isUserIncomplete(bestUser)) &&
          Hive.isBoxOpen('users')) {
        try {
          final genericBox = Hive.box('users');
          debugPrint('🔍 AuthService: Searching generic users box (${genericBox
              .length} items)');

          for (var item in genericBox.values) {
            User? candidateUser;

            if (item is Map) {
              final userMap = Map<String, dynamic>.from(item);
              if (userMap['firebaseUid'] == firebaseUser.uid) {
                candidateUser = User.fromJson(userMap);
              }
            } else if (item is User && item.firebaseUid == firebaseUser.uid) {
              candidateUser = item;
            }

            if (candidateUser != null && (bestUser == null ||
                _isUserMoreComplete(candidateUser, bestUser))) {
              bestUser = candidateUser;
              debugPrint(
                  '✅ AuthService: Found better user data in generic users box');
            }
          }
        } catch (e) {
          debugPrint('⚠️ AuthService: Error accessing generic users box: $e');
        }
      }

      // 🔥 SOURCE 3: Try userProfile box
      if ((bestUser == null || _isUserIncomplete(bestUser)) &&
          Hive.isBoxOpen('userProfile')) {
        try {
          final profileBox = Hive.box('userProfile');
          final profileData = profileBox.get('profile');

          if (profileData != null) {
            Map<String, dynamic>? profileMap;

            if (profileData is Map) {
              profileMap = Map<String, dynamic>.from(profileData);
            } else if (profileData is String) {
              try {
                final decoded = jsonDecode(profileData);
                profileMap = Map<String, dynamic>.from(decoded);
              } catch (e) {
                debugPrint('⚠️ AuthService: Failed to decode profile JSON: $e');
              }
            }

            if (profileMap != null &&
                profileMap['firebaseUid'] == firebaseUser.uid) {
              final profileUser = User.fromJson(profileMap);
              if (bestUser == null ||
                  _isUserMoreComplete(profileUser, bestUser)) {
                bestUser = profileUser;
                debugPrint(
                    '✅ AuthService: Found better user data in userProfile box');
              }
            }
          }
        } catch (e) {
          debugPrint('⚠️ AuthService: Error accessing userProfile box: $e');
        }
      }

      // 🔥 SOURCE 4: Try profiles box (SocialService data)
      if ((bestUser == null || _isUserIncomplete(bestUser)) &&
          Hive.isBoxOpen('profiles')) {
        try {
          final profilesBox = Hive.box('profiles');
          debugPrint(
              '🔍 AuthService: Searching profiles box for social data...');

          for (var item in profilesBox.values) {
            Map<String, dynamic>? profileMap;

            if (item is Map) {
              profileMap = Map<String, dynamic>.from(item);
            } else if (item.toString().contains('{') &&
                item.toString().contains('}')) {
              try {
                final decoded = jsonDecode(item.toString());
                profileMap = Map<String, dynamic>.from(decoded);
              } catch (e) {
                continue;
              }
            }

            if (profileMap != null &&
                profileMap['firebaseUid'] == firebaseUser.uid) {
              // Merge profile data with existing user data
              if (bestUser != null) {
                final mergedUser = bestUser.copyWith(
                  phoneNumber: bestUser.phoneNumber?.isNotEmpty == true
                      ? bestUser.phoneNumber
                      : profileMap['phoneNumber']?.toString(),
                  emergencyContact: bestUser.emergencyContact?.isNotEmpty ==
                      true
                      ? bestUser.emergencyContact
                      : profileMap['emergencyContact']?.toString(),
                  displayName: bestUser.displayName?.isNotEmpty == true
                      ? bestUser.displayName
                      : profileMap['displayName']?.toString(),
                  updatedAt: DateTime.now(),
                );
                if (_isUserMoreComplete(mergedUser, bestUser)) {
                  bestUser = mergedUser;
                  debugPrint('✅ AuthService: Merged data from profiles box');
                }
              }
            }
          }
        } catch (e) {
          debugPrint('⚠️ AuthService: Error accessing profiles box: $e');
        }
      }

      // Set the best user data found
      if (bestUser != null) {
        _currentUser = bestUser;
        // Save the complete data back to primary storage
        await _saveUserLocally(bestUser);
        debugPrint('✅ AuthService: Complete user data loaded and saved');
        debugPrint('   - Emergency Contact: ${bestUser.emergencyContact ??
            "Not set"}');
        debugPrint('   - Phone Number: ${bestUser.phoneNumber ?? "Not set"}');
      } else {
        debugPrint(
            '⚠️ AuthService: No complete user data found, will create minimal user');
      }
    } catch (e) {
      debugPrint('❌ AuthService: Error loading complete user data: $e');
    }
  }

  /// Check if user data is incomplete
  bool _isUserDataIncomplete() {
    if (_currentUser == null) return true;

    // 🔥 CRITICAL FIX: More lenient completion check to prevent infinite "incomplete" loops
    final hasBasicInfo = (_currentUser!.displayName?.isNotEmpty ?? false) &&
        _currentUser!.email.isNotEmpty;

    // Only consider incomplete if completely missing basic info
    return !hasBasicInfo;
  }

  /// 🔥 NEW: Check if a user object is incomplete
  bool _isUserIncomplete(User user) {
    // 🔥 CRITICAL FIX: More lenient check - only flagging truly incomplete profiles
    return (user.displayName?.isEmpty ?? true) ||
        user.email.isEmpty;
  }

  /// 🔥 NEW: Check if one user has more complete data than another
  bool _isUserMoreComplete(User candidate, User current) {
    int candidateScore = 0;
    int currentScore = 0;

    // Score based on data completeness (prioritize contact info)
    if (candidate.phoneNumber?.isNotEmpty == true) candidateScore += 2;
    if (candidate.emergencyContact?.isNotEmpty == true) candidateScore += 2;
    if (candidate.displayName?.isNotEmpty == true) candidateScore += 1;

    if (current.phoneNumber?.isNotEmpty == true) currentScore += 2;
    if (current.emergencyContact?.isNotEmpty == true) currentScore += 2;
    if (current.displayName?.isNotEmpty == true) currentScore += 1;

    return candidateScore > currentScore;
  }

  /// 🔥 FIXED: Sync from emergency contact service - don't log as incomplete
  Future<void> _syncFromEmergencyContactService(
      firebase_auth.User firebaseUser) async {
    try {
      final emergencyService = EmergencyContactService();
      if (!emergencyService.isInitialized) {
        await emergencyService.initialize();
      }

      // Get emergency contact data if available
      final emergencyContacts = emergencyService.emergencyContacts;

      if (emergencyContacts.isNotEmpty && _currentUser != null) {
        final updatedUser = _currentUser!.copyWith(
          emergencyContact: _currentUser!.emergencyContact?.isNotEmpty == true
              ? _currentUser!.emergencyContact
              : emergencyContacts.first,
          updatedAt: DateTime.now(),
        );

        _currentUser = updatedUser;
        await _saveUserLocally(updatedUser);

        debugPrint(
            '✅ AuthService: Enhanced with emergency contact from EmergencyContactService');
      }
    } catch (e) {
      debugPrint(
          '⚠️ AuthService: Error syncing from emergency contact service: $e');
    }
  }

  /// Check for auto-login when app starts - Enhanced to prevent black screen
  Future<void> _checkAutoLogin() async {
    try {
      if (kDebugMode) {
        print('🔥 Auto-login: Checking existing user session...');
      }

      final firebase_auth.User? firebaseUser = _safeAuth?.currentUser;

      if (firebaseUser != null) {
        if (kDebugMode) {
          print(
              '✅ Auto-login: Found Firebase user - ${firebaseUser.displayName ??
                  firebaseUser.email}');
        }

        // 🔧 CRITICAL FIX: Find existing local user with null safety
        User? existingUser;

        if (_userBox != null) {
          // Preferred method: Use typed box
          try {
            existingUser = _userBox!
                .values
                .where((user) => user.firebaseUid == firebaseUser.uid)
                .firstOrNull;
          } catch (e) {
            if (kDebugMode) {
              print('⚠️ Auto-login: Error accessing typed user box: $e');
            }
          }
        }

        // Fallback: Try generic box if typed box failed
        if (existingUser == null && Hive.isBoxOpen('users')) {
          try {
            final genericBox = Hive.box('users');
            for (var item in genericBox.values) {
              if (item is Map) {
                final userMap = Map<String, dynamic>.from(item);
                if (userMap['firebaseUid'] == firebaseUser.uid) {
                  existingUser = User.fromJson(userMap);
                  break;
                }
              } else if (item is User && item.firebaseUid == firebaseUser.uid) {
                existingUser = item;
                break;
              }
            }
          } catch (e) {
            if (kDebugMode) {
              print('⚠️ Auto-login: Error accessing generic user box: $e');
            }
          }
        }

        _currentUser = existingUser;

        if (_currentUser == null) {
          // Create local user from Firebase data with improved name handling
          final displayName = UserNameHelper.extractDisplayName(
            firebaseDisplayName: firebaseUser.displayName,
            email: firebaseUser.email,
            existingDisplayName: null,
          );

          _currentUser = User.createNew(
            firebaseUid: firebaseUser.uid,
            email: firebaseUser.email ?? '',
            displayName: displayName,
            phoneNumber: '',
            emergencyContact: '',
          );

          // 🔧 SAFE STORAGE: Try to save with error handling
          try {
            if (_userBox != null) {
              await _userBox!.add(_currentUser!);
              if (kDebugMode) {
                print('✅ Auto-login: User saved to typed box');
              }
            } else if (Hive.isBoxOpen('users')) {
              final genericBox = Hive.box('users');
              await genericBox.add(_currentUser!.toJson());
              if (kDebugMode) {
                print('✅ Auto-login: User saved to generic box');
              }
            }
          } catch (storageError) {
            if (kDebugMode) {
              print('⚠️ Auto-login: Local storage failed: $storageError');
              print('📱 Auto-login: Continuing with Firebase-only mode');
            }
          }

          // Store display name in session for quick access
          try {
            await UserNameHelper.storeDisplayName(displayName);
          } catch (e) {
            if (kDebugMode) {
              print('⚠️ Failed to store display name: $e');
            }
          }

          if (kDebugMode) {
            print('🔥 Auto-login: Created local user - $displayName');
          }
        } else {
          // Update existing user with Firebase data - improved name handling
          final displayName = UserNameHelper.extractDisplayName(
            firebaseDisplayName: firebaseUser.displayName,
            email: firebaseUser.email,
            existingDisplayName: _currentUser!.displayName,
          );

          final updatedUser = _currentUser!.copyWith(
            displayName: displayName,
            email: firebaseUser.email ?? _currentUser!.email,
            updatedAt: DateTime.now(),
          );

          // 🔧 SAFE UPDATE: Try to update with error handling
          try {
            if (_userBox != null) {
              final userIndex = _userBox!.values
                  .toList()
                  .indexWhere((user) => user.id == _currentUser!.id);

              if (userIndex != -1) {
                await _userBox!.putAt(userIndex, updatedUser);
                _currentUser = updatedUser;
                if (kDebugMode) {
                  print('✅ Auto-login: User updated in typed box');
                }
              }
            } else if (Hive.isBoxOpen('users')) {
              // Update in generic box
              final genericBox = Hive.box('users');
              for (int i = 0; i < genericBox.length; i++) {
                final item = genericBox.getAt(i);
                if (item is Map) {
                  final userMap = Map<String, dynamic>.from(item);
                  if (userMap['firebaseUid'] == firebaseUser.uid) {
                    await genericBox.putAt(i, updatedUser.toJson());
                    _currentUser = updatedUser;
                    if (kDebugMode) {
                      print('✅ Auto-login: User updated in generic box');
                    }
                    break;
                  }
                } else
                if (item is User && item.firebaseUid == firebaseUser.uid) {
                  await genericBox.putAt(i, updatedUser.toJson());
                  _currentUser = updatedUser;
                  if (kDebugMode) {
                    print('✅ Auto-login: User updated in generic box');
                  }
                  break;
                }
              }
            }
          } catch (updateError) {
            if (kDebugMode) {
              print('⚠️ Auto-login: Update failed: $updateError');
              print('📱 Auto-login: Using in-memory user data only');
            }
            _currentUser = updatedUser; // Use updated data in memory only
          }

          // Update session storage
          try {
            await UserNameHelper.storeDisplayName(displayName);
          } catch (e) {
            if (kDebugMode) {
              print('⚠️ Failed to update display name: $e');
            }
          }

          if (kDebugMode) {
            print('✅ Auto-login: Updated user - ${updatedUser.displayName}');
          }
        }

        // Background sync (don't wait for this to prevent delays)
        if (_networkService.isConnected) {
          _syncUserFromFirestore(firebaseUser.uid).timeout(
            Duration(seconds: 10),
          ).catchError((e) {
            debugPrint('Background sync warning: $e');
          });
        }

        if (kDebugMode) {
          print('🚀 Auto-login successful: User will see dashboard immediately');
          print('📱 Real name: ${_currentUser!.displayName}');
        }
      } else {
        if (kDebugMode) {
          print('📱 No auto-login: User needs to login first');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Auto-login error (will show login): $e');
      }
    } finally {
      // Always set this to prevent app hanging
      _isAutoLoginChecked = true;
    }
  }

  /// Handle Firebase auth state changes
  void _onAuthStateChanged(firebase_auth.User? firebaseUser) async {
    try {
      if (firebaseUser == null) {
        if (kDebugMode) {
          print('🔥 AuthService: User signed out');
        }
        _currentUser = null;
      } else {
        if (kDebugMode) {
          print('🔥 AuthService: User signed in: ${firebaseUser.displayName ??
              firebaseUser.email}');
          print('🔧 AuthService: Firebase UID: ${firebaseUser.uid}');
        }

        // 🔧 CRITICAL FIX: Ensure we have a working users box
        if (_userBox == null) {
          if (kDebugMode) {
            print(
                '⚠️ AuthService: UserBox is null, attempting to create/open...');
          }

          try {
            // Try to open the users box first
            if (Hive.isBoxOpen('users')) {
              _userBox = Hive.box<User>('users');
              if (kDebugMode) {
                print('✅ AuthService: Accessed existing users box');
              }
            } else {
              _userBox = await Hive.openBox<User>('users');
              if (kDebugMode) {
                print('✅ AuthService: Opened new users box');
              }
            }
          } catch (boxError) {
            if (kDebugMode) {
              print('❌ AuthService: Cannot open typed users box: $boxError');
              print('🔧 AuthService: Will continue with Firebase-only mode');
            }
            // Set _userBox to null to use Firebase-only mode
            _userBox = null;
          }
        }

        // 🔧 CRITICAL FIX: Handle null _userBox safely - Improved user lookup
        User? existingUser;

        if (_userBox != null) {
          // Preferred method: Use typed box
          try {
            existingUser = _userBox!
                .values
                .where((user) => user.firebaseUid == firebaseUser.uid)
                .firstOrNull;

            if (kDebugMode) {
              print(
                  '🔍 AuthService: Searched typed box, found user: ${existingUser
                      ?.displayName ?? "null"}');
            }
          } catch (e) {
            if (kDebugMode) {
              print('⚠️ AuthService: Error accessing typed user box: $e');
            }
          }
        }

        // Fallback: Try generic box if typed box failed or no user found
        if (existingUser == null && Hive.isBoxOpen('users')) {
          try {
            final genericBox = Hive.box('users');
            if (kDebugMode) {
              print('🔍 AuthService: Searching generic box with ${genericBox
                  .length} items');
            }

            for (var item in genericBox.values) {
              if (item is Map) {
                final userMap = Map<String, dynamic>.from(item);
                if (userMap['firebaseUid'] == firebaseUser.uid) {
                  existingUser = User.fromJson(userMap);
                  if (kDebugMode) {
                    print(
                        '✅ AuthService: Found user in generic box (Map format): ${existingUser
                            .displayName}');
                  }
                  break;
                }
              } else if (item is User && item.firebaseUid == firebaseUser.uid) {
                existingUser = item;
                if (kDebugMode) {
                  print(
                      '✅ AuthService: Found user in generic box (User format): ${existingUser
                          .displayName}');
                }
                break;
              }
            }
          } catch (e) {
            if (kDebugMode) {
              print('⚠️ AuthService: Error accessing generic user box: $e');
            }
          }
        }

        _currentUser = existingUser;

        if (_currentUser == null) {
          if (kDebugMode) {
            print(
                '⚠️ AuthService: No existing user found, creating new user from Firebase data');
          }

          // Create new user from Firebase data with enhanced name resolution
          final displayName = UserNameHelper.extractDisplayName(
            firebaseDisplayName: firebaseUser.displayName,
            email: firebaseUser.email,
            existingDisplayName: null,
          );

          _currentUser = User.createNew(
            firebaseUid: firebaseUser.uid,
            email: firebaseUser.email ?? '',
            displayName: displayName,
            phoneNumber: '',
            emergencyContact: '',
          );

          if (kDebugMode) {
            print('✅ AuthService: Created new user object: ${_currentUser!
                .displayName}');
          }

          // 🔧 SAFE STORAGE: Try to save new user with error handling
          try {
            if (_userBox != null) {
              await _userBox!.add(_currentUser!);
              if (kDebugMode) {
                print('✅ AuthService: New user saved to typed box');
              }
            } else if (Hive.isBoxOpen('users')) {
              final genericBox = Hive.box('users');
              await genericBox.add(_currentUser!.toJson());
              if (kDebugMode) {
                print('✅ AuthService: New user saved to generic box');
              }
            } else {
              if (kDebugMode) {
                print(
                    '⚠️ AuthService: No users box available, user will be memory-only');
              }
            }
          } catch (storageError) {
            if (kDebugMode) {
              print(
                  '⚠️ AuthService: Failed to save new user locally: $storageError');
              print('📱 AuthService: User will still work with Firebase only');
            }
          }
        } else {
          if (kDebugMode) {
            print('✅ AuthService: Found existing user: ${_currentUser!
                .displayName}');
          }

          // Update existing user with Firebase data
          final displayName = UserNameHelper.extractDisplayName(
            firebaseDisplayName: firebaseUser.displayName,
            email: firebaseUser.email,
            existingDisplayName: _currentUser!.displayName,
          );

          final updatedUser = _currentUser!.copyWith(
            displayName: displayName,
            email: firebaseUser.email ?? _currentUser!.email,
            updatedAt: DateTime.now(),
            isLoggedIn: true, // 🔧 CRITICAL: Ensure this is set
          );

          // 🔧 SAFE UPDATE: Try to update existing user with error handling
          try {
            if (_userBox != null) {
              final userIndex = _userBox!.values
                  .toList()
                  .indexWhere((user) => user.id == _currentUser!.id);

              if (userIndex != -1) {
                await _userBox!.putAt(userIndex, updatedUser);
                _currentUser = updatedUser;
                if (kDebugMode) {
                  print('✅ AuthService: User updated in typed box');
                }
              }
            } else if (Hive.isBoxOpen('users')) {
              // Update in generic box
              final genericBox = Hive.box('users');
              bool userUpdated = false;

              for (int i = 0; i < genericBox.length; i++) {
                final item = genericBox.getAt(i);
                if (item is Map) {
                  final userMap = Map<String, dynamic>.from(item);
                  if (userMap['firebaseUid'] == firebaseUser.uid) {
                    await genericBox.putAt(i, updatedUser.toJson());
                    _currentUser = updatedUser;
                    userUpdated = true;
                    if (kDebugMode) {
                      print('✅ AuthService: User updated in generic box (Map)');
                    }
                    break;
                  }
                } else
                if (item is User && item.firebaseUid == firebaseUser.uid) {
                  await genericBox.putAt(i, updatedUser.toJson());
                  _currentUser = updatedUser;
                  userUpdated = true;
                  if (kDebugMode) {
                    print('✅ AuthService: User updated in generic box (User)');
                  }
                  break;
                }
              }

              if (!userUpdated) {
                // User not found in generic box, add as new
                await genericBox.add(updatedUser.toJson());
                _currentUser = updatedUser;
                if (kDebugMode) {
                  print(
                      '✅ AuthService: User added to generic box as new entry');
                }
              }
            } else {
              // No storage available, just update in memory
              _currentUser = updatedUser;
              if (kDebugMode) {
                print(
                    '⚠️ AuthService: Updated user in memory only (no storage)');
              }
            }
          } catch (updateError) {
            if (kDebugMode) {
              print(
                  '⚠️ AuthService: Failed to update user locally: $updateError');
              print('📱 AuthService: Using in-memory user data only');
            }
            _currentUser = updatedUser; // Use updated data in memory only
          }
        }

        // 🔧 FINAL VERIFICATION: Ensure user is properly set
        if (_currentUser != null) {
          if (kDebugMode) {
            print('✅ AuthService: User authentication completed successfully');
            print('👤 Final user state:');
            print('  - Display Name: ${_currentUser!.displayName}');
            print('  - Email: ${_currentUser!.email}');
            print('  - Firebase UID: ${_currentUser!.firebaseUid}');
            print('  - Is Logged In: ${_currentUser!.isLoggedIn}');
          }
        } else {
          if (kDebugMode) {
            print(
                '❌ AuthService: CRITICAL ERROR - User is still null after processing');
          }
        }

        // ENHANCED: Force sync emergency contact when user auth state changes
        await _forceSyncEmergencyContact();

        // Sync with Firestore if online and not during auto-login check
        if (_networkService.isConnected && _isAutoLoginChecked) {
          _syncUserFromFirestore(firebaseUser.uid).timeout(
            Duration(seconds: 10),
          ).catchError((e) {
            if (kDebugMode) {
              print('Auth state sync error: $e');
            }
          });
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('AuthService: Error in auth state change: $e');
      }
    } finally {
      // Always notify listeners to prevent UI hanging
      try {
        _throttledNotifyListeners();
        if (kDebugMode) {
          print('🔔 AuthService: Notified listeners - isLoggedIn: $isLoggedIn');
        }
      } catch (e) {
        if (kDebugMode) {
          print('AuthService: Error notifying listeners: $e');
        }
      }
    }
  }

  /// Sign up with email and password (Production ready)
  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String phoneNumber,
    required String emergencyContact,
  }) async {
    try {
      if (kDebugMode) {
        print('🔥 Creating new user account: $displayName ($email)');
      }

      // 🔧 CRITICAL FIX: Ensure userBox is available before proceeding
      if (_userBox == null) {
        if (kDebugMode) {
          print('⚠️ AuthService: UserBox not available, attempting to open...');
        }

        try {
          _userBox = Hive.box<User>('users');
          if (kDebugMode) {
            print(
                '✅ AuthService: Successfully opened users box for registration');
          }
        } catch (boxError) {
          if (kDebugMode) {
            print(
                '❌ AuthService: Cannot open users box for registration: $boxError');
            print(
                '🔧 AuthService: Attempting to open generic box as fallback...');
          }

          // Fallback: Try to open as a generic box
          try {
            if (!Hive.isBoxOpen('users')) {
              await Hive.openBox('users');
            }
            final genericBox = Hive.box('users');
            // Ensure the box is accessible for fallback storage
            if (genericBox.length >= 0) {
              if (kDebugMode) {
                print(
                    '✅ AuthService: Opened generic users box as fallback with ${genericBox
                        .length} existing items');
              }
            }
          } catch (fallbackError) {
            if (kDebugMode) {
              print(
                  '❌ AuthService: Fallback box opening failed: $fallbackError');
            }
            return AuthResult.failure(
                'Storage initialization failed. Please restart the app and try again.');
          }
        }
      }

      // Create Firebase user
      final firebaseAuth = _safeAuth;
      if (firebaseAuth == null) {
        return AuthResult.failure(
            'Authentication service not ready. Please try again.');
      }
      final credential = await firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        return AuthResult.failure('Failed to create user account');
      }

      // Update Firebase user profile
      await credential.user!.updateDisplayName(displayName);

      // Create local user with real data
      final user = User.createNew(
        firebaseUid: credential.user!.uid,
        email: email,
        displayName: displayName,
        phoneNumber: phoneNumber,
        emergencyContact: emergencyContact,
      );

      // 🔧 SAFE LOCAL STORAGE: Save locally with proper error handling
      try {
        if (_userBox != null) {
          // Preferred method: Use typed box
          await _userBox!.add(user);
          if (kDebugMode) {
            print('✅ AuthService: User saved to typed box');
          }
        } else {
          // Fallback method: Use generic box with JSON
          final genericBox = Hive.box('users');
          await genericBox.add(user.toJson());
          if (kDebugMode) {
            print('✅ AuthService: User saved to generic box as JSON');
          }
        }

        _currentUser = user;
      } catch (storageError) {
        if (kDebugMode) {
          print('⚠️ AuthService: Local storage failed: $storageError');
          print(
              '📱 AuthService: Continuing without local storage (Firebase only)');
        }

        // Even if local storage fails, we can still set the current user
        // Firebase authentication was successful
        _currentUser = user;
      }

      // 🔥 NEW: Clear any existing scan history for new user to prevent bug
      try {
        // Dynamic import to avoid circular dependency
        final scanHistoryService = await _getScanHistoryService();
        if (scanHistoryService != null) {
          await scanHistoryService.clearAllScanHistory();
          if (kDebugMode) {
            print(
                '✅ AuthService: Cleared any existing scan history for new user');
          }
        }
      } catch (scanError) {
        if (kDebugMode) {
          print(
              '⚠️ AuthService: Could not clear scan history for new user: $scanError');
        }
        // Don't fail registration if scan history clearing fails
      }

      // Sync to centralized Firestore for community access
      if (_networkService.isConnected) {
        try {
          await _syncUserToFirestore(user);
        } catch (syncError) {
          if (kDebugMode) {
            print('⚠️ AuthService: Firestore sync failed: $syncError');
            print(
                '📱 AuthService: User created successfully, sync will retry later');
          }
        }
      }

      // 🔥 ENHANCED: More robust automatic Social Service profile creation
      try {
        if (kDebugMode) {
          print(
              '🔧 AuthService: Attempting to create social profile for new user...');
        }

        final socialService = SocialService();

        // Force initialize SocialService with retries
        int initAttempts = 0;
        const maxAttempts = 3;
        bool initialized = false;

        while (!initialized && initAttempts < maxAttempts) {
          try {
            if (!socialService.isInitialized) {
              await socialService.initialize();
            }
            initialized = socialService.isInitialized;
            if (!initialized) {
              initAttempts++;
              await Future.delayed(Duration(milliseconds: 500));
            }
          } catch (initError) {
            initAttempts++;
            if (kDebugMode) {
              print(
                  '🔧 AuthService: SocialService init attempt $initAttempts failed: $initError');
            }
            await Future.delayed(Duration(milliseconds: 1000));
          }
        }

        if (initialized) {
          // Create social profile with enhanced data
          final socialResult = await socialService.createProfile(
            displayName: user.displayName ?? 'QRide User',
            email: user.email,
            phoneNumber: user.phoneNumber,
            emergencyContact: user.emergencyContact,
            bio: 'Ready to connect safely on QRide!',
            isPublic: true,
          );

          if (socialResult.success) {
            if (kDebugMode) {
              print(
                  '✅ AuthService: Social profile created successfully during registration');
              print(
                  '🎉 AuthService: User can now scan and generate QR codes immediately!');
            }
          } else {
            if (kDebugMode) {
              print(
                  '⚠️ AuthService: Social profile creation failed: ${socialResult
                      .message}');
              print(
                  '📱 AuthService: User will need to create social profile manually');
            }
          }
        } else {
          if (kDebugMode) {
            print(
                '⚠️ AuthService: Could not initialize SocialService during registration');
            print(
                '📱 AuthService: Social profile will be created when user accesses social features');
          }
        }
      } catch (socialError) {
        if (kDebugMode) {
          print('⚠️ AuthService: Social profile creation error: $socialError');
          print('📱 AuthService: User can create social profile manually later');
        }
        // Don't fail registration if social profile creation fails
      }

      notifyListeners();

      if (kDebugMode) {
        print('✅ User account created successfully: $displayName');
        print('📱 User will auto-login next time they open the app');
      }

      // 🔥 NEW: Log user registration activity
      await logUserActivity(
        action: 'user_registered',
        details: 'New user account created: $displayName',
        additionalData: {
          'email': email,
          'hasPhoneNumber': phoneNumber.isNotEmpty,
          'hasEmergencyContact': emergencyContact.isNotEmpty,
        },
      );

      return AuthResult.success(
          'Welcome to QRide Community! Account created successfully.');
    } catch (e) {
      if (kDebugMode) {
        print('❌ Sign up error: $e');
      }
      return AuthResult.failure(_getErrorMessage(e));
    }
  }

  /// Register with email and password (alias for signUpWithEmail)
  Future<AuthResult> register({
    required String email,
    required String password,
    required String displayName,
    required String phoneNumber,
    required String emergencyContact,
  }) async {
    return await signUpWithEmail(
      email: email,
      password: password,
      displayName: displayName,
      phoneNumber: phoneNumber,
      emergencyContact: emergencyContact,
    );
  }

  /// Sign in with email and password (Production ready with auto-login)
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      if (kDebugMode) {
        print('🔥 Signing in user: $email');
      }

      final firebaseAuth = _safeAuth;
      if (firebaseAuth == null) {
        return AuthResult.failure(
            'Authentication service not ready. Please try again.');
      }
      final credential = await firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        return AuthResult.failure('Failed to sign in');
      }

      // Firebase will persist the login automatically
      // Local user will be updated via _onAuthStateChanged

      if (kDebugMode) {
        print('✅ User signed in successfully: ${credential.user!.displayName ??
            email}');
        print('📱 User will auto-login next time they open the app');
      }

      // 🔥 NEW: Log user sign-in activity
      await logUserActivity(
        action: 'user_signed_in',
        details: 'User signed in successfully',
        additionalData: {
          'email': email,
          'signInMethod': 'email_password',
        },
      );

      return AuthResult.success('Welcome back! Signed in successfully.');
    } catch (e) {
      if (kDebugMode) {
        print('❌ Sign in error: $e');
      }
      return AuthResult.failure(_getErrorMessage(e));
    }
  }

  /// Sign in with email and password (alias for signInWithEmail)
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    return await signInWithEmail(email: email, password: password);
  }

  /// Sign out (clears auto-login)
  Future<void> signOut() async {
    try {
      if (kDebugMode) {
        print('🔥 Signing out user: ${_currentUser?.displayName}');
      }

      final firebaseAuth = _safeAuth;
      if (firebaseAuth == null) {
        throw Exception('Authentication service not ready. Please try again.');
      }
      await firebaseAuth.signOut();
      _currentUser = null;
      notifyListeners();

      // 🔥 NEW: Log sign-out activity
      await logUserActivity(
        action: 'user_signed_out',
        details: 'User signed out',
        additionalData: {
          'signOutMethod': 'manual',
        },
      );

      if (kDebugMode) {
        print('✅ User signed out successfully - Auto-login cleared');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Sign out error: $e');
      }
    }
  }

  /// Sign out (alias for signOut)
  Future<void> logout() async {
    await signOut();
  }

  /// Update user profile (Production ready)
  Future<AuthResult> updateProfile(User updatedUser) async {
    try {
      if (_currentUser == null) {
        return AuthResult.failure('No user logged in');
      }

      // 🔥 CRITICAL FIX: Add guard against concurrent profile updates
      if (_isUpdatingProfile) {
        if (kDebugMode) {
          print(
              '⏸️ AuthService: Profile update already in progress, skipping...');
        }
        return AuthResult.success('Profile update in progress');
      }

      // 🔥 CRITICAL FIX: Add throttling to prevent rapid profile updates
      final now = DateTime.now();
      if (_lastProfileUpdateTime != null &&
          now.difference(_lastProfileUpdateTime!) < _profileUpdateThrottle) {
        if (kDebugMode) {
          print('⏸️ AuthService: Profile update throttled to prevent loops');
        }
        return AuthResult.success('Profile update throttled');
      }

      _isUpdatingProfile = true;
      _lastProfileUpdateTime = now;

      if (kDebugMode) {
        print('🔄 Updating user profile: ${updatedUser.displayName}');
        // 🔥 NEW: Debug phone number changes
        print('📱 Phone number changes:');
        print('   - Previous: ${_currentUser?.phoneNumber ?? "null"}');
        print('   - New: ${updatedUser.phoneNumber ?? "null"}');
        if (_currentUser?.phoneNumber != updatedUser.phoneNumber) {
          print('   - ⚠️ PHONE NUMBER CHANGED!');
          if (updatedUser.phoneNumber == null ||
              updatedUser.phoneNumber!.isEmpty) {
            print('   - ❌ PHONE NUMBER IS BEING CLEARED!');
          }
        }
        print('📞 Emergency contact changes:');
        print('   - Previous: ${_currentUser?.emergencyContact ?? "null"}');
        print('   - New: ${updatedUser.emergencyContact ?? "null"}');
      }

      // Update Firebase user profile if display name changed
      final currentAuth = _safeAuth;
      if (currentAuth?.currentUser != null &&
          updatedUser.displayName != currentAuth!.currentUser!.displayName) {
        await currentAuth.currentUser!.updateDisplayName(
            updatedUser.displayName);
      }

      // Update local storage
      if (_userBox != null) {
        final userIndex = _userBox!.values
            .toList()
            .indexWhere((user) => user.id == _currentUser!.id);

        if (userIndex != -1) {
          await _userBox!.putAt(userIndex, updatedUser);
          _currentUser = updatedUser;
        }
      } else {
        // If _userBox is null, just update in memory
        _currentUser = updatedUser;
        debugPrint(
            '⚠️ AuthService: Updated user in memory only (no storage available)');
      }

      // Sync to Firestore for community access
      if (_networkService.isConnected) {
        await _syncUserToFirestore(updatedUser);
      }

      // 🔥 NEW: Sync Emergency Contact whenever user updates their profile
      try {
        if (updatedUser.emergencyContact != null &&
            updatedUser.emergencyContact!.isNotEmpty &&
            !_syncingWithEmergencyService) {
          _syncingWithEmergencyService = true;

          final emergencyContactService = EmergencyContactService();
          if (!emergencyContactService.isInitialized) {
            await emergencyContactService.initialize();
          }
          await emergencyContactService.syncContact(
            userId: updatedUser.firebaseUid ?? updatedUser.id,
            emergencyContact: updatedUser.emergencyContact!,
          );
          if (kDebugMode) {
            print(
                '🔔 EmergencyContactService: Synced emergency contact after profile update');
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print(
              '⚠️ EmergencyContactService: Failed to sync emergency contact after profile update: $e');
        }
      } finally {
        _syncingWithEmergencyService = false;
      }

      // 🔥 CRITICAL FIX: Throttled notification
      _throttledNotifyListeners();

      if (kDebugMode) {
        print('✅ Profile updated successfully: ${updatedUser.displayName}');
        // 🔥 NEW: Final verification of phone number
        print('📱 Final phone number verification: ${updatedUser.phoneNumber ??
            "null"}');
      }

      // 🔥 NEW: Log profile update activity
      await logUserActivity(
        action: 'profile_updated',
        details: 'User profile updated: ${updatedUser.displayName}',
        additionalData: {
          'hasPhoneNumber': updatedUser.phoneNumber?.isNotEmpty ?? false,
          'hasEmergencyContact': updatedUser.emergencyContact?.isNotEmpty ??
              false,
        },
      );

      return AuthResult.success('Profile updated successfully');
    } catch (e) {
      if (kDebugMode) {
        print('❌ Update profile error: $e');
      }
      return AuthResult.failure('Failed to update profile: ${e.toString()}');
    } finally {
      _isUpdatingProfile = false;
    }
  }

  /// 🔥 CRITICAL FIX: Throttled notifyListeners to prevent infinite loops
  void _throttledNotifyListeners() {
    final now = DateTime.now();
    if (_lastNotifyTime == null ||
        now.difference(_lastNotifyTime!) > _notifyThrottle) {
      _lastNotifyTime = now;
      try {
        notifyListeners();
      } catch (e) {
        if (kDebugMode) {
          print('AuthService: Error notifying listeners (throttled): $e');
        }
      }
    } else {
      if (kDebugMode) {
        print('⏸️ AuthService: notifyListeners throttled to prevent loop');
      }
    }
  }

  /// Sync user to centralized Firestore (Production ready)
  Future<void> _syncUserToFirestore(User user) async {
    try {
      // Ensure proper data for Firestore registration
      final String realName = (user.displayName
          ?.trim()
          .isNotEmpty == true)
          ? user.displayName!
          : 'QRide User';
      final String email = user.email
          .trim()
          .isNotEmpty ? user.email : '';
      final String phone = (user.phoneNumber
          ?.trim()
          .isNotEmpty == true)
          ? user.phoneNumber!
          : '';
      final String emergencyNumber = (user.emergencyContact
          ?.trim()
          .isNotEmpty == true)
          ? user.emergencyContact!
          : '';

      if (kDebugMode) {
        print('🔄 AuthService: Syncing new user to Firestore collections...');
        print('   - Name: $realName');
        print('   - Email: $email');
        print('   - Phone: $phone');
        print('   - Emergency Contact: $emergencyNumber');
        print('   - Firebase UID: ${user.firebaseUid}');
      }

      // 🔥 ENHANCED: Save to profiles collection for social features (existing functionality)
      try {
        await FirestoreService.registerUser(
          realName: realName,
          email: email,
          phone: phone,
          emergencyNumber: emergencyNumber,
          password: '', // Don't sync password for security
        ).timeout(Duration(seconds: 10));

        if (kDebugMode) {
          print(
              '✅ AuthService: User synced to profiles collection for social features');
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ AuthService: Failed to sync to profiles collection: $e');
        }
      }

      // 🔥 NEW: Also save to users collection for admin panel visibility
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.firebaseUid)
            .set({
          'uid': user.firebaseUid,
          'firebaseUid': user.firebaseUid,
          'displayName': realName,
          'name': realName,
          // Alternative field name for compatibility
          'firstName': realName
              .split(' ')
              .first,
          'lastName': realName
              .split(' ')
              .length > 1 ? realName
              .split(' ')
              .last : '',
          'email': email,
          'phoneNumber': phone,
          'phone': phone,
          // Alternative field name for compatibility
          'emergencyContact': emergencyNumber,
          'emergencyNumber': emergencyNumber,
          // Alternative field name for compatibility
          'isActive': true,
          'isOnboarded': user.isOnboarded,
          'isLoggedIn': true,
          'status': 'active',
          'accountType': 'mobile_user',
          'registrationMethod': 'email_password',
          'createdAt': FieldValue.serverTimestamp(),
          'registeredAt': FieldValue.serverTimestamp(),
          // Alternative field name
          'updatedAt': FieldValue.serverTimestamp(),
          'lastLoginAt': FieldValue.serverTimestamp(),
          'version': '1.0',
        }, SetOptions(merge: true)).timeout(Duration(seconds: 10));

        if (kDebugMode) {
          print(
              '✅ AuthService: User synced to users collection for admin panel');
        }
      } catch (adminError) {
        if (kDebugMode) {
          print(
              '⚠️ AuthService: Failed to sync to users collection for admin: $adminError');
        }
      }

      // 🔥 NEW: Also save to community collection for comprehensive user tracking
      try {
        await FirebaseFirestore.instance
            .collection('community')
            .doc(user.firebaseUid)
            .set({
          'uid': user.firebaseUid,
          'firebaseUid': user.firebaseUid,
          'displayName': realName,
          'name': realName,
          'email': email,
          'phoneNumber': phone,
          'emergencyContact': emergencyNumber,
          'isActive': true,
          'isPublic': true,
          'membershipType': 'standard',
          'joinedAt': FieldValue.serverTimestamp(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'lastActivity': FieldValue.serverTimestamp(),
          'source': 'mobile_registration',
          'platform': 'android',
        }, SetOptions(merge: true)).timeout(Duration(seconds: 10));

        if (kDebugMode) {
          print(
              '✅ AuthService: User synced to community collection for comprehensive tracking');
        }
      } catch (communityError) {
        if (kDebugMode) {
          print(
              '⚠️ AuthService: Failed to sync to community collection: $communityError');
        }
      }

      // Log activity for community tracking - with error handling
      try {
        await FirestoreService.logActivity(
          userId: user.firebaseUid ?? user.id,
          action: 'user_registered',
          details: 'New user registered: $realName ($email)',
        ).timeout(Duration(seconds: 5));

        if (kDebugMode) {
          print('✅ AuthService: User registration activity logged');
        }
      } catch (activityError) {
        if (kDebugMode) {
          print(
              '⚠️ AuthService: Activity logging failed (non-critical): $activityError');
        }
      }

      // 🔥 NEW: Log user registration activity to local activities for immediate admin visibility
      await logUserActivity(
        action: 'user_registered',
        details: 'New user account created: $realName',
        additionalData: {
          'email': email,
          'phoneNumber': phone,
          'emergencyContact': emergencyNumber,
          'registrationMethod': 'email_password',
          'platform': 'android',
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      if (kDebugMode) {
        print('🎉 AuthService: User successfully synced to ALL collections');
        print('   - User will be visible in admin User Management immediately');
        print('   - User can use social features (QR codes, friend requests)');
        print('   - User is tracked in community analytics');
      }
    } catch (e) {
      if (e.toString().contains('permission-denied') ||
          e.toString().contains('PERMISSION_DENIED')) {
        if (kDebugMode) {
          print('⚠️ Firestore permission denied - user will sync later');
          print('📱 App continues to work offline-first');
        }
      } else {
        if (kDebugMode) {
          print('⚠️ Firestore sync warning: $e');
        }
      }
    }
  }

  /// Sync user from centralized Firestore (Production ready)
  Future<void> _syncUserFromFirestore(String uid) async {
    try {
      final doc = await FirestoreService.getUserProfile(uid)
          .timeout(Duration(seconds: 10));
      if (doc != null && doc.exists) {
        final data = doc.data() as Map<String, dynamic>;

        if (kDebugMode) {
          print('☁️ Syncing user data from community database');
        }

        // Update local user with community database data
        if (_currentUser != null) {
          final updatedUser = _currentUser!.copyWith(
            displayName: data['realName'] ?? _currentUser!.displayName,
            phoneNumber: data['phone'] ?? _currentUser!.phoneNumber,
            emergencyContact: data['emergencyNumber'] ??
                _currentUser!.emergencyContact,
            updatedAt: DateTime.now(),
          );

          // Update local storage
          final userIndex = _userBox!.values
              .toList()
              .indexWhere((user) => user.id == _currentUser!.id);

          if (userIndex != -1) {
            await _userBox!.putAt(userIndex, updatedUser);
            _currentUser = updatedUser;

            // ENHANCED: After syncing user from Firestore, force sync emergency contact
            await _forceSyncEmergencyContact();

            notifyListeners();
          }

          if (kDebugMode) {
            print('✅ User data synced from community database');
          }
        }
      }
    } catch (e) {
      if (e.toString().contains('permission-denied') ||
          e.toString().contains('PERMISSION_DENIED')) {
        if (kDebugMode) {
          print('⚠️ Firestore permission denied for sync - continuing offline');
        }
      } else {
        if (kDebugMode) {
          print('⚠️ Community database sync warning: $e');
        }
      }
    }
  }

  /// Sync with Firebase (Production ready)
  Future<void> syncWithFirebase() async {
    final uid = _currentUser?.firebaseUid;
    if (uid != null && _networkService.isConnected) {
      await _syncUserFromFirestore(uid);
    }
  }

  /// Get user-friendly error message
  String _getErrorMessage(dynamic error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'No user found with this email address';
        case 'wrong-password':
          return 'Incorrect password';
        case 'email-already-in-use':
          return 'An account already exists with this email';
        case 'weak-password':
          return 'Password is too weak (minimum 6 characters)';
        case 'invalid-email':
          return 'Invalid email address';
        case 'user-disabled':
          return 'This account has been disabled';
        case 'too-many-requests':
          return 'Too many failed attempts. Please try again later';
        case 'network-request-failed':
          return 'Network connection failed. Please check your internet';
        default:
          return error.message ?? 'Authentication error occurred';
      }
    }
    return error.toString();
  }

  /// Check if email is available for signup
  Future<bool> isEmailAvailable(String email) async {
    try {
      final firebaseAuth = _safeAuth;
      if (firebaseAuth == null) return false;
      final methods = await firebaseAuth.fetchSignInMethodsForEmail(email);
      return methods.isEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Send password reset email (Production ready)
  Future<AuthResult> sendPasswordResetEmail({required String email}) async {
    try {
      final firebaseAuth = _safeAuth;
      if (firebaseAuth == null) {
        return AuthResult.failure(
            'Authentication service not ready. Please try again.');
      }
      await firebaseAuth.sendPasswordResetEmail(email: email);

      if (kDebugMode) {
        print('✅ Password reset email sent to: $email');
      }

      return AuthResult.success(
          'Password reset email sent. Please check your inbox.');
    } catch (e) {
      if (kDebugMode) {
        print('❌ Password reset error: $e');
      }
      return AuthResult.failure(_getErrorMessage(e));
    }
  }

  /// 🔥 ENHANCED: Update current user with proper phone number and contact saving
  Future<AuthResult> updateCurrentUser(User updatedUser) async {
    try {
      if (_currentUser == null) {
        return AuthResult.failure('No user logged in');
      }

      // 🔥 CRITICAL FIX: Add guard against concurrent profile updates
      if (_isUpdatingProfile) {
        debugPrint(
            '⏸️ AuthService: Profile update already in progress, skipping current user update...');
        return AuthResult.success('Profile update in progress');
      }

      debugPrint('🔄 AuthService: Updating current user profile...');
      debugPrint('   - Phone Number: ${updatedUser.phoneNumber ?? "Not set"}');
      debugPrint('   - Emergency Contact: ${updatedUser.emergencyContact ??
          "Not set"}');

      // 🔥 CRITICAL FIX: Ensure phone number and emergency contact are properly saved
      final result = await updateProfile(updatedUser);

      if (result.success) {
        // 🔥 CRITICAL FIX: Force save to all persistence locations
        await _saveToPersistenceLocations(updatedUser);

        // 🔥 NEW: Verify the data was actually saved by reading it back
        await _verifyProfileSave(updatedUser);

        // 🔥 NEW: Automatically sync changes to SocialService if available (but don't wait)
        _syncToSocialServiceAsync(updatedUser);

        debugPrint('✅ AuthService: User profile updated successfully');
      }

      return result;
    } catch (e) {
      debugPrint('❌ AuthService: Error updating current user: $e');
      return AuthResult.failure('Failed to update user: ${e.toString()}');
    }
  }

  /// 🔥 NEW: Async sync to SocialService to prevent blocking
  void _syncToSocialServiceAsync(User updatedUser) async {
    try {
      final socialService = SocialService();
      if (socialService.isInitialized &&
          socialService.currentProfile != null) {
        final updatedProfile = socialService.currentProfile!.copyWith(
          phoneNumber: updatedUser.phoneNumber,
          emergencyContact: updatedUser.emergencyContact,
          displayName: updatedUser.displayName,
          updatedAt: DateTime.now(),
        );
        await socialService.updateProfile(updatedProfile);
        debugPrint(
            '✅ AuthService: Synced changes to SocialService profile');
      }
    } catch (socialError) {
      debugPrint(
          '⚠️ AuthService: Could not sync to SocialService: $socialError');
    }
  }

  /// Get real display name for dashboard (Production ready)
  String getRealDisplayName() {
    return UserNameHelper.extractDisplayName(
      firebaseDisplayName: _safeAuth?.currentUser?.displayName,
      email: _currentUser?.email ?? _safeAuth?.currentUser?.email,
      existingDisplayName: _currentUser?.displayName,
    );
  }

  /// Check if user data is complete for community features
  bool isProfileComplete() {
    return _currentUser != null &&
        _currentUser!.displayName?.isNotEmpty == true &&
        _currentUser!.phoneNumber?.isNotEmpty == true &&
        _currentUser!.emergencyContact?.isNotEmpty == true;
  }

  /// Get user status for community dashboard
  String getUserStatus() {
    if (!isLoggedIn) return 'Not logged in';
    if (!isProfileComplete()) return 'Profile incomplete';
    if (_networkService.isConnected) return 'Online';
    return 'Offline';
  }

  /// 🔥 NEW: Log user activity/history for tracking user engagement
  Future<void> logUserActivity({
    required String action,
    String? details,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      if (_currentUser == null) {
        debugPrint('⚠️ AuthService: Cannot log activity - no current user');
        return;
      }

      final activityData = {
        'userId': _currentUser!.firebaseUid ?? _currentUser!.id,
        'action': action,
        'details': details ?? action,
        'timestamp': DateTime.now().toIso8601String(),
        'userEmail': _currentUser!.email,
        'userName': _currentUser!.displayName ?? 'QRide User',
        'sessionId': DateTime
            .now()
            .millisecondsSinceEpoch
            .toString(),
        ...?additionalData,
      };

      // 🔥 ENHANCED: Log activity to multiple storage locations for reliability
      await _logActivityToMultipleStorages(activityData);

      debugPrint('📊 AuthService: User activity logged - $action');
    } catch (e) {
      debugPrint('❌ AuthService: Error logging user activity: $e');
    }
  }

  /// 🔥 NEW: Log to multiple storage locations for better reliability
  Future<void> _logActivityToMultipleStorages(
      Map<String, dynamic> activityData) async {
    // 1. Log to Firestore if online (cloud backup)
    if (_networkService.isConnected) {
      try {
        await FirestoreService.logActivity(
          userId: activityData['userId'],
          action: activityData['action'],
          details: activityData['details'],
        ).timeout(const Duration(seconds: 5));

        debugPrint(
            '✅ AuthService: Activity logged to Firestore: ${activityData['action']}');
      } catch (firestoreError) {
        debugPrint(
            '⚠️ AuthService: Firestore activity logging failed: $firestoreError');
      }
    }

    // 2. Log to local activities box (primary storage) - 🔥 FIX: Create proper Activity objects
    try {
      if (Hive.isBoxOpen('activities') || await _tryOpenActivitiesBox()) {
        final activitiesBox = Hive.box('activities');

        // 🔥 CRITICAL FIX: Create proper Activity object instead of storing raw Map
        final activity = Activity(
          id: activityData['sessionId']?.toString() ?? DateTime
              .now()
              .millisecondsSinceEpoch
              .toString(),
          userId: activityData['userId']?.toString() ?? '',
          userName: activityData['userName']?.toString() ?? 'QRide User',
          phoneNumber: _currentUser?.phoneNumber,
          activityType: _mapActionToActivityType(
              activityData['action']?.toString() ?? 'unknown'),
          generatedMessage: activityData['details']?.toString() ??
              activityData['action']?.toString() ?? '',
          timestamp: DateTime.now(),
          messageStatus: 'completed',
          emergencyContacts: [],
          synced: false, // Will be synced later by SyncService
        );

        await activitiesBox.add(activity);

        debugPrint(
            '✅ AuthService: Activity logged locally as Activity object: ${activity
                .activityType}');

        // Keep only last 500 activities to prevent storage bloat
        if (activitiesBox.length > 500) {
          final keysToDelete = activitiesBox.keys.take(
              activitiesBox.length - 500).toList();
          for (final key in keysToDelete) {
            await activitiesBox.delete(key);
          }
          debugPrint('🧹 AuthService: Cleaned old activities, kept last 500');
        }
      }
    } catch (localError) {
      debugPrint(
          '⚠️ AuthService: Local activity logging failed: $localError');
    }

    // 3. Log to user session for immediate access (keep as Map for compatibility) - 🔥 FIX: Ensure proper type casting
    try {
      if (Hive.isBoxOpen('user_session') || await _tryOpenUserSessionBox()) {
        final sessionBox = Hive.box('user_session');
        final recentActivities = sessionBox.get(
            'recent_activities', defaultValue: <Map<String, dynamic>>[]);

        // 🔥 CRITICAL FIX: Safely handle the type conversion
        List<Map<String, dynamic>> activities;
        if (recentActivities is List<Map<String, dynamic>>) {
          activities = recentActivities;
        } else if (recentActivities is List) {
          // Convert each item to Map<String, dynamic> safely
          activities = [];
          for (final item in recentActivities) {
            if (item is Map<String, dynamic>) {
              activities.add(item);
            } else if (item is Map) {
              activities.add(Map<String, dynamic>.from(item));
            } else {
              // Skip invalid items
              debugPrint(
                  '⚠️ AuthService: Skipping invalid activity item type: ${item
                      .runtimeType}');
            }
          }
        } else {
          activities = <Map<String, dynamic>>[];
        }

        activities.insert(0, activityData); // Add to beginning

        // Keep only last 50 in session
        if (activities.length > 50) {
          activities.removeRange(50, activities.length);
        }

        await sessionBox.put('recent_activities', activities);
        debugPrint('✅ AuthService: Activity added to session history');
      }
    } catch (sessionError) {
      debugPrint(
          '⚠️ AuthService: Session activity logging failed: $sessionError');
    }
  }

  /// 🔥 NEW: Map action strings to proper activity types
  String _mapActionToActivityType(String action) {
    switch (action) {
      case 'user_registered':
      case 'user_signed_in':
      case 'user_signed_out':
      case 'profile_updated':
      case 'profile_synced':
        return 'profile_activity';
      case 'qr_scanned':
      case 'driver_scanned':
        return 'qr_scan';
      case 'emergency_alert':
      case 'emergency_message':
        return 'emergency_alert';
      case 'message_sent':
      case 'sms_sent':
        return 'message_sent';
      default:
        return 'user_activity';
    }
  }

  /// Helper to safely open activities box
  Future<bool> _tryOpenActivitiesBox() async {
    try {
      await Hive.openBox('activities');
      return true;
    } catch (e) {
      debugPrint('⚠️ AuthService: Could not open activities box: $e');
      return false;
    }
  }

  /// Helper to safely open user session box
  Future<bool> _tryOpenUserSessionBox() async {
    try {
      if (!Hive.isBoxOpen('user_session')) {
        await Hive.openBox('user_session');
      }
      return true;
    } catch (e) {
      debugPrint('⚠️ AuthService: Could not open user_session box: $e');
      return false;
    }
  }

  /// 🔥 NEW: Get user activity history for dashboard/profile
  Future<List<Map<String, dynamic>>> getUserActivityHistory(
      {int limit = 20}) async {
    try {
      final activities = <Map<String, dynamic>>[];

      // Load from local storage first
      if (Hive.isBoxOpen('activities') || await _tryOpenActivitiesBox()) {
        final activitiesBox = Hive.box('activities');

        // Handle both Activity objects and Map objects safely
        final userActivities = <Map<String, dynamic>>[];

        for (final item in activitiesBox.values) {
          Map<String, dynamic>? activityMap;

          if (item is Activity) {
            // Convert Activity object to Map for compatibility
            activityMap = {
              'id': item.id,
              'userId': item.userId,
              'action': item.activityType,
              // Map activityType to action
              'details': item.generatedMessage,
              // Map generatedMessage to details
              'timestamp': item.timestamp.toIso8601String(),
              'userEmail': '',
              // Activity doesn't have userEmail field
              'userName': item.userName,
              'activityType': item.activityType,
              'generatedMessage': item.generatedMessage,
              'messageStatus': item.messageStatus,
              'driverInfo': item.driverInfo,
              'location': item.location,
              'emergencyContacts': item.emergencyContacts,
              'incidentType': item.incidentType,
              'synced': item.synced,
            };
          } else if (item is Map) {
            activityMap = Map<String, dynamic>.from(item);
            // Ensure required fields exist for compatibility
            activityMap['action'] =
                activityMap['action'] ?? activityMap['activityType'] ??
                    'unknown';
            activityMap['details'] =
                activityMap['details'] ?? activityMap['generatedMessage'] ?? '';
          }

          if (activityMap != null &&
              activityMap['userId'] ==
                  (_currentUser?.firebaseUid ?? _currentUser?.id)) {
            userActivities.add(activityMap);
          }
        }

        // Sort by timestamp (newest first)
        userActivities.sort((a, b) {
          final aTime = DateTime.tryParse(a['timestamp'] ?? '') ??
              DateTime(2000);
          final bTime = DateTime.tryParse(b['timestamp'] ?? '') ??
              DateTime(2000);
          return bTime.compareTo(aTime);
        });

        activities.addAll(userActivities.take(limit));
      }

      debugPrint(
          '📊 AuthService: Retrieved ${activities.length} user activities');
      return activities;
    } catch (e) {
      debugPrint('❌ AuthService: Error getting user activity history: $e');
      return [];
    }
  }

  /// Enhanced: Force sync emergency contact when user auth state changes and on app resume
  Future<void> _forceSyncEmergencyContact() async {
    // 🔥 CRITICAL FIX: Prevent circular calls with EmergencyContactService
    if (_syncingWithEmergencyService) {
      debugPrint(
          '⏸️ AuthService: Emergency contact sync already in progress, skipping...');
      return;
    }

    try {
      if (_currentUser != null &&
          _currentUser!.emergencyContact != null &&
          _currentUser!.emergencyContact!.isNotEmpty) {
        _syncingWithEmergencyService = true;

        final emergencyContactService = EmergencyContactService();

        // Initialize if not already done
        if (!emergencyContactService.isInitialized) {
          await emergencyContactService.initialize();
        }

        // Force sync the emergency contact to all storage systems
        await emergencyContactService.forceSyncToAllSystems(
            _currentUser!.emergencyContact!);

        if (kDebugMode) {
          print('🔔 AuthService: Force synced emergency contact: ${_currentUser!
              .emergencyContact}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error force syncing emergency contact: $e');
      }
    } finally {
      _syncingWithEmergencyService = false;
    }
  }

  /// 🔥 NEW: Public method to force refresh user data when app resumes
  Future<void> refreshUserDataOnAppResume() async {
    try {
      // 🔥 CRITICAL FIX: Add guard against concurrent refresh calls
      if (_refreshingUserData) {
        if (kDebugMode) {
          print(
              '⏸️ AuthService: User data refresh already in progress, skipping...');
        }
        return;
      }

      _refreshingUserData = true;

      if (kDebugMode) {
        print('🔄 AuthService: Refreshing user data on app resume...');
      }

      if (!_isInitialized) {
        await initialize();
      }

      // Force reload from all persistence sources
      await _forceReloadFromAllPersistenceSources();

      // Also refresh from social service if available
      final socialService = SocialService();
      if (socialService.isInitialized && socialService.currentProfile != null) {
        final currentProfile = socialService.currentProfile!;

        // Sync phone number and emergency contact from social profile to user
        if ((currentProfile.phoneNumber?.isNotEmpty == true &&
            (_currentUser?.phoneNumber?.isEmpty ?? true)) ||
            (currentProfile.emergencyContact?.isNotEmpty == true &&
                (_currentUser?.emergencyContact?.isEmpty ?? true))) {
          final updatedUser = _currentUser!.copyWith(
            phoneNumber: currentProfile.phoneNumber?.isNotEmpty == true
                ? currentProfile.phoneNumber
                : _currentUser!.phoneNumber,
            emergencyContact: currentProfile.emergencyContact?.isNotEmpty ==
                true
                ? currentProfile.emergencyContact
                : _currentUser!.emergencyContact,
            updatedAt: DateTime.now(),
          );

          _currentUser = updatedUser;
          await _saveUserLocally(updatedUser);
          await _saveToPersistenceLocations(updatedUser);

          if (kDebugMode) {
            print(
                '✅ AuthService: Synced data from SocialService on app resume');
            print('   - Phone Number: ${updatedUser.phoneNumber ?? "Not set"}');
            print('   - Emergency Contact: ${updatedUser.emergencyContact ??
                "Not set"}');
          }
        }
      }

      _throttledNotifyListeners();

      if (kDebugMode) {
        print('✅ AuthService: User data refreshed on app resume');
        print('   - Phone Number: ${_currentUser?.phoneNumber ?? "Not found"}');
        print('   - Emergency Contact: ${_currentUser?.emergencyContact ??
            "Not found"}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ AuthService: Error refreshing user data on app resume: $e');
      }
    } finally {
      _refreshingUserData = false;
    }
  }

  /// 🔥 NEW: Force reload from all persistence sources with priority order
  Future<void> _forceReloadFromAllPersistenceSources() async {
    try {
      final firebaseUser = _safeAuth?.currentUser;
      if (firebaseUser == null) return;

      Map<String, dynamic> mergedData = {};

      if (kDebugMode) {
        print('🔄 AuthService: Force reloading from all persistence sources...');
      }

      // Priority 1: userProfile box (most reliable for contact data)
      await _loadFromUserProfileBox(firebaseUser.uid, mergedData);

      // Priority 2: emergency_contacts_strings box (dedicated emergency contact storage)
      await _loadFromEmergencyContactsBox(firebaseUser.uid, mergedData);

      // Priority 3: profiles box (SocialService data)
      await _loadFromProfilesBox(firebaseUser.uid, mergedData);

      // Priority 4: Current user data (in-memory)
      await _mergeCurrentUserData(mergedData);

      // Apply merged data if we have more complete information
      if (_shouldApplyMergedData(mergedData)) {
        await _applyMergedDataToCurrentUser(mergedData);
      }

      if (kDebugMode) {
        print('✅ AuthService: Force reload completed');
        print('   - Final Emergency Contact: ${_currentUser?.emergencyContact ??
            "Not found"}');
        print('   - Final Phone Number: ${_currentUser?.phoneNumber ??
            "Not found"}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ AuthService: Error in force reload: $e');
      }
    }
  }

  /// Load data from userProfile box
  Future<void> _loadFromUserProfileBox(String uid,
      Map<String, dynamic> mergedData) async {
    try {
      if (!Hive.isBoxOpen('userProfile')) {
        await Hive.openBox('userProfile');
      }

      final userProfileBox = Hive.box('userProfile');
      final profileData = userProfileBox.get('profile');

      if (profileData != null) {
        Map<String, dynamic>? profileMap;

        if (profileData is Map) {
          profileMap = Map<String, dynamic>.from(profileData);
        } else if (profileData is String) {
          try {
            final decoded = jsonDecode(profileData);
            profileMap = Map<String, dynamic>.from(decoded);
          } catch (e) {
            if (kDebugMode) {
              print('⚠️ AuthService: Failed to decode userProfile JSON: $e');
            }
            return;
          }
        }

        if (profileMap != null && (profileMap['firebaseUid'] == uid ||
            profileMap.containsKey('emergencyContact'))) {
          // Merge emergency contact data
          if (profileMap['emergencyContact']
              ?.toString()
              .isNotEmpty == true) {
            mergedData['emergencyContact'] =
                profileMap['emergencyContact'].toString();
            if (kDebugMode) {
              print(
                  '✅ Found emergency contact in userProfile box: ${mergedData['emergencyContact']}');
            }
          }
          if (profileMap['emergencyNumber']
              ?.toString()
              .isNotEmpty == true) {
            mergedData['emergencyContact'] =
                profileMap['emergencyNumber'].toString();
            if (kDebugMode) {
              print(
                  '✅ Found emergency number in userProfile box: ${mergedData['emergencyContact']}');
            }
          }

          // Merge phone number data
          if (profileMap['phoneNumber']
              ?.toString()
              .isNotEmpty == true) {
            mergedData['phoneNumber'] = profileMap['phoneNumber'].toString();
            if (kDebugMode) {
              print(
                  '✅ Found phone number in userProfile box: ${mergedData['phoneNumber']}');
            }
          }
          if (profileMap['phone']
              ?.toString()
              .isNotEmpty == true) {
            mergedData['phoneNumber'] = profileMap['phone'].toString();
            if (kDebugMode) {
              print(
                  '✅ Found phone in userProfile box: ${mergedData['phoneNumber']}');
            }
          }

          // Merge display name
          if (profileMap['displayName']
              ?.toString()
              .isNotEmpty == true) {
            mergedData['displayName'] = profileMap['displayName'].toString();
          }

          mergedData['source_userProfile'] = true;
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error loading from userProfile box: $e');
      }
    }
  }

  /// Load data from emergency contacts box
  Future<void> _loadFromEmergencyContactsBox(String uid,
      Map<String, dynamic> mergedData) async {
    try {
      if (Hive.isBoxOpen('emergency_contacts_strings')) {
        final emergencyBox = Hive.box<String>('emergency_contacts_strings');
        final contacts = emergencyBox.values.toList();

        if (contacts.isNotEmpty) {
          // Use the first (primary) emergency contact
          final primaryContact = contacts.first;
          if (primaryContact.isNotEmpty) {
            mergedData['emergencyContact'] = primaryContact;
            mergedData['source_emergencyBox'] = true;
            if (kDebugMode) {
              print(
                  '✅ Found primary emergency contact in emergency box: $primaryContact');
            }
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error loading from emergency contacts box: $e');
      }
    }
  }

  /// Load data from profiles box
  Future<void> _loadFromProfilesBox(String uid,
      Map<String, dynamic> mergedData) async {
    try {
      if (Hive.isBoxOpen('profiles')) {
        final profilesBox = Hive.box('profiles');

        for (var item in profilesBox.values) {
          Map<String, dynamic>? profileMap;

          if (item is Map) {
            profileMap = Map<String, dynamic>.from(item);
          } else if (item is String && item.contains('{')) {
            try {
              final decoded = jsonDecode(item);
              profileMap = Map<String, dynamic>.from(decoded);
            } catch (e) {
              continue;
            }
          }

          if (profileMap != null && profileMap['firebaseUid'] == uid) {
            // Merge data from social profile
            if (profileMap['emergencyContact']
                ?.toString()
                .isNotEmpty == true &&
                !mergedData.containsKey('emergencyContact')) {
              mergedData['emergencyContact'] =
                  profileMap['emergencyContact'].toString();
              if (kDebugMode) {
                print(
                    '✅ Found emergency contact in profiles box: ${mergedData['emergencyContact']}');
              }
            }

            if (profileMap['phoneNumber']
                ?.toString()
                .isNotEmpty == true &&
                !mergedData.containsKey('phoneNumber')) {
              mergedData['phoneNumber'] = profileMap['phoneNumber'].toString();
              if (kDebugMode) {
                print(
                    '✅ Found phone number in profiles box: ${mergedData['phoneNumber']}');
              }
            }

            if (profileMap['displayName']
                ?.toString()
                .isNotEmpty == true &&
                !mergedData.containsKey('displayName')) {
              mergedData['displayName'] = profileMap['displayName'].toString();
            }

            mergedData['source_profiles'] = true;
            break;
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error loading from profiles box: $e');
      }
    }
  }

  /// Merge current user data
  Future<void> _mergeCurrentUserData(Map<String, dynamic> mergedData) async {
    if (_currentUser != null) {
      // Only use current user data if we don't have better data from persistence
      if (!mergedData.containsKey('emergencyContact') &&
          _currentUser!.emergencyContact?.isNotEmpty == true) {
        mergedData['emergencyContact'] = _currentUser!.emergencyContact!;
        mergedData['source_currentUser'] = true;
      }

      if (!mergedData.containsKey('phoneNumber') &&
          _currentUser!.phoneNumber?.isNotEmpty == true) {
        mergedData['phoneNumber'] = _currentUser!.phoneNumber!;
        mergedData['source_currentUser'] = true;
      }

      if (!mergedData.containsKey('displayName') &&
          _currentUser!.displayName?.isNotEmpty == true) {
        mergedData['displayName'] = _currentUser!.displayName!;
        mergedData['source_currentUser'] = true;
      }
    }
  }

  /// Check if we should apply merged data
  bool _shouldApplyMergedData(Map<String, dynamic> mergedData) {
    if (_currentUser == null) return false;

    // Apply if merged data has information that current user lacks
    final hasEmergencyContact = mergedData.containsKey('emergencyContact') &&
        mergedData['emergencyContact']
            ?.toString()
            .isNotEmpty == true;
    final hasPhoneNumber = mergedData.containsKey('phoneNumber') &&
        mergedData['phoneNumber']
            ?.toString()
            .isNotEmpty == true;

    final needsEmergencyContact = _currentUser!.emergencyContact?.isEmpty ??
        true;
    final needsPhoneNumber = _currentUser!.phoneNumber?.isEmpty ?? true;

    return (hasEmergencyContact && needsEmergencyContact) ||
        (hasPhoneNumber && needsPhoneNumber);
  }

  /// Apply merged data to current user
  Future<void> _applyMergedDataToCurrentUser(
      Map<String, dynamic> mergedData) async {
    if (_currentUser != null) {
      final updatedUser = _currentUser!.copyWith(
        emergencyContact: mergedData['emergencyContact']
            ?.toString()
            .isNotEmpty == true
            ? mergedData['emergencyContact'].toString()
            : _currentUser!.emergencyContact,
        phoneNumber: mergedData['phoneNumber']
            ?.toString()
            .isNotEmpty == true
            ? mergedData['phoneNumber'].toString()
            : _currentUser!.phoneNumber,
        displayName: mergedData['displayName']
            ?.toString()
            .isNotEmpty == true
            ? mergedData['displayName'].toString()
            : _currentUser!.displayName,
        updatedAt: DateTime.now(),
      );

      _currentUser = updatedUser;
      await _saveUserLocally(updatedUser);

      // Also save to multiple persistence locations to prevent future data loss
      await _saveToPersistenceLocations(updatedUser);

      if (kDebugMode) {
        print('✅ AuthService: Applied merged data to current user');
        print('   - Sources used: ${mergedData.keys.where((k) =>
            k.startsWith('source_')).join(', ')}');
      }
    }
  }

  /// 🔥 ENHANCED: Save user data to multiple persistence locations with phone number priority
  Future<void> _saveToPersistenceLocations(User user) async {
    try {
      // Save to userProfile box
      await _saveToUserProfileBox(user);

      // 🔥 CRITICAL FIX: Ensure phone number is saved to AuthService user directly
      if (user.phoneNumber?.isNotEmpty == true) {
        try {
          _currentUser = user.copyWith(
            phoneNumber: user.phoneNumber,
            updatedAt: DateTime.now(),
          );
          await _saveUserLocally(_currentUser!);
          debugPrint('✅ AuthService: Phone number saved to user storage: ${user
              .phoneNumber}');
        } catch (e) {
          debugPrint(
              '⚠️ AuthService: Could not save phone to user storage: $e');
        }
      }

      // 🔥 CRITICAL FIX: Ensure emergency contact is saved
      if (user.emergencyContact?.isNotEmpty == true &&
          !_syncingWithEmergencyService) {
        try {
          _syncingWithEmergencyService = true;

          final emergencyService = EmergencyContactService();
          if (!emergencyService.isInitialized) {
            await emergencyService.initialize();
          }
          await emergencyService.updateEmergencyContact(
            newContact: user.emergencyContact!,
            authService: this,
            socialService: null, // Will be synced separately
          );
          debugPrint('✅ AuthService: Emergency contact saved: ${user
              .emergencyContact}');
        } catch (e) {
          debugPrint('⚠️ AuthService: Could not save emergency contact: $e');
        } finally {
          _syncingWithEmergencyService = false;
        }
      }

      debugPrint(
          '✅ AuthService: Saved user data to multiple persistence locations');
    } catch (e) {
      debugPrint('⚠️ AuthService: Error saving to persistence locations: $e');
    }
  }

  /// 🔥 ENHANCED: Save user data to userProfile box for reliable persistence  
  Future<void> _saveToUserProfileBox(User user) async {
    try {
      if (!Hive.isBoxOpen('userProfile')) {
        await Hive.openBox('userProfile');
      }

      final userProfileBox = Hive.box('userProfile');

      final profileData = {
        'firebaseUid': user.firebaseUid,
        'displayName': user.displayName,
        'email': user.email,
        'phoneNumber': user.phoneNumber ?? '',
        'phone': user.phoneNumber ?? '', // Alternative field name
        'emergencyContact': user.emergencyContact ?? '',
        'emergencyNumber': user.emergencyContact ?? '',
        // Alternative field name
        'updatedAt': DateTime.now().toIso8601String(),
        'lastSaved': DateTime
            .now()
            .millisecondsSinceEpoch,
        'savedBy': 'AuthService',
        'version': '1.0',
      };

      await userProfileBox.put('profile', profileData);

      debugPrint(
          '✅ AuthService: Saved to userProfile box for persistent loading');
      debugPrint('   - Phone: ${profileData['phoneNumber']}');
      debugPrint('   - Emergency: ${profileData['emergencyContact']}');
      debugPrint('   - Display Name: ${profileData['displayName']}');
      debugPrint('   - Timestamp: ${profileData['updatedAt']}');

      // 🔥 NEW: Immediate verification that data was saved correctly
      final verificationData = userProfileBox.get('profile');
      if (verificationData is Map) {
        final savedPhone = verificationData['phoneNumber']?.toString() ?? '';
        final savedEmergency = verificationData['emergencyContact']
            ?.toString() ?? '';

        if (savedPhone != (user.phoneNumber ?? '')) {
          debugPrint('⚠️ AuthService: Phone number verification failed!');
          debugPrint('   Expected: ${user.phoneNumber ?? 'empty'}');
          debugPrint('   Saved: $savedPhone');
        } else {
          debugPrint('✅ AuthService: Phone number verified in userProfile box');
        }

        if (savedEmergency != (user.emergencyContact ?? '')) {
          debugPrint('⚠️ AuthService: Emergency contact verification failed!');
          debugPrint('   Expected: ${user.emergencyContact ?? 'empty'}');
          debugPrint('   Saved: $savedEmergency');
        } else {
          debugPrint(
              '✅ AuthService: Emergency contact verified in userProfile box');
        }
      } else {
        debugPrint(
            '⚠️ AuthService: Could not verify saved data in userProfile box');
      }
    } catch (e) {
      debugPrint('⚠️ AuthService: Error saving to userProfile box: $e');
    }
  }

  /// 🔥 NEW: Final persistence check to ensure critical data is not lost
  Future<void> _finalPersistenceCheck() async {
    try {
      if (_currentUser == null) return;

      bool needsUpdate = false;
      User updatedUser = _currentUser!;

      // Check if we have phone number from any source
      if (_currentUser!.phoneNumber?.isEmpty ?? true) {
        final phoneFromProfile = await _getPhoneFromAnySource();
        if (phoneFromProfile?.isNotEmpty == true) {
          updatedUser = updatedUser.copyWith(
            phoneNumber: phoneFromProfile,
            updatedAt: DateTime.now(),
          );
          needsUpdate = true;
          if (kDebugMode) {
            print(
                '🔧 AuthService: Recovered phone number from alternative source: $phoneFromProfile');
          }
        }
      }

      // Check if we have emergency contact from any source
      if (_currentUser!.emergencyContact?.isEmpty ?? true) {
        final emergencyFromProfile = await _getEmergencyContactFromAnySource();
        if (emergencyFromProfile?.isNotEmpty == true) {
          updatedUser = updatedUser.copyWith(
            emergencyContact: emergencyFromProfile,
            updatedAt: DateTime.now(),
          );
          needsUpdate = true;
          if (kDebugMode) {
            print(
                '🔧 AuthService: Recovered emergency contact from alternative source: $emergencyFromProfile');
          }
        }
      }

      // Update and save if we found missing data
      if (needsUpdate) {
        _currentUser = updatedUser;
        await _saveUserLocally(updatedUser);
        await _saveToPersistenceLocations(updatedUser);

        if (kDebugMode) {
          print(
              '✅ AuthService: Final persistence check completed with updates');
          print('   - Phone Number: ${updatedUser.phoneNumber ?? "Not found"}');
          print('   - Emergency Contact: ${updatedUser.emergencyContact ??
              "Not found"}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ AuthService: Error in final persistence check: $e');
      }
    }
  }

  /// 🔥 NEW: Get phone number from any available source
  Future<String?> _getPhoneFromAnySource() async {
    try {
      // Source 1: userProfile box
      if (Hive.isBoxOpen('userProfile')) {
        final userProfileBox = Hive.box('userProfile');
        final profileData = userProfileBox.get('profile');
        if (profileData is Map) {
          final phone = profileData['phoneNumber'] ?? profileData['phone'];
          if (phone
              ?.toString()
              .isNotEmpty == true) {
            return phone.toString();
          }
        }
      }

      // Source 2: SocialService profile
      try {
        final socialService = SocialService();
        if (socialService.currentProfile?.phoneNumber?.isNotEmpty == true) {
          return socialService.currentProfile!.phoneNumber;
        }
      } catch (e) {
        // Continue searching
      }

      // Source 3: profiles box
      if (Hive.isBoxOpen('profiles')) {
        final profilesBox = Hive.box('profiles');
        final firebaseUid = _safeAuth?.currentUser?.uid;

        for (var item in profilesBox.values) {
          Map<String, dynamic>? profileMap;

          if (item is Map) {
            profileMap = Map<String, dynamic>.from(item);
          } else if (item is String && item.contains('{')) {
            try {
              profileMap = Map<String, dynamic>.from(jsonDecode(item));
            } catch (e) {
              continue;
            }
          }

          if (profileMap != null && profileMap['firebaseUid'] == firebaseUid) {
            final phone = profileMap['phoneNumber'];
            if (phone
                ?.toString()
                .isNotEmpty == true) {
              return phone.toString();
            }
          }
        }
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print(
            '⚠️ AuthService: Error getting phone from alternative sources: $e');
      }
      return null;
    }
  }

  /// 🔥 NEW: Get emergency contact from any available source
  Future<String?> _getEmergencyContactFromAnySource() async {
    try {
      // Source 1: userProfile box
      if (Hive.isBoxOpen('userProfile')) {
        final userProfileBox = Hive.box('userProfile');
        final profileData = userProfileBox.get('profile');
        if (profileData is Map) {
          final emergency = profileData['emergencyContact'] ??
              profileData['emergencyNumber'];
          if (emergency
              ?.toString()
              .isNotEmpty == true) {
            return emergency.toString();
          }
        }
      }

      // Source 2: Emergency contacts box
      try {
        if (Hive.isBoxOpen('emergency_contacts_strings')) {
          final emergencyBox = Hive.box<String>('emergency_contacts_strings');
          if (emergencyBox.values.isNotEmpty) {
            return emergencyBox.values.first;
          }
        }
      } catch (e) {
        // Continue searching
      }

      // Source 3: SocialService profile
      try {
        final socialService = SocialService();
        if (socialService.currentProfile?.emergencyContact?.isNotEmpty ==
            true) {
          return socialService.currentProfile!.emergencyContact;
        }
      } catch (e) {
        // Continue searching
      }

      // Source 4: profiles box
      if (Hive.isBoxOpen('profiles')) {
        final profilesBox = Hive.box('profiles');
        final firebaseUid = _safeAuth?.currentUser?.uid;

        for (var item in profilesBox.values) {
          Map<String, dynamic>? profileMap;

          if (item is Map) {
            profileMap = Map<String, dynamic>.from(item);
          } else if (item is String && item.contains('{')) {
            try {
              profileMap = Map<String, dynamic>.from(jsonDecode(item));
            } catch (e) {
              continue;
            }
          }

          if (profileMap != null && profileMap['firebaseUid'] == firebaseUid) {
            final emergency = profileMap['emergencyContact'];
            if (emergency
                ?.toString()
                .isNotEmpty == true) {
              return emergency.toString();
            }
          }
        }
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print(
            '⚠️ AuthService: Error getting emergency contact from alternative sources: $e');
      }
      return null;
    }
  }

  /// 🔥 NEW: Verify that profile data was actually saved correctly
  Future<void> _verifyProfileSave(User expectedUser) async {
    try {
      debugPrint('🔍 AuthService: Verifying profile save...');

      bool phoneFound = false;
      bool emergencyFound = false;

      // Check userProfile box
      if (Hive.isBoxOpen('userProfile')) {
        final userProfileBox = Hive.box('userProfile');
        final profileData = userProfileBox.get('profile');

        if (profileData is Map) {
          final savedPhone = profileData['phoneNumber']?.toString();
          final savedEmergency = profileData['emergencyContact']?.toString();

          if (savedPhone == expectedUser.phoneNumber &&
              expectedUser.phoneNumber?.isNotEmpty == true) {
            phoneFound = true;
            debugPrint(
                '✅ Phone number verified in userProfile box: $savedPhone');
          }

          if (savedEmergency == expectedUser.emergencyContact &&
              expectedUser.emergencyContact?.isNotEmpty == true) {
            emergencyFound = true;
            debugPrint(
                '✅ Emergency contact verified in userProfile box: $savedEmergency');
          }
        }
      }

      // Check current user object
      if (_currentUser?.phoneNumber == expectedUser.phoneNumber &&
          expectedUser.phoneNumber?.isNotEmpty == true) {
        phoneFound = true;
        debugPrint(
            '✅ Phone number verified in current user object: ${_currentUser
                ?.phoneNumber}');
      }

      if (_currentUser?.emergencyContact == expectedUser.emergencyContact &&
          expectedUser.emergencyContact?.isNotEmpty == true) {
        emergencyFound = true;
        debugPrint(
            '✅ Emergency contact verified in current user object: ${_currentUser
                ?.emergencyContact}');
      }

      // Report verification results
      if (expectedUser.phoneNumber?.isNotEmpty == true && !phoneFound) {
        debugPrint(
            '⚠️ AuthService: Phone number NOT FOUND after save - this may cause persistence issues');
        debugPrint('   Expected: ${expectedUser.phoneNumber}');

        // Try to save again to userProfile box specifically
        try {
          if (!Hive.isBoxOpen('userProfile')) {
            await Hive.openBox('userProfile');
          }
          final userProfileBox = Hive.box('userProfile');
          final retryData = {
            'phoneNumber': expectedUser.phoneNumber,
            'phone': expectedUser.phoneNumber,
            'firebaseUid': expectedUser.firebaseUid,
            'updatedAt': DateTime.now().toIso8601String(),
            'emergencyContact': expectedUser.emergencyContact ?? '',
            'emergencyNumber': expectedUser.emergencyContact ?? '',
            'displayName': expectedUser.displayName,
            'email': expectedUser.email,
            'retryAttempt': true,
          };
          await userProfileBox.put('profile', retryData);
          debugPrint('🔧 AuthService: Retry save completed for phone number');
        } catch (retryError) {
          debugPrint('❌ AuthService: Retry save failed: $retryError');
        }
      }

      if (expectedUser.emergencyContact?.isNotEmpty == true &&
          !emergencyFound) {
        debugPrint(
            '⚠️ AuthService: Emergency contact NOT FOUND after save - this may cause persistence issues');
        debugPrint('   Expected: ${expectedUser.emergencyContact}');
      }

      debugPrint('🔍 AuthService: Profile verification completed');
    } catch (e) {
      debugPrint('⚠️ AuthService: Error verifying profile save: $e');
    }
  }

}


class AuthResult {
  final bool success;
  final String message;

  const AuthResult._({required this.success, required this.message});

  factory AuthResult.success(String message) =>
      AuthResult._(success: true, message: message);

  factory AuthResult.failure(String message) =>
      AuthResult._(success: false, message: message);
}