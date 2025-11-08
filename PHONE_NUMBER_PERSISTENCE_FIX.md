# Phone Number Persistence Fix

## Issue Description

Based on the Flutter logs, there was an issue where user phone numbers were being lost after profile
updates. The logs showed:

```
I/flutter (20521): 🔄 AuthService: Updating current user profile...
I/flutter (20521):    - Phone Number: 
I/flutter (20521):    - Emergency Contact: 09676748338
```

The emergency contact was properly saved and persisted, but the phone number field was empty despite
being entered during registration.

## Root Cause Analysis

The issue was identified in the `lib/screens/social/profile_screen.dart` file in the profile update
logic. When users updated their social profile, the following problematic code was setting phone
numbers to `null` when the input field was empty:

```dart
// PROBLEMATIC CODE (FIXED)
phoneNumber: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
emergencyContact: _emergencyContactController.text.trim().isEmpty ? null : _emergencyContactController.text.trim(),
```

This meant that if a user edited their profile but left the phone number field empty (or it didn't
pre-populate correctly), the existing phone number would be overwritten with `null`.

## Solution Applied

### 1. Fixed Profile Update Logic (ProfileScreen)

Modified the `_saveProfile()` method in `lib/screens/social/profile_screen.dart`:

```dart
// 🔥 FIXED CODE
final newPhoneNumber = _phoneController.text.trim();
final newEmergencyContact = _emergencyContactController.text.trim();

final updatedProfile = currentProfile.copyWith(
  displayName: _displayNameController.text.trim(),
  bio: _bioController.text.trim(),
  // 🔥 CRITICAL FIX: Only update phone number if new value is provided, otherwise keep existing
  phoneNumber: newPhoneNumber.isNotEmpty ? newPhoneNumber : currentProfile.phoneNumber,
  // 🔥 CRITICAL FIX: Only update emergency contact if new value is provided, otherwise keep existing  
  emergencyContact: newEmergencyContact.isNotEmpty ? newEmergencyContact : currentProfile.emergencyContact,
  updatedAt: DateTime.now(),
);
```

### 2. Fixed Profile Creation Logic

Also fixed the `_createProfile()` method to preserve data from AuthService:

```dart
// 🔥 FIX: Preserve existing phone number and emergency contact from AuthService if fields are empty
final newPhoneNumber = _phoneController.text.trim();
final newEmergencyContact = _emergencyContactController.text.trim();

// Use existing data from AuthService if form fields are empty
final finalPhoneNumber = newPhoneNumber.isNotEmpty 
    ? newPhoneNumber 
    : authService.currentUser?.phoneNumber;
final finalEmergencyContact = newEmergencyContact.isNotEmpty 
    ? newEmergencyContact 
    : authService.currentUser?.emergencyContact;
```

### 3. Improved Data Loading Logic

Enhanced the `_loadProfileData()` method to better pre-populate fields:

```dart
// 🔥 IMPROVED: Use profile data first, then fallback to AuthService data
_phoneController.text = profile.phoneNumber?.isNotEmpty == true 
    ? profile.phoneNumber! 
    : authService.currentUser?.phoneNumber ?? '';
_emergencyContactController.text = profile.emergencyContact?.isNotEmpty == true 
    ? profile.emergencyContact! 
    : authService.currentUser?.emergencyContact ?? '';
```

### 4. Added Debug Logging

Added comprehensive debug logging to `AuthService.updateProfile()` method to track phone number
changes:

```dart
// 🔥 NEW: Debug phone number changes
print('📱 Phone number changes:');
print('   - Previous: ${_currentUser?.phoneNumber ?? "null"}');
print('   - New: ${updatedUser.phoneNumber ?? "null"}');
if (_currentUser?.phoneNumber != updatedUser.phoneNumber) {
  print('   - ⚠️ PHONE NUMBER CHANGED!');
  if (updatedUser.phoneNumber == null || updatedUser.phoneNumber!.isEmpty) {
    print('   - ❌ PHONE NUMBER IS BEING CLEARED!');
  }
}
```

## Prevention Strategy

The key principle implemented is **preserve existing data when form fields are empty**:

1. ✅ **Only update fields that have new values**
2. ✅ **Keep existing values when form fields are empty**
3. ✅ **Pre-populate forms with existing data from AuthService**
4. ✅ **Add debug logging to track data changes**
5. ✅ **Validate data persistence across profile updates**

## Testing

To verify the fix:

1. Create a new user account with phone number during registration
2. Go to profile screen and edit other fields (like bio) without touching phone number
3. Save the profile
4. Check that phone number is still preserved in logs and UI

The logs should now show:
```
I/flutter (20521):    - Phone Number: [the actual phone number]
I/flutter (20521):    - Emergency Contact: 09676748338  
```

## Files Modified

1. `lib/screens/social/profile_screen.dart` - Fixed profile update and creation logic
2. `lib/api/auth_service.dart` - Added debug logging for phone number tracking
3. `PHONE_NUMBER_PERSISTENCE_FIX.md` - This documentation file

## Summary

The issue was caused by profile update logic that would overwrite existing phone numbers with `null`
when form fields were empty. The fix ensures that existing data is preserved when users update their
profiles, following the principle of only updating fields that have new values provided by the user.