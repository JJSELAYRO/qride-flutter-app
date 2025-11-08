# QRide - Community Safety First

**Version:** 1.0.0  
**Status:** ✅ Production Ready  
**Last Updated:** November 5, 2025

---

## 📖 Quick Links

- **[Quick Start Guide](QUICK_START_GUIDE.md)** - Build and run instructions
- **[Firebase Setup](FIREBASE_SETUP_VERIFIED.md)** - Firebase configuration (✅ Complete)
- **[Documentation Index](DOCUMENTATION_INDEX.md)** - All documentation organized
- **[Developer Guide](DEVELOPER_GUIDE.md)** - Development guidelines
- **[Deployment Checklist](DEPLOYMENT_CHECKLIST.md)** - Production deployment

---

## 🎯 Project Overview

QRide is a comprehensive ride-sharing safety application designed for LGU (Local Government Unit) deployment in the Philippines. It provides real-time emergency alerts, community-based friend networks, and comprehensive safety monitoring for tricycle and jeepney rides.

### Key Highlights
- ✅ **Offline-First:** Works without internet connection
- ✅ **QR Code Scanning:** Scan driver QR codes for ride tracking
- ✅ **Emergency Alerts:** Automatic SMS + in-app notifications
- ✅ **Friend Network:** Connect with friends for safety monitoring
- ✅ **Scan History:** Complete record of all QR scans with search/filter
- ✅ **Firebase Sync:** Real-time cloud synchronization
- ✅ **Modern UI:** Material 3 design with dark/light themes

---

## 🚀 Features

### 🔥 Core Features

#### Safety & Emergency
- **QR Code Scanning** - Scan driver/friend QR codes instantly
- **Emergency Alerts** - Automatic SMS + app notifications to emergency contacts
- **Trip Tracking** - Real-time ride monitoring and history
- **Emergency Contacts** - Manage and alert your safety network
- **Offline Support** - Full functionality without internet

#### Social & Communication
- **Friend Network** - Send/accept friend requests via QR codes
- **Real-time Messaging** - Chat with friends in-app
- **Scan History** - Complete record of all scans with search/filter/favorites
- **Activity Logging** - Track all safety-related activities

#### Technical Features
- **Offline-First Architecture** - Hive local storage with Firebase sync
- **User Authentication** - Email/password with session management
- **Cloud Synchronization** - Automatic Firebase Firestore sync
- **Modern UI** - Material 3 design with dark/light themes
- **Duplicate Prevention** - Smart deduplication for scans and messages

### 📱 User Flow

1. **Onboarding** - First-time setup and tutorial
2. **Authentication** - Register/Login with email/password
3. **Profile Setup** - Add emergency contacts and personal info
4. **Dashboard** - Main hub with quick access to all features
5. **QR Scanning** - Scan driver or friend QR codes
6. **Trip Alerts** - Automatic notifications to emergency contacts
7. **Scan History** - Review all scans with search and filtering
8. **Social Features** - Connect with friends, send messages
9. **Safety Monitoring** - Track rides and emergency status

## 🛠 Tech Stack

### Frontend
- **Framework:** Flutter 3.35.1
- **Language:** Dart 3.9.0
- **UI:** Material 3 Design
- **State Management:** Provider
- **Fonts:** Google Fonts

### Backend & Database
- **Cloud Backend:** Firebase (Firestore, Realtime Database, Auth, Storage, Messaging)
- **Local Database:** Hive (offline-first storage)
- **Project ID:** qride-new-2025
- **Region:** Asia Southeast 1 (Singapore)

### Key Packages
- **QR Scanning:** mobile_scanner ^5.2.3
- **SMS:** telephony (for emergency alerts)
- **Connectivity:** connectivity_plus ^5.0.2
- **Location:** geolocator ^10.1.1
- **Permissions:** permission_handler ^11.4.0
- **Image Picker:** image_picker ^1.1.2
- **JSON:** json_annotation, json_serializable

## 🚀 Quick Start

### Prerequisites

- **Flutter SDK:** 3.35.1 or higher
- **Dart SDK:** 3.9.0 or higher
- **Android SDK:** API level 21+ (Android 5.0+)
- **Java:** OpenJDK 11 or higher
- **Firebase:** Project already configured ✅

### Installation

1. **Clone the repository**
   ```bash
   git clone <your-repo-url>
   cd app
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Firebase Setup** ✅ **ALREADY COMPLETE**
   - Firebase project: `qride-new-2025`
   - Configuration files: ✅ Present
   - See [FIREBASE_SETUP_VERIFIED.md](FIREBASE_SETUP_VERIFIED.md) for details

4. **Run the app**
   ```bash
   # On connected device
   flutter run
   
   # Or build APK
   flutter build apk --debug
   ```

5. **For detailed instructions**
   - See [QUICK_START_GUIDE.md](QUICK_START_GUIDE.md) for complete build guide
   - See [DEVELOPER_GUIDE.md](DEVELOPER_GUIDE.md) for development setup

## 📂 Project Structure

```
lib/
├── main.dart                          # App entry point with Firebase init
├── firebase_options.dart              # Firebase configuration
│
├── api/                               # Service layer (Singleton services)
│   ├── auth_service.dart              # Authentication & user management
│   ├── social_service.dart            # Friend requests & profiles
│   ├── scan_history_service.dart      # QR scan history (NEW)
│   ├── emergency_contact_service.dart # Emergency contacts
│   ├── message_service.dart           # Real-time messaging
│   ├── sms_service.dart               # SMS emergency alerts
│   ├── activity_service.dart          # Activity logging
│   ├── sync_service.dart              # Firebase synchronization
│   └── network_service.dart           # Connectivity monitoring
│
├── services/                          # Additional services
│   ├── comprehensive_service.dart     # Unified service coordinator
│   ├── auto_retry_service.dart        # Retry logic for failed operations
│   ├── error_handler_service.dart     # Global error handling
│   └── firebase_timeout_config.dart   # Firebase timeout configuration
│
├── models/                            # Data models with Hive adapters
│   ├── user.dart                      # User model (TypeId: 0)
│   ├── profile.dart                   # Social profile (TypeId: 3)
│   ├── friend_request.dart            # Friend requests (TypeId: 4)
│   ├── scan_history.dart              # Scan history (TypeId: 21) NEW
│   ├── emergency_contact.dart         # Emergency contacts (TypeId: 15)
│   ├── ride_log.dart                  # Ride logs (TypeId: 1)
│   ├── message.dart                   # Messages (TypeId: 2)
│   ├── activity.dart                  # Activities (TypeId: 11)
│   └── driver.dart                    # Driver data (TypeId: 8)
│
├── screens/                           # UI screens
│   ├── splash_screen.dart             # App splash
│   ├── auth/                          # Authentication screens
│   │   ├── login_screen.dart
│   │   └── register_screen.dart
│   ├── home/                          # Main app screens
│   │   ├── dashboard_screen.dart      # Main dashboard
│   │   ├── qr_scan_screen.dart        # QR scanner
│   │   └── profile_screen.dart        # User profile
│   ├── social/                        # Social features
│   │   ├── social_screen.dart         # Friends list
│   │   ├── scan_history_screen.dart   # Scan history (NEW)
│   │   └── friend_requests_screen.dart
│   ├── emergency/                     # Emergency features
│   │   └── emergency_contacts_screen.dart
│   └── messages/                      # Messaging
│       └── messages_screen.dart
│
├── theme/                             # App theming
│   ├── color_schemes.dart             # Color definitions
│   ├── typography.dart                # Text styles
│   └── qride_theme.dart               # Theme configuration
│
└── widgets/                           # Reusable widgets
    ├── common/                        # Common widgets
    └── trip_alert_choice_dialog.dart  # Trip alert dialog
```

## 🔧 Configuration

### Firebase Setup ✅ COMPLETE

Firebase is already fully configured for this project:
- **Project ID:** qride-new-2025
- **Configuration Files:** All present and valid
- **Services:** Authentication, Firestore, Realtime Database, Storage, Messaging

For detailed Firebase configuration, see [FIREBASE_SETUP_VERIFIED.md](FIREBASE_SETUP_VERIFIED.md)

### Recommended Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
      
      match /rides/{rideId} {
        allow read, write: if request.auth != null && request.auth.uid == userId;
      }
      
      match /messages/{messageId} {
        allow read, write: if request.auth != null && request.auth.uid == userId;
      }
    }
  }
}
```

### Permissions

The app requires these permissions:

- Camera (for QR scanning)
- SMS (for safety messages)
- Internet (for Firebase sync)

## 📊 Data Flow

### Offline Mode

- All data stored in Hive boxes
- QR scans logged locally
- SMS sent via telephony package
- User authentication cached locally

### Online Mode

- Data synced to Firestore
- In-app messaging via Firebase
- Real-time sync status
- Backup authentication

## 🎨 UI/UX Features

- **Material 3 Design**: Modern, accessible interface
- **Dark/Light Themes**: System-aware theming
- **Responsive Layout**: Works on all screen sizes
- **Loading States**: Clear feedback for all operations
- **Error Handling**: Graceful error states with retry options
- **Offline Indicators**: Clear connectivity status

## 🔍 Testing

Run tests:

```bash
flutter test
```

Run integration tests:

```bash
flutter drive --target=test_driver/app.dart
```

## 📦 Build for Production

### Android

```bash
flutter build apk --release
# or
flutter build appbundle --release
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/new-feature`
3. Commit changes: `git commit -am 'Add new feature'`
4. Push to branch: `git push origin feature/new-feature`
5. Submit a pull request

## 📝 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For support, please create an issue in the GitHub repository or contact the development team.

## 🔮 Future Enhancements

- [ ] Real-time location tracking with map view
- [ ] Voice commands for hands-free operation
- [ ] Multi-language support (Filipino, Cebuano, etc.)
- [ ] Advanced analytics dashboard
- [ ] Driver ratings and review system
- [ ] One-tap emergency panic button
- [ ] Route optimization and suggestions
- [ ] Export scan history to CSV/PDF
- [ ] Geofencing for automatic trip detection
- [ ] Integration with LGU emergency services

---

## 📚 Documentation

- **[Documentation Index](DOCUMENTATION_INDEX.md)** - Complete documentation guide
- **[Quick Start Guide](QUICK_START_GUIDE.md)** - Build and run instructions
- **[Firebase Setup](FIREBASE_SETUP_VERIFIED.md)** - Firebase configuration details
- **[Developer Guide](DEVELOPER_GUIDE.md)** - Development guidelines
- **[Deployment Checklist](DEPLOYMENT_CHECKLIST.md)** - Production deployment
- **[Testing Checklist](COMPREHENSIVE_TESTING_CHECKLIST.md)** - Testing procedures

---

## ✅ Current Status

**Version:** 1.0.0  
**Build Status:** ✅ Successful  
**Firebase:** ✅ Configured  
**Production Ready:** ✅ Yes

**Last Build:** November 5, 2025  
**Output:** `build/app/outputs/flutter-apk/app-debug.apk`  
**Build Time:** 181.9 seconds

---

**Made with ❤️ for passenger safety in the Philippines**
