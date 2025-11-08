# Centralized Emergency Contacts System

## Overview

The QRide Safety App now features a **centralized emergency contact management system** that ensures
when a user updates their emergency contact number, it automatically propagates across ALL features
of the app - including SMS messages, user profiles, emergency alerts, and all related functionality.

## Problem Solved

**Before**: Emergency contact numbers were scattered across different parts of the app:

- User model had one contact
- Profile model had another
- SMS service used hardcoded test numbers
- Different screens showed different contacts
- Updates in one place didn't reflect in others

**After**: All emergency contacts are managed centrally and synchronized automatically across the
entire app.

## Architecture

### Core Components

1. **`EmergencyConfig`** (`lib/config/emergency_config.dart`)
    - Centralized configuration for all emergency numbers
    - Philippine carrier SMS service numbers
    - Emergency service hotlines (911, 117, etc.)
    - Message templates
    - Phone number validation and formatting

2. **`EmergencyContactService`** (`lib/api/emergency_contact_service.dart`)
    - Central service managing all emergency contacts
    - Automatically syncs across User model, Profile model, and SMS service
    - Provides validation, formatting, and storage
    - Notifies all listeners when contacts change

3. **Updated SMS Service** (`lib/api/sms_service.dart`)
    - Now uses centralized emergency contacts
    - Falls back to default contacts if none configured
    - Uses standardized message templates

4. **Enhanced Emergency Contacts Screen** (`lib/screens/settings/emergency_contacts_screen.dart`)
    - Complete UI for managing multiple emergency contacts
    - Add, edit, delete, and reorder contacts
    - Real-time sync across all app features
    - Test SMS functionality

### Data Flow

```
User Updates Contact → EmergencyContactService → 
├── User Model (AuthService)
├── Profile Model (SocialService)  
├── SMS Service
├── All Emergency Features
└── UI Updates (Real-time)
```

## Features

### 1. **Multi-Contact Support**

- Users can now add multiple emergency contacts
- Primary contact syncs with User and Profile models
- All contacts receive SMS alerts

### 2. **Real-Time Synchronization**

When a user updates their emergency contact:

- ✅ User model is updated immediately
- ✅ Profile model is synchronized
- ✅ SMS service uses new numbers
- ✅ All UI screens update in real-time
- ✅ Changes persist across app restarts

### 3. **Philippine Number Validation**

- Validates Philippine mobile number formats
- Supports: `09XXXXXXXXX`, `+639XXXXXXXXX`, `63XXXXXXXXX`
- Auto-normalizes to standard format (`09XXXXXXXXX`)
- Works with Globe, Smart, TNT, DITO, Sun Cellular

### 4. **Smart Contact Management**

- Primary contact (first in list) syncs everywhere
- Easy reordering with "Make Primary" option
- Contact formatting for display: `0917 123 4567`
- Duplicate prevention

### 5. **Enhanced SMS Testing**

- Test SMS sends to ALL emergency contacts
- Shows detailed results for each contact
- Uses real SMS service (not simulation)
- Displays formatted contact list in results

## Configuration

### Emergency Service Numbers

All Philippine emergency service numbers are centralized in `EmergencyConfig`:

```dart
// National emergency services
static const String nationalEmergency = '911';
static const String policeEmergency = '117'; 
static const String fireEmergency = '116';
static const String redCrossEmergency = '143';
// ... more services
```

### Carrier SMS Numbers

Carrier-specific SMS service numbers are automatically configured:

```dart
// Globe: 8080, Smart/TNT: 214, DITO: 155, Sun: 123
EmergencyConfig.getSMSServiceNumber('globe', 'balance') // Returns: '8080'
```

### Default/Test Contacts

For testing and fallback scenarios:

```dart
// These numbers are used when no user contacts are configured
static const List<String> defaultEmergencyContacts = [
  '09171234567', // Sample Globe number
  '09287654321', // Sample Smart number
  '09951234567', // Sample DITO number
];
```

**⚠️ IMPORTANT**: Update these numbers to real emergency contacts for production!

## Usage Examples

### For Developers

#### Getting Emergency Contacts

```dart
final emergencyService = Provider.of<EmergencyContactService>(context);
final contacts = emergencyService.getEmergencyContactsForSMS();
```

#### Updating Emergency Contact

```dart
final success = await emergencyService.updateEmergencyContact(
  newContact: '09171234567',
  authService: authService,
  socialService: socialService,
);
```

#### Adding Multiple Contacts

```dart
await emergencyService.updateEmergencyContacts(
  newContacts: ['09171234567', '09287654321'],
  authService: authService,
  socialService: socialService,
);
```

### For Users

1. **Open Settings** → **Emergency Contacts**
2. **Add/Update Contact**: Enter Philippine mobile number
3. **Manage Multiple Contacts**: Add more contacts using the + button
4. **Set Primary Contact**: Use menu to make any contact primary
5. **Test SMS**: Verify all contacts receive test messages
6. **Real-Time Updates**: Changes apply immediately across the app

## Technical Implementation

### Hive Storage

- Emergency contacts stored in dedicated Hive box: `emergency_contacts`
- Automatic persistence across app sessions
- Offline-first architecture

### Provider Integration

```dart
// In main.dart
ChangeNotifierProvider(create: (_) => EmergencyContactService()),
```

### Validation & Formatting

```dart
// Validation
EmergencyConfig.isValidPhilippineNumber('09171234567') // true

// Formatting for display
EmergencyContactService.formatEmergencyContactForDisplay('09171234567')
// Returns: "0917 123 4567"

// Normalization
EmergencyConfig.normalizePhilippineNumber('+639171234567')
// Returns: "09171234567"
```

## Benefits

### For Users

- ✅ **Single Point of Update**: Change contact once, updates everywhere
- ✅ **Multiple Contacts**: Add family, friends, colleagues
- ✅ **Reliable SMS**: Proper Philippine carrier integration
- ✅ **Clear Testing**: Verify contacts work before emergencies
- ✅ **No Sync Issues**: Real-time updates across all features

### For Developers

- ✅ **Centralized Management**: One service handles all contacts
- ✅ **Easy Integration**: Simple API for other features
- ✅ **Consistent Validation**: Standard number formatting
- ✅ **Automatic Sync**: No manual synchronization needed
- ✅ **Extensible**: Easy to add new emergency features

### For Operations

- ✅ **Easy Configuration**: Update emergency numbers in one file
- ✅ **Carrier Flexibility**: Support for all Philippine carriers
- ✅ **Production Ready**: Real emergency service integration
- ✅ **Debugging Support**: Comprehensive logging
- ✅ **Maintenance**: Centralized number management

## Production Deployment

### Before Going Live

1. **Update Default Contacts** in `EmergencyConfig`:
   ```dart
   static const List<String> defaultEmergencyContacts = [
     '911',        // National Emergency
     '117',        // Police Emergency  
     '09XXXXXXXXX', // Your organization's emergency line
   ];
   ```

2. **Configure Test Contacts** for your organization:
   ```dart
   static const List<String> testEmergencyContacts = [
     '09XXXXXXXXX', // Your test number
     '09XXXXXXXXX', // Backup test number
   ];
   ```

3. **Test All Carriers**:
    - Globe: Verify SMS works with test numbers
    - Smart/TNT: Test SMS delivery
    - DITO: Confirm SMS functionality
    - Sun: Validate SMS service

### Monitoring

The system provides comprehensive statistics:

```dart
final stats = emergencyService.getContactStatistics();
// Returns: totalContacts, hasContacts, primaryContact, etc.
```

## Troubleshooting

### Common Issues

**Issue**: Emergency contact not updating in profile
**Solution**: Ensure both `authService` and `socialService` are passed to update methods

**Issue**: SMS not sending to new contacts
**Solution**: Emergency contacts automatically propagate to SMS service - no action needed

**Issue**: Invalid phone number error
**Solution**: Use Philippine mobile format: `09XXXXXXXXX` or `+639XXXXXXXXX`

**Issue**: Contact appears in some places but not others
**Solution**: Use `EmergencyContactService.syncFromUserAndProfile()` to force sync

### Debug Information

Enable debug logging to see contact synchronization:

```dart
if (kDebugMode) {
  print('EmergencyContactService: Updated contact to: $normalizedContact');
}
```

## Future Enhancements

### Planned Features

- 🔄 Cloud backup of emergency contacts
- 📧 Email emergency notifications
- 🌍 Location-based emergency services
- 📞 Direct emergency calling integration
- 👥 Emergency contact groups
- 🔄 Import from phone contacts

### Integration Opportunities

- Healthcare provider integration
- Insurance company notification
- Company/organization emergency protocols
- Government emergency alert systems
- IoT device integration (smartwatches, etc.)

## Conclusion

The centralized emergency contact system ensures that **when users update their emergency number, it
changes EVERYWHERE in the app** - from SMS messages to user profiles to emergency alerts. This
provides a seamless, reliable, and user-friendly emergency contact management experience that works
with all Philippine mobile carriers and follows local emergency service protocols.

**Key Takeaway**: One update → Universal change → Better safety for all users.