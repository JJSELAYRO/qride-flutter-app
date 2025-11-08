import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'dart:async';
import 'dart:convert';
import '../config/emergency_config.dart';
import 'auth_service.dart';
import 'social_service.dart';

/// Emergency Contact Management Service
/// 
/// Centralized service that manages emergency contacts across the entire app.
/// When a user updates their emergency contact, this service ensures the change
/// propagates to all related systems: User model, Profile, SMS service, etc.
class EmergencyContactService extends ChangeNotifier {
  static final EmergencyContactService _instance = EmergencyContactService
      ._internal();

  factory EmergencyContactService() => _instance;

  EmergencyContactService._internal();

  Box<String>? _emergencyContactsBox;
  bool _isInitialized = false;

  // 🔥 CRITICAL FIX: Add flag to prevent circular dependency with AuthService
  bool _syncingWithAuthService = false;

  // Current emergency contacts
  List<String> _emergencyContacts = [];

  /// Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      debugPrint('🔧 EmergencyContactService: Starting initialization...');

      // 🔥 FIX: Use a different box name to avoid conflicts with ComprehensiveService
      const boxName = 'emergency_contacts_strings'; // Different from 'emergency_contacts' used by ComprehensiveService

      try {
        if (Hive.isBoxOpen(boxName)) {
          _emergencyContactsBox = Hive.box<String>(boxName);
          debugPrint('✅ EmergencyContactService: Using existing typed box');
        } else {
          _emergencyContactsBox = await Hive.openBox<String>(boxName);
          debugPrint('✅ EmergencyContactService: Opened new box');
        }
      } catch (boxError) {
        debugPrint('❌ EmergencyContactService: Box error: $boxError');

        // Force clean recreation with unique name
        try {
          if (Hive.isBoxOpen(boxName)) {
            await Hive.box(boxName).close();
          }
          await Hive.deleteBoxFromDisk(boxName);
          await Future.delayed(const Duration(milliseconds: 500));
          _emergencyContactsBox = await Hive.openBox<String>(boxName);
          debugPrint(
              '✅ EmergencyContactService: Force recreated box successfully');
        } catch (forceError) {
          debugPrint(
              '❌ EmergencyContactService: Force recreation failed: $forceError');
          // Continue without local storage
          _emergencyContactsBox = null;
        }
      }

      await _loadLocalData();
      _isInitialized = true;

      debugPrint('✅ EmergencyContactService: Initialization completed');
    } catch (e) {
      debugPrint('❌ EmergencyContactService: Initialization error: $e');
      _isInitialized = false;
    }
  }

  /// 🔥 PERSISTENCE FIX: Load emergency contacts from local Hive box with consistent priority
  Future<void> _loadLocalData() async {
    try {
      final contacts = <String>{};

      // 🔥 PRIORITY 1: Load from userProfile box first (most reliable for startup)
      await _loadFromUserProfileBox(contacts);

      // 🔥 PRIORITY 2: Load from dedicated emergency contacts box
      await _loadFromEmergencyContactsBox(contacts);

      // 🔥 PRIORITY 3: Sync with AuthService current user data
      await _loadFromAuthService(contacts);

      // 🔥 PRIORITY 4: Sync with SocialService profile data
      await _loadFromSocialService(contacts);

      _emergencyContacts = contacts.where((contact) =>
      contact.isNotEmpty && EmergencyConfig.isValidPhilippineNumber(contact)
      ).toList();

      debugPrint('✅ EmergencyContactService: Loaded ${_emergencyContacts
          .length} emergency contacts with priority loading');

      // 🔥 NEW: Ensure data persistence across all storage systems
      if (_emergencyContacts.isNotEmpty) {
        await _ensureDataPersistence();
      }
    } catch (e) {
      debugPrint(
          'EmergencyContactService: Error loading emergency contacts: $e');
    }
  }

  /// 🔥 NEW: Load from userProfile box (highest priority)
  Future<void> _loadFromUserProfileBox(Set<String> contacts) async {
    try {
      if (!Hive.isBoxOpen('userProfile')) {
        await Hive.openBox('userProfile');
      }

      final userProfileBox = Hive.box('userProfile');
      final profileData = userProfileBox.get('profile');

      if (profileData != null) {
        Map<String, dynamic> data;

        if (profileData is Map) {
          data = Map<String, dynamic>.from(profileData);
        } else if (profileData is String) {
          try {
            data = Map<String, dynamic>.from(jsonDecode(profileData));
          } catch (e) {
            debugPrint(
                '⚠️ EmergencyContactService: Failed to decode userProfile JSON: $e');
            return;
          }
        } else {
          return;
        }

        // Check multiple field names for emergency contact
        final emergencyContact = data['emergencyContact'] ??
            data['emergencyNumber'] ??
            data['emergency_contact'] ??
            data['emergencyPhone'];

        if (emergencyContact != null && emergencyContact
            .toString()
            .isNotEmpty) {
          contacts.add(emergencyContact.toString());
          debugPrint(
              '✅ EmergencyContactService: Found emergency contact in userProfile: $emergencyContact');
        }
      }
    } catch (e) {
      debugPrint(
          '⚠️ EmergencyContactService: Error loading from userProfile box: $e');
    }
  }

  /// 🔥 NEW: Load from dedicated emergency contacts box
  Future<void> _loadFromEmergencyContactsBox(Set<String> contacts) async {
    try {
      // 🔥 CRITICAL FIX: Check if box is still open before accessing
      if (_emergencyContactsBox != null && _emergencyContactsBox!.isOpen) {
        contacts.addAll(_emergencyContactsBox!.values);
        if (_emergencyContactsBox!.values.isNotEmpty) {
          debugPrint(
              '✅ EmergencyContactService: Found ${_emergencyContactsBox!.values
                  .length} contacts in emergency box');
        }
      } else if (_emergencyContactsBox != null) {
        debugPrint(
            '⚠️ EmergencyContactService: Emergency contacts box is closed, skipping');
      }
    } catch (e) {
      debugPrint(
          '⚠️ EmergencyContactService: Error loading from emergency box: $e');
    }
  }

  /// 🔥 NEW: Load from AuthService current user
  Future<void> _loadFromAuthService(Set<String> contacts) async {
    try {
      final authService = AuthService();
      if (authService.currentUser?.emergencyContact != null &&
          authService.currentUser!.emergencyContact!.isNotEmpty) {
        contacts.add(authService.currentUser!.emergencyContact!);
        debugPrint(
            '✅ EmergencyContactService: Found emergency contact in AuthService: ${authService
                .currentUser!.emergencyContact}');
      }
    } catch (e) {
      debugPrint(
          '⚠️ EmergencyContactService: Error loading from AuthService: $e');
    }
  }

  /// 🔥 NEW: Load from SocialService profile
  Future<void> _loadFromSocialService(Set<String> contacts) async {
    try {
      final socialService = SocialService();
      if (socialService.currentProfile?.emergencyContact != null &&
          socialService.currentProfile!.emergencyContact!.isNotEmpty) {
        contacts.add(socialService.currentProfile!.emergencyContact!);
        debugPrint(
            '✅ EmergencyContactService: Found emergency contact in SocialService: ${socialService
                .currentProfile!.emergencyContact}');
      }
    } catch (e) {
      debugPrint(
          '⚠️ EmergencyContactService: Error loading from SocialService: $e');
    }
  }

  /// 🔥 NEW: Ensure data persistence across all storage systems
  Future<void> _ensureDataPersistence() async {
    try {
      if (_emergencyContacts.isEmpty) return;

      final primaryContact = _emergencyContacts.first;
      debugPrint(
          '🔧 EmergencyContactService: Ensuring persistence of primary contact: $primaryContact');

      // 1. Ensure it's in userProfile box
      await _saveToUserProfileBox(primaryContact, null);

      // 2. Ensure it's in emergency contacts box (with closed box check)
      try {
        if (_emergencyContactsBox != null) {
          if (_emergencyContactsBox!.isOpen &&
              !_emergencyContactsBox!.values.contains(primaryContact)) {
            await _emergencyContactsBox!.add(primaryContact);
          } else if (!_emergencyContactsBox!.isOpen) {
            debugPrint(
                '⚠️ EmergencyContactService: Emergency contacts box is closed, skipping add');
          }
        }
      } catch (e) {
        debugPrint(
            '⚠️ EmergencyContactService: Emergency box operation failed: $e');
        // Continue without this box operation
      }

      // 3. Sync to AuthService if available (async to prevent blocking)
      _syncToAuthServiceAsync(primaryContact);

      // 4. Sync to SocialService if available (async to prevent blocking)
      _syncToSocialServiceAsync(primaryContact);

      debugPrint(
          '✅ EmergencyContactService: Data persistence ensured across all systems');
    } catch (e) {
      debugPrint(
          '❌ EmergencyContactService: Error ensuring data persistence: $e');
    }
  }

  /// 🔥 NEW: Async sync to AuthService to prevent blocking
  void _syncToAuthServiceAsync(String primaryContact) async {
    // 🔥 CRITICAL FIX: Prevent circular calls with AuthService
    if (_syncingWithAuthService) {
      debugPrint(
          '⏸️ EmergencyContactService: Auth sync already in progress, skipping...');
      return;
    }

    try {
      _syncingWithAuthService = true;

      final authService = AuthService();
      if (authService.currentUser != null &&
          authService.currentUser!.emergencyContact != primaryContact) {
        final updatedUser = authService.currentUser!.copyWith(
          emergencyContact: primaryContact,
          updatedAt: DateTime.now(),
        );
        await authService.updateCurrentUser(updatedUser);
        debugPrint('✅ EmergencyContactService: Synced to AuthService async');
      }
    } catch (e) {
      debugPrint(
          '⚠️ EmergencyContactService: Async AuthService sync failed: $e');
    } finally {
      _syncingWithAuthService = false;
    }
  }

  /// 🔥 NEW: Async sync to SocialService to prevent blocking
  void _syncToSocialServiceAsync(String primaryContact) async {
    try {
      final socialService = SocialService();
      if (socialService.currentProfile != null &&
          socialService.currentProfile!.emergencyContact != primaryContact) {
        final updatedProfile = socialService.currentProfile!.copyWith(
          emergencyContact: primaryContact,
          updatedAt: DateTime.now(),
        );
        await socialService.updateProfile(updatedProfile);
        debugPrint('✅ EmergencyContactService: Synced to SocialService async');
      }
    } catch (e) {
      debugPrint(
          '⚠️ EmergencyContactService: Async SocialService sync failed: $e');
    }
  }

  /// Get current emergency contacts
  List<String> get emergencyContacts => List.from(_emergencyContacts);

  /// 🔥 NEW: Public method to refresh data when app resumes or user navigates back
  Future<void> refreshEmergencyContacts() async {
    try {
      debugPrint(
          '🔄 EmergencyContactService: Refreshing emergency contacts data...');

      // Ensure service is initialized
      if (!_isInitialized) {
        await initialize();
      }

      // Force reload all data with priority loading
      await _loadLocalData();

      // Notify listeners of data changes
      notifyListeners();

      debugPrint(
          '✅ EmergencyContactService: Emergency contacts refreshed - ${_emergencyContacts
              .length} contacts available');

      // 🔥 NEW: Detailed debug logging
      if (_emergencyContacts.isNotEmpty) {
        debugPrint('📋 Current emergency contacts:');
        for (int i = 0; i < _emergencyContacts.length; i++) {
          final contact = _emergencyContacts[i];
          debugPrint('   ${i + 1}. $contact (Valid: ${EmergencyConfig
              .isValidPhilippineNumber(contact)})');
        }
      } else {
        debugPrint(
            '⚠️ No emergency contacts found - checking all storage locations...');
        await _debugEmergencyContactStorage();
      }
    } catch (e) {
      debugPrint(
          '❌ EmergencyContactService: Error refreshing emergency contacts: $e');
    }
  }

  /// 🔍 EmergencyContactService: DEBUG method - Check all storage locations for emergency contacts
  Future<void> _debugEmergencyContactStorage() async {
    try {
      debugPrint(
          '🔍 EmergencyContactService: DEBUG - Checking all storage locations');

      // Check userProfile box
      try {
        if (!Hive.isBoxOpen('userProfile')) {
          await Hive.openBox('userProfile');
        }
        final userProfileBox = Hive.box('userProfile');
        final profileData = userProfileBox.get('profile');
        if (profileData != null) {
          debugPrint('✅ Found userProfile data: ${profileData.runtimeType}');
          if (profileData is Map) {
            final emergencyContact = profileData['emergencyContact'] ??
                profileData['emergencyNumber'] ??
                profileData['emergency_contact'] ??
                profileData['emergencyPhone'];
            debugPrint('   emergencyContact field: $emergencyContact');
          }
        } else {
          debugPrint('❌ No userProfile data found');
        }
      } catch (e) {
        debugPrint('❌ Error checking userProfile: $e');
      }

      // Check emergency contacts box
      try {
        if (_emergencyContactsBox != null) {
          debugPrint(
              '✅ Emergency contacts box has ${_emergencyContactsBox!.values
                  .length} items');
          for (final contact in _emergencyContactsBox!.values) {
            debugPrint('   Box contact: $contact');
          }
        } else {
          debugPrint('❌ Emergency contacts box is null');
        }
      } catch (e) {
        debugPrint('❌ Error checking emergency contacts box: $e');
      }

      // Check AuthService
      try {
        final authService = AuthService();
        final currentUser = authService.currentUser;
        if (currentUser?.emergencyContact != null) {
          debugPrint('✅ AuthService emergency contact: ${currentUser!
              .emergencyContact}');
        } else {
          debugPrint('❌ No emergency contact in AuthService');
        }
      } catch (e) {
        debugPrint('❌ Error checking AuthService: $e');
      }

      // Check SocialService
      try {
        final socialService = SocialService();
        if (socialService.currentProfile?.emergencyContact != null) {
          debugPrint('✅ SocialService emergency contact: ${socialService
              .currentProfile!.emergencyContact}');
        } else {
          debugPrint('❌ No emergency contact in SocialService');
        }
      } catch (e) {
        debugPrint('❌ Error checking SocialService: $e');
      }

      debugPrint('🔍 EmergencyContactService: DEBUG - Storage check completed');
    } catch (e) {
      debugPrint('❌ Error in debug storage check: $e');
    }
  }

  /// 🔍 PUBLIC: Debug emergency contact storage for troubleshooting
  Future<void> debugEmergencyContactStorage() async {
    await _debugEmergencyContactStorage();
  }

  /// 🔥 NEW: Force sync emergency contact data to all storage systems
  Future<void> forceSyncToAllSystems(String emergencyContact) async {
    try {
      debugPrint(
          '🔧 EmergencyContactService: Force syncing contact to all systems: $emergencyContact');

      // Normalize the contact
      final normalizedContact = EmergencyConfig.normalizePhilippineNumber(
          emergencyContact);

      // 1. Save to userProfile box
      await _saveToUserProfileBox(normalizedContact, null);

      // 2. Save to emergency contacts box
      if (_emergencyContactsBox != null) {
        if (_emergencyContactsBox!.isOpen) {
          if (!_emergencyContactsBox!.values.contains(normalizedContact)) {
            await _emergencyContactsBox!.add(normalizedContact);
          }
        } else {
          debugPrint(
              '⚠️ EmergencyContactService: Emergency contacts box is closed, skipping add');
        }
      }

      // 3. Update local list if needed
      if (!_emergencyContacts.contains(normalizedContact)) {
        _emergencyContacts.insert(0, normalizedContact); // Add as primary
      }

      // 4. Sync to AuthService
      try {
        if (!_syncingWithAuthService) {
          _syncingWithAuthService = true;

          final authService = AuthService();
          if (authService.currentUser != null) {
            final updatedUser = authService.currentUser!.copyWith(
              emergencyContact: normalizedContact,
              updatedAt: DateTime.now(),
            );
            await authService.updateCurrentUser(updatedUser);
            debugPrint('✅ EmergencyContactService: Synced to AuthService');
          }
        } else {
          debugPrint(
              '⏸️ EmergencyContactService: Skipping AuthService sync (already in progress)');
        }
      } catch (e) {
        debugPrint('⚠️ EmergencyContactService: AuthService sync failed: $e');
      } finally {
        _syncingWithAuthService = false;
      }

      // 5. Sync to SocialService
      try {
        final socialService = SocialService();
        if (socialService.currentProfile != null) {
          final updatedProfile = socialService.currentProfile!.copyWith(
            emergencyContact: normalizedContact,
            updatedAt: DateTime.now(),
          );
          await socialService.updateProfile(updatedProfile);
          debugPrint('✅ EmergencyContactService: Synced to SocialService');
        }
      } catch (e) {
        debugPrint('⚠️ EmergencyContactService: SocialService sync failed: $e');
      }

      notifyListeners();
      debugPrint(
          '✅ EmergencyContactService: Force sync completed to all systems');
    } catch (e) {
      debugPrint('❌ EmergencyContactService: Error in force sync: $e');
    }
  }

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Get primary emergency contact (first in list)
  String? get primaryEmergencyContact =>
      _emergencyContacts.isNotEmpty ? _emergencyContacts.first : null;

  /// Sync emergency contact for a specific user (used by AuthService)
  Future<bool> syncContact({
    required String userId,
    required String emergencyContact,
  }) async {
    try {
      if (!_isInitialized) await initialize();

      // Validate the contact
      if (!EmergencyConfig.isValidPhilippineNumber(emergencyContact)) {
        if (kDebugMode) {
          print(
              'EmergencyContactService: Invalid phone number format: $emergencyContact');
        }
        return false;
      }

      // Normalize the phone number
      final normalizedContact = EmergencyConfig.normalizePhilippineNumber(
          emergencyContact);

      // Add to our emergency contacts if not already present
      if (!_emergencyContacts.contains(normalizedContact)) {
        await addEmergencyContact(normalizedContact);
        if (kDebugMode) {
          print(
              'EmergencyContactService: Synced new emergency contact for user $userId: $normalizedContact');
        }
      } else {
        if (kDebugMode) {
          print(
              'EmergencyContactService: Emergency contact already synced for user $userId: $normalizedContact');
        }
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print(
            'EmergencyContactService: Error syncing contact for user $userId: $e');
      }
      return false;
    }
  }

  /// Update emergency contact everywhere in the app
  Future<bool> updateEmergencyContact({
    required String newContact,
    AuthService? authService,
    SocialService? socialService,
  }) async {
    try {
      if (!_isInitialized) await initialize();

      // Validate the new contact
      if (!EmergencyConfig.isValidPhilippineNumber(newContact)) {
        if (kDebugMode) {
          print(
              'EmergencyContactService: Invalid phone number format: $newContact');
        }
        return false;
      }

      // Normalize the phone number
      final normalizedContact = EmergencyConfig.normalizePhilippineNumber(
          newContact);

      // Update in Hive box
      if (_emergencyContactsBox != null) {
        if (_emergencyContactsBox!.isOpen) {
          await _emergencyContactsBox!.clear();
          await _emergencyContactsBox!.add(normalizedContact);
        } else {
          debugPrint(
              '⚠️ EmergencyContactService: Emergency contacts box is closed, skipping update');
        }
      }

      // Update local list
      _emergencyContacts = [normalizedContact];

      // 🔥 PERSISTENCE FIX: Save to userProfile box for reliable startup loading
      await _saveToUserProfileBox(normalizedContact, authService);

      // Update in User model via AuthService
      if (authService != null && authService.currentUser != null &&
          !_syncingWithAuthService) {
        try {
          _syncingWithAuthService = true;

          final updatedUser = authService.currentUser!.copyWith(
            emergencyContact: normalizedContact,
            updatedAt: DateTime.now(),
          );
          await authService.updateCurrentUser(updatedUser);
          if (kDebugMode) {
            print(
                'EmergencyContactService: Updated User model with new contact');
          }
        } catch (e) {
          if (kDebugMode) {
            print('EmergencyContactService: Error updating User model: $e');
          }
        } finally {
          _syncingWithAuthService = false;
        }
      } else if (_syncingWithAuthService) {
        if (kDebugMode) {
          print(
              'EmergencyContactService: Skipping User model update (already syncing with AuthService)');
        }
      }

      // Update in Profile model via SocialService
      if (socialService != null && socialService.currentProfile != null) {
        final updatedProfile = socialService.currentProfile!.copyWith(
          emergencyContact: normalizedContact,
          updatedAt: DateTime.now(),
        );
        await socialService.updateProfile(updatedProfile);
        if (kDebugMode) {
          print(
              'EmergencyContactService: Updated Profile model with new contact');
        }
      }

      // Notify listeners
      notifyListeners();

      if (kDebugMode) {
        print(
            'EmergencyContactService: Successfully updated emergency contact to: $normalizedContact');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('EmergencyContactService: Error updating emergency contact: $e');
      }
      return false;
    }
  }

  /// 🔥 NEW: Save emergency contact to userProfile box for reliable persistence
  Future<void> _saveToUserProfileBox(String emergencyContact,
      AuthService? authService) async {
    try {
      // 🔥 CRITICAL FIX: Check if box is open before accessing
      if (!Hive.isBoxOpen('userProfile')) {
        try {
          await Hive.openBox('userProfile');
        } catch (e) {
          debugPrint(
              '⚠️ EmergencyContactService: Could not open userProfile box: $e');
          return;
        }
      }

      // 🔥 CRITICAL FIX: Verify box is still open before operations
      Box? userProfileBox;
      try {
        userProfileBox = Hive.box('userProfile');
        if (!userProfileBox.isOpen) {
          debugPrint(
              '⚠️ EmergencyContactService: userProfile box is closed, skipping save');
          return;
        }
      } catch (e) {
        debugPrint(
            '⚠️ EmergencyContactService: Error accessing userProfile box: $e');
        return;
      }

      // Get existing profile data or create new
      Map<String, dynamic> profileData;
      try {
        final existingProfile = userProfileBox.get('profile');

        if (existingProfile is Map) {
          profileData = Map<String, dynamic>.from(existingProfile);
        } else if (existingProfile is String) {
          try {
            profileData =
            Map<String, dynamic>.from(jsonDecode(existingProfile));
          } catch (e) {
            profileData = <String, dynamic>{};
          }
        } else {
          profileData = <String, dynamic>{};
        }
      } catch (e) {
        debugPrint(
            '⚠️ EmergencyContactService: Error reading profile data: $e');
        profileData = <String, dynamic>{};
      }

      // Update with new emergency contact data
      profileData['emergencyContact'] = emergencyContact;
      profileData['emergencyNumber'] =
          emergencyContact; // Alternative field name
      profileData['updatedAt'] = DateTime.now().toIso8601String();

      // Include user data if available
      if (authService?.currentUser != null) {
        final user = authService!.currentUser!;
        profileData['displayName'] = user.displayName;
        profileData['email'] = user.email;
        profileData['phoneNumber'] = user.phoneNumber ?? '';
        profileData['phone'] = user.phoneNumber ?? ''; // Alternative field name
        profileData['firebaseUid'] = user.firebaseUid;
      }

      // 🔥 CRITICAL FIX: Save with closed box check
      try {
        if (userProfileBox.isOpen) {
          await userProfileBox.put('profile', profileData);
          if (kDebugMode) {
            print(
                '✅ EmergencyContactService: Saved to userProfile box for persistent loading');
          }
        } else {
          debugPrint(
              '⚠️ EmergencyContactService: userProfile box closed during save operation');
        }
      } catch (e) {
        if (e.toString().contains('Box has already been closed')) {
          debugPrint(
              '⚠️ EmergencyContactService: userProfile box was closed during save');
        } else {
          debugPrint(
              '⚠️ EmergencyContactService: Error saving to userProfile box: $e');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print(
            '⚠️ EmergencyContactService: Error saving to userProfile box: $e');
      }
    }
  }

  /// Update multiple emergency contacts
  Future<bool> updateEmergencyContacts({
    required List<String> newContacts,
    AuthService? authService,
    SocialService? socialService,
  }) async {
    try {
      if (!_isInitialized) await initialize();

      // Validate and normalize all contacts
      final validContacts = <String>[];
      for (final contact in newContacts) {
        if (EmergencyConfig.isValidPhilippineNumber(contact)) {
          validContacts.add(EmergencyConfig.normalizePhilippineNumber(contact));
        }
      }

      if (validContacts.isEmpty) {
        if (kDebugMode) {
          print('EmergencyContactService: No valid contacts provided');
        }
        return false;
      }

      // Update in Hive box
      if (_emergencyContactsBox != null) {
        if (_emergencyContactsBox!.isOpen) {
          await _emergencyContactsBox!.clear();
          for (final contact in validContacts) {
            await _emergencyContactsBox!.add(contact);
          }
        } else {
          debugPrint(
              '⚠️ EmergencyContactService: Emergency contacts box is closed, skipping update');
        }
      }

      // Update local list
      _emergencyContacts = validContacts;

      // Update primary contact in User model
      if (authService != null && authService.currentUser != null &&
          validContacts.isNotEmpty) {
        final updatedUser = authService.currentUser!.copyWith(
          emergencyContact: validContacts.first,
        );
        await authService.updateCurrentUser(updatedUser);
      }

      // Update primary contact in Profile model
      if (socialService != null && socialService.currentProfile != null &&
          validContacts.isNotEmpty) {
        final updatedProfile = socialService.currentProfile!.copyWith(
          emergencyContact: validContacts.first,
          updatedAt: DateTime.now(),
        );
        await socialService.updateProfile(updatedProfile);
      }

      // Notify listeners
      notifyListeners();

      if (kDebugMode) {
        print('EmergencyContactService: Successfully updated ${validContacts
            .length} emergency contacts');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('EmergencyContactService: Error updating emergency contacts: $e');
      }
      return false;
    }
  }

  /// Add an additional emergency contact
  Future<bool> addEmergencyContact(String newContact) async {
    try {
      if (!_isInitialized) await initialize();

      if (!EmergencyConfig.isValidPhilippineNumber(newContact)) {
        return false;
      }

      final normalizedContact = EmergencyConfig.normalizePhilippineNumber(
          newContact);

      // Check if contact already exists
      if (_emergencyContacts.contains(normalizedContact)) {
        if (kDebugMode) {
          print(
              'EmergencyContactService: Contact already exists: $normalizedContact');
        }
        return true; // Not an error, just already exists
      }

      // Add to Hive box
      if (_emergencyContactsBox != null) {
        if (_emergencyContactsBox!.isOpen) {
          await _emergencyContactsBox!.add(normalizedContact);
        } else {
          debugPrint(
              '⚠️ EmergencyContactService: Emergency contacts box is closed, skipping add');
        }
      }

      // Add to local list
      _emergencyContacts.add(normalizedContact);

      // Notify listeners
      notifyListeners();

      if (kDebugMode) {
        print(
            'EmergencyContactService: Added emergency contact: $normalizedContact');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('EmergencyContactService: Error adding emergency contact: $e');
      }
      return false;
    }
  }

  /// Remove an emergency contact
  Future<bool> removeEmergencyContact(String contactToRemove, {
    AuthService? authService,
    SocialService? socialService,
  }) async {
    try {
      if (!_isInitialized) await initialize();

      final normalizedContact = EmergencyConfig.normalizePhilippineNumber(
          contactToRemove);

      // Remove from Hive box
      if (_emergencyContactsBox != null) {
        if (_emergencyContactsBox!.isOpen) {
          final keys = _emergencyContactsBox!.keys.toList();
          for (final key in keys) {
            final contact = _emergencyContactsBox!.get(key);
            if (contact == normalizedContact) {
              await _emergencyContactsBox!.delete(key);
              break;
            }
          }
        } else {
          debugPrint(
              '⚠️ EmergencyContactService: Emergency contacts box is closed, skipping remove');
        }
      }

      // Remove from local list
      _emergencyContacts.remove(normalizedContact);

      // 🔥 NEW: Sync removal to other services
      if (_emergencyContacts.isNotEmpty) {
        // If we still have contacts, update with the new primary
        final newPrimary = _emergencyContacts.first;

        if (authService != null && authService.currentUser != null) {
          final updatedUser = authService.currentUser!.copyWith(
            emergencyContact: newPrimary,
            updatedAt: DateTime.now(),
          );
          await authService.updateCurrentUser(updatedUser);
        }

        if (socialService != null && socialService.currentProfile != null) {
          final updatedProfile = socialService.currentProfile!.copyWith(
            emergencyContact: newPrimary,
            updatedAt: DateTime.now(),
          );
          await socialService.updateProfile(updatedProfile);
        }
      } else {
        // If no contacts left, clear from other services
        if (authService != null && authService.currentUser != null) {
          final updatedUser = authService.currentUser!.copyWith(
            emergencyContact: null,
            updatedAt: DateTime.now(),
          );
          await authService.updateCurrentUser(updatedUser);
        }

        if (socialService != null && socialService.currentProfile != null) {
          final updatedProfile = socialService.currentProfile!.copyWith(
            emergencyContact: null,
            updatedAt: DateTime.now(),
          );
          await socialService.updateProfile(updatedProfile);
        }
      }

      // Notify listeners
      notifyListeners();

      if (kDebugMode) {
        print(
            'EmergencyContactService: Removed emergency contact: $normalizedContact');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('EmergencyContactService: Error removing emergency contact: $e');
      }
      return false;
    }
  }

  /// Sync emergency contacts from User and Profile models
  Future<void> syncFromUserAndProfile({
    AuthService? authService,
    SocialService? socialService,
  }) async {
    try {
      if (!_isInitialized) await initialize();

      final contactsToSync = <String>{};

      // Get from User model
      if (authService?.currentUser?.emergencyContact != null) {
        contactsToSync.add(authService!.currentUser!.emergencyContact!);
      }

      // Get from Profile model
      if (socialService?.currentProfile?.emergencyContact != null) {
        contactsToSync.add(socialService!.currentProfile!.emergencyContact!);
      }

      // Add existing contacts
      contactsToSync.addAll(_emergencyContacts);

      // Filter and normalize
      final validContacts = contactsToSync
          .where((contact) => EmergencyConfig.isValidPhilippineNumber(contact))
          .map((contact) => EmergencyConfig.normalizePhilippineNumber(contact))
          .toList();

      if (validContacts.isNotEmpty) {
        await updateEmergencyContacts(
          newContacts: validContacts,
          authService: authService,
          socialService: socialService,
        );
      }

      if (kDebugMode) {
        print('EmergencyContactService: Synced ${validContacts
            .length} contacts from User and Profile models');
      }
    } catch (e) {
      if (kDebugMode) {
        print('EmergencyContactService: Error syncing contacts: $e');
      }
    }
  }

  /// Get emergency contacts formatted for SMS service
  List<String> getEmergencyContactsForSMS() {
    return _emergencyContacts.isNotEmpty ? _emergencyContacts : EmergencyConfig
        .getDefaultEmergencyContacts();
  }

  /// Get test emergency contacts (for development/testing)
  List<String> getTestEmergencyContacts() {
    return EmergencyConfig.getTestEmergencyContacts();
  }

  /// Clear all emergency contacts
  Future<void> clearAllEmergencyContacts() async {
    try {
      if (!_isInitialized) await initialize();

      // Clear Hive box
      if (_emergencyContactsBox != null) {
        if (_emergencyContactsBox!.isOpen) {
          await _emergencyContactsBox!.clear();
        } else {
          debugPrint(
              '⚠️ EmergencyContactService: Emergency contacts box is closed, skipping clear');
        }
      }

      // Clear local list
      _emergencyContacts.clear();

      // Notify listeners
      notifyListeners();

      if (kDebugMode) {
        print('EmergencyContactService: Cleared all emergency contacts');
      }
    } catch (e) {
      if (kDebugMode) {
        print('EmergencyContactService: Error clearing emergency contacts: $e');
      }
    }
  }

  /// Get contact statistics
  Map<String, dynamic> getContactStatistics() {
    return {
      'totalContacts': _emergencyContacts.length,
      'hasContacts': _emergencyContacts.isNotEmpty,
      'primaryContact': primaryEmergencyContact,
      'allContacts': emergencyContacts,
      'isInitialized': _isInitialized,
    };
  }

  /// 🔥 NEW: Make a contact the primary emergency contact
  Future<bool> makePrimaryContact({
    required String contact,
    AuthService? authService,
    SocialService? socialService,
  }) async {
    try {
      if (!_isInitialized) await initialize();

      final normalizedContact = EmergencyConfig.normalizePhilippineNumber(
          contact);

      // Check if contact exists in our list
      if (!_emergencyContacts.contains(normalizedContact)) {
        if (kDebugMode) {
          print(
              'EmergencyContactService: Contact not found in list: $normalizedContact');
        }
        return false;
      }

      // Move contact to first position (making it primary)
      _emergencyContacts.remove(normalizedContact);
      _emergencyContacts.insert(0, normalizedContact);

      // Update Hive box with new order
      if (_emergencyContactsBox != null) {
        if (_emergencyContactsBox!.isOpen) {
          await _emergencyContactsBox!.clear();
          for (final contact in _emergencyContacts) {
            await _emergencyContactsBox!.add(contact);
          }
        } else {
          debugPrint(
              '⚠️ EmergencyContactService: Emergency contacts box is closed, skipping reorder');
        }
      }

      // Update primary contact in other services
      if (authService != null && authService.currentUser != null) {
        final updatedUser = authService.currentUser!.copyWith(
          emergencyContact: normalizedContact,
          updatedAt: DateTime.now(),
        );
        await authService.updateCurrentUser(updatedUser);
      }

      if (socialService != null && socialService.currentProfile != null) {
        final updatedProfile = socialService.currentProfile!.copyWith(
          emergencyContact: normalizedContact,
          updatedAt: DateTime.now(),
        );
        await socialService.updateProfile(updatedProfile);
      }

      // Notify listeners
      notifyListeners();

      if (kDebugMode) {
        print(
            'EmergencyContactService: Made primary contact: $normalizedContact');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('EmergencyContactService: Error making primary contact: $e');
      }
      return false;
    }
  }

  /// Validate emergency contact format
  static bool isValidEmergencyContact(String contact) {
    return EmergencyConfig.isValidPhilippineNumber(contact);
  }

  /// Format emergency contact for display
  static String formatEmergencyContactForDisplay(String contact) {
    final normalized = EmergencyConfig.normalizePhilippineNumber(contact);

    // Format as: 0917 123 4567
    if (normalized.length == 11 && normalized.startsWith('09')) {
      return '${normalized.substring(0, 4)} ${normalized.substring(
          4, 7)} ${normalized.substring(7)}';
    }

    return normalized;
  }
}