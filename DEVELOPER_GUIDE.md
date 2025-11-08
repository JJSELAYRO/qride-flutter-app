# 🔥 QRide Developer Guide - Complete Code Structure

## 📋 **PROJECT OVERVIEW**

QRide is a comprehensive safety application with:

- **Mobile App** (Flutter) - Passenger safety features with QR scanning
- **Web Admin** (Flutter Web) - Driver management and ride monitoring
- **Backend** (Firebase) - Real-time data sync and authentication

---

## 📁 **PROJECT STRUCTURE**

```
qride/
├── lib/                          # 📱 Mobile App Source Code
│   ├── api/                      # 🔌 Backend Integration Services
│   ├── models/                   # 📊 Data Models (Hive + JSON)
│   ├── screens/                  # 📺 UI Screens
│   ├── services/                 # ⚙️ Business Logic Services
│   ├── theme/                    # 🎨 App Theming & Colors
│   ├── utils/                    # 🛠️ Helper Functions
│   ├── widgets/                  # 🧩 Reusable UI Components
│   └── main.dart                 # 🚀 App Entry Point
├── web-admin/                    # 🌐 Web Admin Dashboard
├── assets/                       # 📂 Images, Animations, Icons
├── firestore.rules              # 🔒 Firebase Security Rules
└── pubspec.yaml                 # 📦 Dependencies & Configuration
```

---

## 🏗️ **ARCHITECTURE OVERVIEW**

### 📱 **Mobile App Architecture**

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   UI SCREENS    │────│    SERVICES     │────│    FIREBASE     │
│                 │    │                 │    │                 │
│ • Dashboard     │    │ • AuthService   │    │ • Firestore     │
│ • QR Scanner    │    │ • SyncService   │    │ • Authentication│
│ • Profile       │    │ • SocialService │    │ • Cloud Storage │
│ • Settings      │    │ • SMS Service   │    │                 │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         └─────────── HIVE LOCAL STORAGE ──────────────────┘
                    (Offline-First Architecture)
```

### 🌐 **Web Admin Architecture**

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│  ADMIN SCREENS  │────│    SERVICES     │────│    FIREBASE     │
│                 │    │                 │    │                 │
│ • Dashboard     │    │ • AuthService   │    │ • Firestore     │
│ • Drivers       │    │ • DriverService │    │ • Admin SDK     │
│ • Monitoring    │    │ • Analytics     │    │ • Security Rules│
│ • Users         │    │                 │    │                 │
└─────────────────┘    └─────────────────┘    └─────────────────┘
```

---

## 📱 **MOBILE APP - DETAILED STRUCTURE**

### 🔌 **API Services (`lib/api/`)**

| File | Purpose | Key Methods |
|------|---------|-------------|
| `auth_service.dart` | User authentication & profile management | `login()`, `register()`, `logout()` |
| `sync_service.dart` | **🔥 ENHANCED** - Firestore sync with passenger name resolution | `_syncRideToFirestore()`, `syncAll()` |
| `activity_service.dart` | **🔥 ENHANCED** - Activity logging with real names | `addRideScanActivity()`, `logQRScanActivity()` |
| `social_service.dart` | Friend system & social features | `sendFriendRequest()`, `acceptFriend()` |
| `sms_service.dart` | SMS messaging for safety alerts | `sendSafetyMessage()`, `sendEmergencyAlert()` |
| `message_service.dart` | In-app messaging system | `sendMessage()`, `getMessages()` |
| `network_service.dart` | Network connectivity monitoring | `isConnected`, `addOnlineCallback()` |
| `location_service.dart` | GPS location tracking | `getCurrentLocation()`, `startTracking()` |
| `driver_service.dart` | Driver data management | `getDriverInfo()`, `updateDriver()` |
| `emergency_contact_service.dart` | Emergency contacts management | `addContact()`, `notifyContacts()` |

### 📊 **Data Models (`lib/models/`)**

```dart
// Core Models with Hive Storage
class User {
  String id;
  String email;
  String? displayName;
  String? phoneNumber;
  String? emergencyContact;
  String? firebaseUid;
}

class RideLog {
  String id;
  String userId;
  String driverName;        // Driver info from QR scan
  String plateNumber;
  String mtopNumber;
  DateTime rideStartTime;
  DateTime? rideEndTime;
  bool messageSent;
  String? messageStatus;
}

class Activity {
  String id;
  String userId;
  String userName;          // 🔥 NOW RESOLVES REAL NAMES
  String activityType;
  Map<String, dynamic> driverInfo;
  String generatedMessage;
  DateTime timestamp;
  bool synced;
}

class Profile {
  String id;
  String displayName;
  String email;
  String? phoneNumber;
  DateTime lastUpdated;
}
```

### 📺 **Screen Structure (`lib/screens/`)**

```
screens/
├── auth/                         # Authentication Flow
│   ├── login_screen.dart         # User login with Firebase Auth
│   └── register_screen.dart      # New user registration
├── home/                         # Main App Screens
│   ├── dashboard_screen.dart     # 🔥 ENHANCED - Main dashboard with QRide branding
│   ├── qr_scan_screen.dart       # QR code scanner for rides/friends
│   └── safety_message_mode_screen.dart # Safety alert configuration
├── social/                       # Social Features
│   ├── social_dashboard_screen.dart # Friends overview
│   ├── profile_screen.dart       # User profile management
│   ├── friends_screen.dart       # Friends list
│   ├── chat_screen.dart          # Friend messaging
│   └── scan_history_screen.dart  # Ride history display
├── settings/                     # App Configuration
│   ├── emergency_contacts_screen.dart # Emergency contact management
│   └── emergency_safety_dashboard.dart # Safety settings
└── splash_screen.dart            # App loading with auto-login
```

### ⚙️ **Business Services (`lib/services/`)**

| Service | Purpose | Key Features |
|---------|---------|--------------|
| `firestore_service.dart` | Firebase integration | Collection management, real-time updates |
| `error_handler_service.dart` | Error management | Crash prevention, error reporting |
| `comprehensive_service.dart` | Service coordination | Multi-service operations |

### 🎨 **Theme System (`lib/theme/`)**

```dart
// QRide Brand Colors
class QRideColors {
  static const Color primaryBlue = Color(0xFF007BFF);    // Main brand color
  static const Color lightBlue = Color(0xFF3BA0FF);      // Light accent
  static const Color trustGreen = Color(0xFF28A745);     // Success/trust
  static const Color white = Color(0xFFFFFFFF);          // Clean background
  static const Color darkGray = Color(0xFF495057);       // Text primary
  static const Color mediumGray = Color(0xFF6C757D);     // Text secondary
  
  // Gradients for modern UI
  static const List<Color> primaryGradient = [primaryBlue, lightBlue];
}

// Theme Configuration
class QRideTheme {
  static ThemeData get lightTheme; // Material 3 + QRide colors
  static ThemeData get darkTheme;  // Dark mode support
}
```

### 🛠️ **Utilities (`lib/utils/`)**

| File | Purpose | Key Functions |
|------|---------|---------------|
| `size_config.dart` | Responsive design system | `SizeConfig.wp()`, `SizeConfig.hp()` |
| `user_name_helper.dart` | **🔥 ENHANCED** - Name extraction & formatting | `extractDisplayName()`, `generateInitials()` |
| `error_boundary.dart` | Error handling wrapper | Prevents app crashes |
| `layout_safe_widgets.dart` | Safe UI components | Responsive widgets |

### 🧩 **Reusable Widgets (`lib/widgets/`)**

```
widgets/
├── common/                       # Shared Components
│   ├── qride_logo.dart          # QRide branding logo widget
│   ├── ride_card.dart           # Ride history display card
│   ├── success_dialog.dart      # Success feedback dialogs
│   └── unique_id_display_widget.dart # User ID display
└── balance_warning_dialog.dart   # Balance check warnings
```

---

## 🌐 **WEB ADMIN - DETAILED STRUCTURE**

### 📁 **Web Admin Structure (`web-admin/`)**

```
web-admin/
├── lib/
│   ├── screens/                  # Admin Dashboard Screens
│   │   ├── dashboard_screen.dart # Admin overview
│   │   ├── drivers_screen.dart   # Driver management
│   │   ├── monitoring_screen.dart # 🔥 NEW - Ride monitoring with real names
│   │   ├── users_screen.dart     # User management
│   │   ├── analytics_screen.dart # Analytics & reports
│   │   └── login_screen.dart     # Admin authentication
│   ├── services/                 # Admin Services
│   │   ├── auth_service.dart     # Admin authentication
│   │   ├── driver_service.dart   # Driver CRUD operations
│   │   └── analytics_service.dart # Data analytics
│   ├── widgets/                  # Admin UI Components
│   │   ├── base_layout.dart      # 🔥 NEW - Consistent admin layout
│   │   └── sidebar_navigation.dart # Admin navigation menu
│   └── main.dart                 # Web admin entry point
```

### 🔥 **NEW - Monitoring Screen Features**

```dart
// web-admin/lib/screens/monitoring_screen.dart
class MonitoringScreen extends StatefulWidget {
  // Features:
  // ✅ Real-time ride history from rideHistory collection
  // ✅ Search by passenger name, driver name, plate number
  // ✅ Date range filtering
  // ✅ Data export functionality
  // ✅ Ride details modal
  // ✅ Statistics dashboard
  
  Widget _buildHeaderStats() {
    // Shows: Total rides, Today's rides, Active passengers, Filtered results
  }
  
  Widget _buildSearchAndFilters() {
    // Advanced search and date filtering
  }
  
  Widget _buildDataTable() {
    // Real-time data table with:
    // - Passenger Name (✅ Real names, no more "Unknown User")
    // - Driver Name
    // - Plate Number  
    // - Permit Number
    // - Ride Time
    // - Location
    // - Status
    // - Actions (View details, Contact)
  }
}
```

---

## 🔥 **ENHANCED FEATURES (Latest Updates)**

### 1. **Passenger Name Resolution System**

```dart
// lib/api/sync_service.dart - Enhanced _syncRideToFirestore()
Future<void> _syncRideToFirestore(RideLog ride, String userFirebaseUid) async {
  // 🔥 ENHANCED: Retrieve passenger's real name from Firestore
  String passengerName = 'Passenger';
  
  try {
    // Try profiles collection first
    final profileDoc = await firestore
        .collection('profiles')
        .doc(userFirebaseUid)
        .get();
        
    if (profileDoc.exists) {
      final data = profileDoc.data() as Map<String, dynamic>;
      passengerName = data['displayName'] ?? data['fullName'] ?? 'Passenger';
    }
    // Fallback to users collection if needed
    // Retry logic implemented
  } catch (e) {
    // Graceful error handling
  }
  
  // Save to both user-specific and global collections
  await firestore.collection('rideHistory').doc(rideHistoryId).set({
    'passengerName': passengerName,  // ✅ Real name resolved
    'driverName': ride.driverName,
    'plateNumber': ride.plateNumber,
    // ... other ride data
  });
}
```

### 2. **Global Ride History Collection**

```firestore
/rideHistory/{rideId}
├── userId: "user123"
├── passengerName: "John Doe"        // ✅ Real name (was "Unknown User")
├── passengerEmail: "john@email.com"
├── driverName: "Miguel Santos"
├── plateNumber: "ABC-123"
├── permitNumber: "MTOP-456"
├── rideTime: Timestamp
├── location: "QR Scan Location"
├── status: "active"
└── syncedAt: Timestamp
```

### 3. **Enhanced Security Rules**

```javascript
// firestore.rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Global rideHistory for admin monitoring
    match /rideHistory/{rideId} {
      allow read: if request.auth != null && 
        (request.auth.token.admin == true || 
         request.auth.token.email in ['admin@qride.com']);
      allow write: if request.auth != null && 
        request.auth.uid == resource.data.userId;
    }
    
    // User profiles for name resolution
    match /profiles/{profileId} {
      allow read, write: if request.auth != null && request.auth.uid == profileId;
      allow read: if request.auth != null && request.auth.token.admin == true;
    }
  }
}
```

---

## 🚀 **GETTING STARTED (Developer Setup)**

### 1. **Prerequisites**

```bash
# Install Flutter SDK (latest stable)
flutter --version

# Install Firebase CLI
npm install -g firebase-tools

# Install dependencies
flutter pub get
cd web-admin && flutter pub get
```

### 2. **Firebase Configuration**

```bash
# Login to Firebase
firebase login

# Initialize Firebase project
firebase init

# Deploy security rules
firebase deploy --only firestore:rules
```

### 3. **Running the Apps**

```bash
# Mobile app (debug)
flutter run

# Web admin (development)
cd web-admin
flutter run -d chrome

# Web admin (production build)
flutter build web
```

### 4. **Key Configuration Files**

- `lib/firebase_options.dart` - Firebase configuration
- `web-admin/lib/firebase_options.dart` - Web admin Firebase config
- `firestore.rules` - Database security rules
- `pubspec.yaml` - Dependencies and assets

---

## 🔧 **DEVELOPMENT WORKFLOW**

### 1. **Adding New Features**

```dart
// 1. Create model if needed (lib/models/)
class NewFeature extends HiveObject {
  // Define properties with Hive annotations
}

// 2. Create service (lib/api/ or lib/services/)
class NewFeatureService extends ChangeNotifier {
  // Implement business logic
}

// 3. Create screen (lib/screens/)
class NewFeatureScreen extends StatefulWidget {
  // Implement UI with QRide theme
}

// 4. Add to routing (lib/main.dart or screen navigation)
```

### 2. **Database Changes**

```dart
// 1. Update Firestore security rules (firestore.rules)
// 2. Update data models (lib/models/)
// 3. Update sync services (lib/api/sync_service.dart)
// 4. Test with both online and offline scenarios
```

### 3. **UI Development**

```dart
// Use QRide theme system
Container(
  decoration: BoxDecoration(
    gradient: LinearGradient(colors: QRideColors.primaryGradient),
  ),
  child: Text(
    'QRide Feature',
    style: TextStyle(color: QRideColors.white),
  ),
)

// Responsive design with SizeConfig
SizeConfig.init(context);
Container(
  width: SizeConfig.wp(80),  // 80% of screen width
  height: SizeConfig.hp(20), // 20% of screen height
)
```

---

## 🔍 **DEBUGGING & TESTING**

### 1. **Common Debug Commands**

```bash
# View logs
flutter logs

# Clear app data
flutter clean && flutter pub get

# Analyze code
flutter analyze

# Run tests
flutter test
```

### 2. **Firebase Debugging**

```dart
// Enable Firestore debug logging
FirebaseFirestore.instance.settings = const Settings(
  persistenceEnabled: true,
  cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
);

// Debug authentication
FirebaseAuth.instance.authStateChanges().listen((user) {
  debugPrint('Auth state: ${user?.email ?? 'No user'}');
});
```

### 3. **Performance Monitoring**

```dart
// Check sync status
final syncStats = syncService.syncStatistics;
debugPrint('Unsynced items: ${syncStats['totalUnsynced']}');

// Monitor network connectivity
networkService.addOnlineCallback(() {
  debugPrint('Network online - starting sync');
});
```

---

## 📚 **HELPFUL RESOURCES**

### **Flutter Resources**

- [Flutter Documentation](https://docs.flutter.dev/)
- [Material 3 Design](https://m3.material.io/)
- [Provider State Management](https://pub.dev/packages/provider)

### **Firebase Resources**

- [Firebase Documentation](https://firebase.google.com/docs)
- [Firestore Security Rules](https://firebase.google.com/docs/firestore/security/get-started)
- [Firebase Authentication](https://firebase.google.com/docs/auth)

### **QRide Specific**

- `QRIDE_FIRESTORE_REPAIR_SUMMARY.md` - Latest enhancements
- `lib/theme/qride_theme.dart` - Brand guidelines
- `web-admin/lib/screens/monitoring_screen.dart` - Admin monitoring features

---

## 🎯 **CURRENT STATUS**

### ✅ **Completed Features**

- Mobile app with offline-first architecture
- Web admin dashboard with real-time monitoring
- Enhanced passenger name resolution
- Comprehensive sync system
- QRide branding and theming
- Security rules and authentication

### 🚧 **In Development**

- Advanced analytics dashboard
- Real-time notifications
- GPS location integration
- Multi-language support

### 📋 **Future Roadmap**

- Push notifications
- Advanced reporting
- Mobile web version
- API documentation
- Unit test coverage

---

## 👥 **FOR NEW DEVELOPERS**

### **Start Here:**

1. Read this guide completely
2. Set up development environment
3. Run both mobile app and web admin
4. Explore the dashboard screen (`lib/screens/home/dashboard_screen.dart`)
5. Check the monitoring screen (`web-admin/lib/screens/monitoring_screen.dart`)
6. Review the enhanced sync service (`lib/api/sync_service.dart`)

### **Key Files to Understand:**

- `lib/main.dart` - App initialization and routing
- `lib/api/sync_service.dart` - Core data synchronization
- `lib/screens/home/dashboard_screen.dart` - Main user interface
- `web-admin/lib/screens/monitoring_screen.dart` - Admin monitoring
- `firestore.rules` - Database security

### **Architecture Principles:**

- **Offline-First**: Hive local storage with Firebase sync
- **Provider Pattern**: State management throughout the app
- **Material 3**: Modern UI design system
- **Responsive Design**: SizeConfig for all screen sizes
- **Error Handling**: Comprehensive error boundaries and fallbacks

---

**This guide covers the complete QRide codebase structure. Any developer can use this to understand,
modify, and extend the application effectively.** 🚀