# 🚗 QRide Web Admin Dashboard - Setup Guide

## 🎯 Quick Start

### 1. Open the Web Admin Dashboard

```bash
# Navigate to the web-admin folder
cd web-admin

# Open the dashboard in your browser
.\run_web_admin_simple.bat
```

### 2. First Time Login Setup

1. **Open the URL**: `file://C:\User\selay\AndroidStudioProjects\app\web-admin\web\index.html`
2. **Create Admin Account**:
    - Email: `selayrojazeljade2@gmail.com` (pre-filled)
    - Password: Create a secure password (minimum 6 characters)
    - Click "Create Admin Account"
3. **Sign In** with your new credentials

## 🔐 Firebase Authentication

### Admin Email Configuration

- **Primary Admin**: `selayrojazeljade2@gmail.com`
- **Alternative Admins**: Any email containing "admin"
- **Security**: Role-based access control
- **Session**: Persistent login state

### Login Process

```
Login: Firebase Authentication
Admin Email: selayrojazeljade2@gmail.com
Security: Role-based access control
Session: Persistent login state
```

## 👥 Driver Management Features

### ✅ Complete CRUD Operations

- **Create**: Add new drivers with validation
- **Read**: View all registered drivers
- **Update**: Edit existing driver information
- **Delete**: Remove drivers with confirmation

### 🔍 Search & Filter

- **Real-time Search**: Filter by name, plate, or permit number
- **Status Filter**: Show active/inactive drivers
- **Live Results**: Instant filtering as you type

### 📱 Status Management

- **Active/Inactive Toggle**: Click status button to toggle
- **Visual Indicators**: Inactive drivers shown with reduced opacity
- **Batch Operations**: Future feature for bulk status changes

## 📊 Real-Time Dashboard

### Live Statistics

- **Total Drivers**: Real-time count with daily changes
- **Active Users**: User registration metrics
- **QR Scans**: Daily scan activity
- **Safety Alerts**: Emergency notification count

### System Monitoring

- **Connection Status**: Firebase connectivity indicator
- **Operation Counter**: Track Firestore usage (top-right corner)
- **Sync Status**: Real-time database synchronization
- **Live Updates**: Automatic data refresh every change

## 📱 QR Code Generation

### Features

- **Generate**: Create QR codes for each driver
- **Download**: Save as PNG files for printing
- **Format**: Mobile app compatible JSON format
- **Data**: Driver info + Firestore document ID

### QR Code Content

```json
{
  "driverId": "firestore_document_id",
  "driverName": "Driver Name",
  "plateNumber": "ABC-123",
  "permitNumber": "PERMIT-456",
  "timestamp": 1634567890000
}
```

## 🔄 Database Operations

### Firestore Integration

- **Read**: Load drivers from `drivers` collection
- **Write**: Add new driver records with timestamps
- **Update**: Modify existing data with `updatedAt` field
- **Delete**: Permanent removal with confirmation
- **Real-time**: Live updates across web and mobile

### Operation Tracking

- **Counter**: Displayed in dashboard header
- **Console Logs**: Detailed operation logging
- **Performance**: Optimized queries with proper indexing

## 📱 Mobile App Integration

### Shared Database

- **Project**: `qride-new-2025`
- **Collections**: `drivers`, `users`, `activities`, `admins`
- **Real-time Sync**: Bidirectional updates
- **Compatibility**: Same data models

### Sync Behavior

- **Web → Mobile**: Changes appear immediately in mobile app
- **Mobile → Web**: Click "Reload" button to see mobile changes
- **Data Consistency**: Single source of truth in Firestore

## 🎨 User Interface Features

### Modern Design

- **Material Design 3**: Latest design principles
- **Responsive Layout**: Works on desktop, tablet, mobile
- **Modern Icons**: Google Material Icons
- **Professional Colors**: Blue (#2563eb), Green (#10b981)

### Interactive Elements

- **Smooth Animations**: Professional transitions
- **Loading Indicators**: Visual feedback for operations
- **Toast Notifications**: Success/error messages
- **Modal Dialogs**: Clean overlay interfaces

## 📊 Analytics Dashboard

### Charts & Metrics

- **Driver Registration Trend**: Line chart showing monthly growth
- **Weekly QR Scans**: Bar chart of daily scan activity
- **Interactive Charts**: Hover for detailed information
- **Real-time Data**: Updates with actual database metrics

### Future Enhancements

- **Custom Date Ranges**: Filter analytics by period
- **Export Reports**: PDF/CSV report generation
- **Advanced Metrics**: Driver performance analytics

## 🛠️ Admin Features

### Complete Admin Panel

```
✅ Login/Logout - Secure authentication
✅ Driver CRUD - Create, Read, Update, Delete
✅ Search & Filter - Find drivers quickly
✅ Status Management - Activate/Deactivate
✅ QR Generation - Create scannable codes
✅ Data Export - Download CSV files
✅ Real-time Stats - Live dashboard metrics
✅ Operation Tracking - Monitor database usage
```

### Export Functionality

- **CSV Export**: Download complete driver database
- **File Format**: Excel-compatible CSV with headers
- **Filename**: `QRide_Drivers_YYYY-MM-DD.csv`
- **Data**: Name, Plate, Permit, Status, Created Date

## 🔧 Troubleshooting

### Common Issues

#### Firebase Connection Error

```
Error: auth/api-key-not-valid
Solution: API key has been updated to correct value
```

#### No Data Loading

```
Check: Internet connection
Check: Firebase project permissions
Action: Click "Reload" button in driver management
```

#### Login Problems

```
Issue: Can't create admin account
Check: Use selayrojazeljade2@gmail.com or email with "admin"
Check: Password minimum 6 characters
```

### Console Debugging

Open browser Developer Tools (F12) and check console for:

- `🎉 QRide Web Admin Initialized`
- `✅ Authenticated: your-email@gmail.com`
- `📊 Firestore operations: X`

## 🚀 Advanced Usage

### Console Commands

```javascript
// Export drivers data
qrideAdmin.exportDrivers()

// Manual reload
qrideAdmin.manualReload()

// Check operation count
qrideAdmin.operationCount()

// Check drivers count
qrideAdmin.driversCount()
```

### Browser Compatibility

- **Chrome**: Recommended ✅
- **Firefox**: Fully supported ✅
- **Edge**: Fully supported ✅
- **Safari**: Supported ✅

## 📞 Support

### Getting Help

1. Check browser console for error messages
2. Verify internet connection
3. Ensure Firebase project is active
4. Try refreshing the page
5. Use "Reload" button for data sync

### Contact Information

- **Project**: QRide Safety System
- **Admin Email**: selayrojazeljade2@gmail.com
- **Firebase Project**: qride-new-2025

---

**🎉 Welcome to QRide Web Admin Dashboard!**

*Professional web interface for managing your QRide safety system with real-time driver management,
analytics, and mobile app synchronization.*