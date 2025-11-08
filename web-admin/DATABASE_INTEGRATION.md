# 🔗 QRide Database Integration Guide

## 📱 Mobile App ↔️ 🌐 Web Admin Synchronization

This guide explains how the QRide Web Admin Dashboard integrates seamlessly with the mobile app
using the same Firebase Firestore database.

## 🗃️ Shared Database Structure

### Firebase Project Configuration

- **Project ID**: `qride-new-2025`
- **Database**: Cloud Firestore
- **Authentication**: Firebase Auth
- **Storage**: Firebase Storage

### Collection Architecture

#### 1. **Drivers Collection** (`drivers`)

**Mobile App Fields** → **Web Admin Fields** (Synchronized)

```javascript
// Mobile App Model (driver.dart)
{
  id: "document_id",
  fullName: "Driver Full Name",           // ✅ Web Admin: fullName
  plateNumber: "ABC-123",                 // ✅ Web Admin: plateNumber  
  businessPermitNumber: "PERMIT-456",     // ✅ Web Admin: businessPermitNumber
  dateRegistered: Timestamp,              // ✅ Web Admin: dateRegistered
  lastUpdated: Timestamp,                 // ✅ Web Admin: lastUpdated
  isActive: true,                         // ✅ Web Admin: isActive
  qrCodeData: "JSON string"               // ✅ Web Admin: qrCodeData (generated)
}
```

#### 2. **Users Collection** (`users`)

**Mobile App Fields** → **Web Admin Fields**

```javascript
// Mobile App Model (user.dart)
{
  id: "document_id",
  email: "user@example.com",
  displayName: "User Name",
  phoneNumber: "+1234567890",
  emergencyContact: "+0987654321",
  createdAt: Timestamp,
  updatedAt: Timestamp,
  isOnboarded: true,
  isLoggedIn: false,
  firebaseUid: "firebase_auth_uid"
}
```

#### 3. **Activities Collection Structure**

**Option A: Global Collection** (`activities`)

```javascript
{
  id: "document_id",
  userId: "user_id",
  userName: "User Display Name",
  phoneNumber: "+1234567890",
  activityType: "qr_scan" | "emergency_alert" | "message_sent",
  driverInfo: {
    name: "Driver Name",
    plate: "ABC-123",
    permit: "PERMIT-456"
  },
  generatedMessage: "Safety message content",
  location: { lat: 0.0, lng: 0.0 },
  timestamp: Timestamp,
  messageStatus: "sent" | "failed" | "pending",
  emergencyContacts: ["phone1", "phone2"],
  incidentType: "emergency_type",
  synced: true
}
```

**Option B: User-Nested Collection** (`users/{uid}/activities`)

```javascript
// Same structure as above, nested under each user document
```

#### 4. **Admins Collection** (`admins`)

```javascript
{
  email: "selayrojazeljade2@gmail.com",
  role: "admin",
  createdAt: Timestamp,
  displayName: "QRide Admin"
}
```

## 🔄 Real-Time Synchronization

### Data Flow Architecture

```
Mobile App → Firebase Firestore ← Web Admin
     ↓                              ↑
   Local DB              Real-time Listeners
   (Hive)                         ↓
     ↓                    Live UI Updates
  Sync Service
```

### Synchronization Triggers

#### Mobile App → Firestore

- **QR Code Scans**: Immediate sync to `activities` collection
- **Driver Registration**: Sync to `drivers` collection
- **Emergency Alerts**: Sync to `activities` collection
- **User Actions**: Sync to `users/{uid}/activities`

#### Web Admin ← Firestore

- **Real-time Listeners**: Instant updates via Firebase snapshots
- **Auto-refresh**: Dashboard updates automatically
- **Manual Reload**: Click "Reload" button for forced sync

## 📱 QR Code Integration

### Mobile App QR Code Format (Enhanced JSON)

```javascript
{
  "driver": {
    "name": "Driver Full Name",
    "plate": "ABC-123", 
    "permit": "PERMIT-456",
    "phone": "",
    "emergency": "",
    "expires": "2025-12-31T23:59:59.000Z"
  },
  "meta": {
    "id": "driver_document_id",
    "generated": "2024-10-17T10:30:00.000Z",
    "version": "2.0",
    "type": "qride_driver"
  },
  "security": {
    "hash": "ABC123DEF",
    "signature": "QRIDE_ADMIN_2024"
  }
}
```

### QR Code Compatibility

- **✅ Mobile App Can Scan**: Web admin generated QR codes
- **✅ Web Admin Can Generate**: Mobile app compatible format
- **✅ Same Data Structure**: Identical JSON schema
- **✅ Security Hash**: Matching verification algorithm

## 🛠️ CRUD Operations Synchronization

### Create Operations

**Web Admin Creates Driver** →

1. Add to `drivers` collection
2. Generate mobile-compatible QR code
3. Mobile app sees new driver instantly via sync

**Mobile App Registers Driver** →

1. Store in local Hive database
2. Sync to `drivers` collection
3. Web admin sees new driver via real-time listener

### Read Operations

**Web Admin Reads Data** →

- Direct Firestore queries
- Real-time snapshots
- Operation counter tracking

**Mobile App Reads Data** →

- Local Hive database (offline)
- Firestore sync (online)
- Background synchronization

### Update Operations

**Web Admin Updates Driver** →

1. Update `drivers` collection
2. Set `lastUpdated` timestamp
3. Mobile app syncs changes

**Mobile App Updates Data** →

1. Update local Hive database
2. Background sync to Firestore
3. Web admin gets real-time update

### Delete Operations

**Web Admin Deletes Driver** →

1. Remove from `drivers` collection
2. Mobile app sync removes local copy

**Mobile App Deactivates Driver** →

1. Set `isActive: false` in local database
2. Sync to Firestore
3. Web admin shows as "Inactive"

## 📊 Analytics Data Sources

### Real Data Integration

```javascript
// Driver Registration Trends
Source: drivers.dateRegistered
Query: Group by month/year
Chart: Line chart with actual registration dates

// QR Code Scan Activity  
Source: activities.activityType == 'qr_scan'
Query: Count by day of week
Chart: Bar chart with real scan counts

// Emergency Alerts
Source: activities.activityType == 'emergency_alert' 
Query: Count total and daily alerts
Display: Real-time alert counters
```

### Data Consistency Checks

```javascript
// Verify Data Integrity
✅ Field Names Match: fullName, businessPermitNumber, dateRegistered
✅ Collection Names Match: drivers, users, activities, admins
✅ Timestamp Format Match: Firebase Timestamp objects
✅ QR Code Format Match: Enhanced JSON with security hash
```

## 🚀 Testing Integration

### 1. **Driver Management Test**

```
1. Add driver in Web Admin → Check mobile app sync
2. Add driver in Mobile App → Click "Reload" in Web Admin
3. Verify QR codes work in mobile app
4. Test status toggle (Active/Inactive)
```

### 2. **Real-Time Sync Test**

```
1. Open Web Admin Dashboard
2. Scan QR code with Mobile App
3. Verify activity appears in Web Admin instantly
4. Check operation counter increments
```

### 3. **Data Export Test**

```
1. Add several drivers via both platforms
2. Export CSV from Web Admin
3. Verify all drivers from both sources included
4. Check field names match mobile app model
```

## 🔧 Database Configuration

### Firestore Rules (Required)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Admin collection
    match /admins/{adminId} {
      allow read, write: if request.auth != null;
    }
    
    // Global drivers collection
    match /drivers/{driverId} {
      allow read, write: if request.auth != null;
    }
    
    // Users collection
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
      
      // Nested collections
      match /activities/{activityId} {
        allow read, write: if request.auth != null;
      }
      
      match /rides/{rideId} {
        allow read, write: if request.auth != null;
      }
    }
    
    // Global activities (for admin access)
    match /activities/{activityId} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### Collection Indexes (Required)

```
drivers:
  - dateRegistered (desc)
  - isActive (asc)
  - lastUpdated (desc)

activities:
  - timestamp (desc)
  - activityType (asc), timestamp (desc)
  - userId (asc), timestamp (desc)

users:
  - createdAt (desc)
  - email (asc)
```

## 🔗 API Compatibility

### Mobile App Methods

```dart
// Driver operations
DriverService.addDriver(Driver driver)
DriverService.updateDriver(Driver driver) 
DriverService.getDrivers()
DriverService.deleteDriver(String id)

// Sync operations
SyncService.syncAll()
SyncService.syncDriver(Driver driver)
SyncService.downloadFromFirebase()
```

### Web Admin Methods

```javascript
// Driver operations
handleAddDriver() // Creates with mobile app field names
editDriver(driverId) // Uses fullName, businessPermitNumber
loadDrivers() // Queries with dateRegistered ordering
deleteDriver(driverId) // Removes from shared collection

// Sync operations  
manualReload() // Forces data refresh
setupRealtimeListeners() // Real-time Firebase listeners
loadDashboardData() // Loads all shared data
```

## 📈 Performance Optimization

### Operation Tracking

- **Counter Display**: Shows Firestore read/write operations
- **Efficient Queries**: Uses indexes and limits
- **Real-time Updates**: Only updates when data changes
- **Batch Operations**: Groups related database calls

### Caching Strategy

- **Mobile App**: Local Hive database for offline access
- **Web Admin**: Browser cache for static assets
- **Firebase**: Automatic caching for repeated queries

## 🔐 Security & Access Control

### Authentication Flow

```
1. Admin Login (selayrojazeljade2@gmail.com)
2. Firebase Auth verification
3. Admin record check in admins collection
4. Role-based access granted
5. Session persisted until logout
```

### Data Access Patterns

```
Mobile App: Read/Write own user data + Read shared drivers
Web Admin: Read/Write all data (admin access)
Security: Firebase Auth + Firestore rules
Validation: Client-side + Security rules
```

## 🚨 Troubleshooting

### Common Integration Issues

#### Driver Not Syncing

```
Problem: Driver added in mobile app not showing in web admin
Solution: Click "Reload" button or check Firestore rules
```

#### QR Code Not Working

```
Problem: Mobile app can't scan web admin QR codes
Solution: Verify QR data uses enhanced JSON format
```

#### Activity Data Missing

```
Problem: No activities showing in dashboard
Solution: Check both global and user-nested collections
```

#### Authentication Issues

```
Problem: Can't login to web admin
Solution: Use selayrojazeljade2@gmail.com or create admin account
```

## ✅ Integration Verification Checklist

### Database Structure

- [ ] Same Firebase project (qride-new-2025)
- [ ] Matching field names (fullName, businessPermitNumber, dateRegistered)
- [ ] Compatible timestamps (Firebase Timestamp objects)
- [ ] Identical collection names

### QR Code Compatibility

- [ ] Enhanced JSON format with security hash
- [ ] Mobile app can scan web admin QR codes
- [ ] QR codes include driver metadata
- [ ] Version 2.0 format compatibility

### Real-Time Sync

- [ ] Web admin shows mobile app changes
- [ ] Mobile app syncs web admin changes
- [ ] Activity feed updates instantly
- [ ] Statistics reflect real data

### Data Consistency

- [ ] Same data models across platforms
- [ ] Consistent field validation
- [ ] Proper timestamp handling
- [ ] Unified user authentication

---

**🎯 Result: One Database, Two Platforms, Perfect Sync**

*The QRide system now uses a unified Firestore database ensuring seamless data sharing between the
mobile app and web admin dashboard.*