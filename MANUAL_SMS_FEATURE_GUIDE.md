# Manual SMS Feature Guide

## Overview

I've added a **Manual SMS** option to the trip alert system that allows users to send emergency
messages through their phone's built-in messaging app instead of the automated QRide system. This
gives users full control over the message content and sending process.

## How It Works

### 1. **QR Code Scanning**

When a user scans a QR code, they now see **3 alert options**:

#### Option 1: QRide Friends Chat (App-to-App)

- Sends messages through QRide's internal messaging system
- Works with other QRide users in their friends list
- Automatic sending through the app

#### Option 2: SMS Emergency Contacts (Automatic)

- QRide automatically sends SMS using the device's SMS capability
- Uses emergency contacts from user's profile
- Automatic sending, no user interaction needed

#### **Option 3: Manual SMS (via Phone App) - NEW!**

- Opens the phone's native messaging app
- Pre-fills the message with trip details
- User reviews, edits, and manually sends the message
- Full user control over the sending process

## Technical Implementation

### Changes Made:

1. **Updated TripAlertMethod Enum** (`lib/models/trip_alert.dart`)

```dart
enum TripAlertMethod { appToApp, sms, manualSms }
```

2. **Enhanced Dialog** (`lib/widgets/trip_alert_choice_dialog.dart`)

- Added manual SMS option UI
- Integrated `url_launcher` for SMS app integration
- Created message composition logic

### Message Format

The pre-filled SMS message includes:

```
🚨 QRIDE TRIP ALERT
Trip Details: [Location/Route]
Driver: [Driver Name]
Plate: [Plate Number]  
MTOP: [MTOP Number]

---
This message was manually prepared via QRide app.
```

## User Experience Benefits

### ✅ **Full Control**

- Users can review the message before sending
- Edit or add personal information if needed
- Choose exactly when to send

### ✅ **Privacy & Trust**

- No automatic SMS charges from the app
- Users control their SMS usage and balance
- Transparent about what message is being sent

### ✅ **Reliability**

- Uses the phone's native SMS capability
- Works even if QRide's SMS service fails
- No dependency on app's SMS quota or configuration

### ✅ **Cost Awareness**

- Users are aware they're using their SMS balance
- No surprise charges from automatic sending
- Users can choose the most cost-effective option

## Technical Flow

```
1. User scans QR code
   ↓
2. Trip alert dialog appears with 3 options
   ↓
3. User selects "Manual SMS (via Phone App)"
   ↓
4. QRide composes the message with trip details
   ↓
5. QRide opens phone's SMS app with pre-filled message
   ↓
6. User reviews, edits (if needed), and sends manually
   ↓
7. SMS sent through phone's native system
```

## Code Implementation Details

### SMS URL Scheme

```dart
// Android: Multiple recipients supported
String smsUrl = 'sms:$recipients?body=$body';

// iOS: Single recipient per SMS URL
String smsUrl = 'sms:${numbers.first}?&body=$body';
```

### Error Handling

- Checks if SMS app is available on device
- Handles URL launching failures gracefully
- Shows user-friendly error messages
- Falls back gracefully if no emergency contacts found

### Platform Compatibility

- **Android**: Supports multiple recipients in one SMS URL
- **iOS**: Opens SMS app with one recipient at a time
- **Universal**: Works on all Flutter-supported platforms

## User Interface

### Manual SMS Option Display:

```
┌─────────────────────────────────────────┐
│ 📱 Manual SMS (via Phone App)          │
│                                     ○   │
│ Open your SMS app to review and send    │
│ the message manually to your contacts.  │
│ Data or balance required for sending.   │
│                                         │
│ 🚨 Use if auto-send is disabled or you │
│ want to edit the message.              │
└─────────────────────────────────────────┘
```

## Benefits for Your Use Case

Based on your feedback that you want users to "**send manually using the message app of the phone
manually**", this feature provides:

### 🎯 **Exact Solution You Requested**

- Users manually send messages through their phone's SMS app
- No automatic sending without user confirmation
- Full user control over the sending process

### 📱 **Native Integration**

- Uses the phone's built-in messaging app
- Familiar interface for users
- Reliable SMS delivery through carrier

### 💰 **Cost Transparency**

- Users knowingly use their SMS balance
- No hidden or automatic charges
- Users can choose when/if to send based on their SMS plan

### 🔒 **Enhanced Privacy**

- Users can review and modify the message
- No automatic data transmission without user consent
- Users control exactly what information is sent

## Testing the Feature

### To Test Manual SMS:

1. Run the app with your emergency contact configured
2. Scan a QR code (or use the test QR generator)
3. Select "Manual SMS (via Phone App)" option
4. Tap "Send Alert"
5. Your phone's SMS app should open with the pre-filled message
6. Review the message and send manually

### Expected Behavior:

- SMS app opens with pre-composed message
- Message includes all trip details (driver, plate, MTOP)
- Emergency contacts are pre-filled as recipients
- User can edit message before sending
- User manually taps send in SMS app

## Error Scenarios Handled

1. **No Emergency Contacts**: Shows alert to add contacts in settings
2. **SMS App Not Available**: Shows error message about SMS app unavailability
3. **URL Launch Failure**: Graceful error handling with user notification
4. **Platform Differences**: Handles Android/iOS SMS URL scheme differences

## Integration with Existing System

The manual SMS feature integrates seamlessly with your existing trip alert system:

- ✅ **Same QR scanning flow**
- ✅ **Same trip data collection**
- ✅ **Same emergency contacts system**
- ✅ **Same dialog interface**
- ✅ **No breaking changes to existing features**

Users can still choose automatic SMS or app-to-app messaging if they prefer, but now have the manual
option you requested.

## Conclusion

This manual SMS feature gives users exactly what you requested: **the ability to manually send
emergency messages through their phone's messaging app after scanning a QR code**. Users have full
control over the message content, timing, and sending process while still benefiting from QRide's
trip detail collection and emergency contact management.

The feature maintains the safety and convenience of QRide while giving users the manual control and
transparency they want for emergency communications.