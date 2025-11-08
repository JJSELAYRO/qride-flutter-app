# User Registration to Admin Panel Sync

## Overview

When users create accounts in the QRide mobile app, they automatically appear in the admin panel's
User Management section. This document explains how this synchronization works.

## How It Works

### 1. User Registration Process

When a user registers via `signUpWithEmail()` in the QRide mobile app:

1. **Firebase Authentication**: Creates a Firebase user account
2. **Local Storage**: Saves user data locally using Hive for offline functionality
3. **Social Profile**: Creates a social profile for QR code features
4. **Multi-Collection Sync**: Saves user data to **three** Firestore collections for comprehensive
   tracking

### 2. Firestore Collections

User data is automatically saved to multiple Firestore collections:

#### `profiles` Collection

- **Purpose**: Social features (QR codes, friend requests)
- **Used by**: SocialService in mobile app
- **Fields**: `realName`, `email`, `phone`, `emergencyNumber`, `createdAt`, `status`

#### `users` Collection

- **Purpose**: Admin panel user management
- **Used by**: Admin web dashboard
- **Fields**: `displayName`, `email`, `phoneNumber`, `emergencyContact`, `isActive`, `accountType`,
  `registrationMethod`, `createdAt`, `lastLoginAt`

#### `community` Collection

- **Purpose**: Community analytics and comprehensive tracking
- **Used by**: Analytics and reporting
- **Fields**: `displayName`, `email`, `phoneNumber`, `membershipType`, `joinedAt`, `source`,
  `platform`

### 3. Admin Panel Integration

The admin panel (`web-admin/lib/screens/users_screen.dart`) loads users from all collections:

```dart
// Load from profiles collection (main SocialService users)
final profilesSnapshot = await FirebaseFirestore.instance
    .collection('profiles')
    .orderBy('createdAt', descending: true)
    .get();

// Load from users collection (AuthService users)  
final usersSnapshot = await FirebaseFirestore.instance
    .collection('users')
    .orderBy('createdAt', descending: true)
    .get();

// Load from community collection (additional tracking)
final communitySnapshot = await FirebaseFirestore.instance
    .collection('community')
    .get();
```

### 4. Real-time Updates

- **Immediate Visibility**: New users appear in admin panel immediately after registration
- **Activity Logging**: User registration activities are logged for tracking
- **Status Tracking**: User active/inactive status is maintained across all collections

## Testing the Sync

### Step 1: Register a New User

1. Open the QRide mobile app
2. Go to registration screen
3. Fill in: Name, Email, Password, Phone Number, Emergency Contact
4. Tap "Create Account"

### Step 2: Verify in Admin Panel

1. Open the web admin panel
2. Navigate to "User Management"
3. The new user should appear immediately in the users table
4. User details should show: name, email, phone, emergency contact, join date

### Step 3: Check All Data Sources

The user should be visible in:

- ✅ **Main Users Table**: Complete user information
- ✅ **Analytics Dashboard**: User counts updated
- ✅ **Activity Logs**: Registration activity recorded

## Troubleshooting

### User Not Appearing in Admin Panel

1. **Check Firebase Connection**: Ensure mobile app is connected to internet during registration
2. **Verify Firestore Rules**: Make sure write permissions are enabled for authenticated users
3. **Check Console Logs**: Look for sync errors in mobile app debug output
4. **Refresh Admin Panel**: Click the refresh button in admin panel

### Debug Information

The mobile app logs detailed sync information:

```
🔄 AuthService: Syncing new user to Firestore collections...
✅ AuthService: User synced to profiles collection for social features  
✅ AuthService: User synced to users collection for admin panel
✅ AuthService: User synced to community collection for comprehensive tracking
🎉 AuthService: User successfully synced to ALL collections
```

### Manual Sync

If a user isn't visible, you can trigger manual sync:

1. In the mobile app, go to Settings > Profile
2. Update any field (like adding a space to name)
3. Save the profile - this triggers a sync to all collections

## Benefits

- ✅ **Immediate Visibility**: New users appear in admin panel instantly
- ✅ **Complete Data**: All registration information is available to admin
- ✅ **Multi-Source Reliability**: Data stored in multiple collections for redundancy
- ✅ **Offline Support**: Registration works offline, syncs when online
- ✅ **Activity Tracking**: All registration activities are logged
- ✅ **Real-time Analytics**: User counts and stats update automatically

## File References

### Mobile App Files

- `lib/api/auth_service.dart` - User registration and sync logic
- `lib/services/firestore_service.dart` - Firestore operations
- `lib/api/social_service.dart` - Social profile creation

### Admin Panel Files

- `web-admin/lib/screens/users_screen.dart` - User management interface
- `web-admin/lib/screens/analytics_screen.dart` - User analytics
- `web-admin/lib/screens/dashboard_screen.dart` - Main dashboard

This system ensures that every user who creates an account in the QRide mobile app automatically
becomes visible and manageable through the admin web panel, providing seamless user management
capabilities.