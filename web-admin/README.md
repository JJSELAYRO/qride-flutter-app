# 🚗 QRide Web Admin Dashboard

Professional Flutter web admin dashboard for the QRide safety system with real-time driver
management, analytics, and Firebase synchronization.

## ✨ Features

### 🔐 Authentication & Security

- **Firebase Authentication** - Secure admin login with email/password
- **Admin Account Creation** - Built-in admin account creation with validation
- **Password Reset** - Email-based password recovery
- **Session Management** - Automatic logout and session handling

### 👥 Driver Management

- **Real-time Driver Registry** - Live synchronization with mobile app
- **CRUD Operations** - Add, edit, view, and delete drivers
- **QR Code Generation** - Automatic QR code creation for each driver
- **Search & Filters** - Advanced filtering by status, name, plate number
- **Data Export** - Export driver data (coming soon)
- **Batch Operations** - Bulk driver management (coming soon)

### 📊 Analytics & Reports

- **Real-time Dashboard** - Live statistics and system status
- **Driver Analytics** - Registration trends and activity metrics
- **User Analytics** - User engagement and onboarding stats
- **Ride Analytics** - Trip data and safety message success rates
- **Safety Metrics** - Emergency alerts and system performance
- **Interactive Charts** - Visual data representation (planned)

### 🌐 Real-time Synchronization

- **Firebase Firestore** - Real-time database synchronization
- **Live Updates** - Instant updates across web and mobile
- **Offline Support** - Graceful handling of connection issues
- **Data Integrity** - Conflict resolution and data validation

### 🎨 Modern UI/UX

- **Material Design 3** - Latest Material Design principles
- **Responsive Layout** - Works on desktop, tablet, and mobile
- **Dark/Light Theme** - Theme switching (planned)
- **Smooth Animations** - Professional transitions and effects
- **Professional Typography** - Google Fonts (Inter) integration

## 🏗️ Architecture

### Frontend

- **Flutter Web** - Cross-platform web application
- **Material Design 3** - Modern UI components
- **Provider State Management** - Reactive state management
- **Go Router** - Advanced routing and navigation
- **Responsive Framework** - Multi-device support

### Backend & Services

- **Firebase Firestore** - Real-time NoSQL database
- **Firebase Auth** - User authentication and management
- **Firebase Storage** - File and asset storage
- **Real-time Listeners** - Live data synchronization

### Data Models

- **Driver Model** - Comprehensive driver information
- **User Model** - User account and profile data
- **Activity Model** - System activity and audit logs
- **RideLog Model** - Trip records and safety data

## 🚀 Quick Start

### Prerequisites

- Flutter SDK (>=3.9.0)
- Dart SDK (>=3.9.0)
- Web browser (Chrome, Firefox, Safari, Edge)
- Firebase project (qride-new-2025)

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd app/web-admin
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Generate model files**
   ```bash
   flutter packages pub run build_runner build
   ```

4. **Build for web**
   ```bash
   flutter build web
   ```

5. **Serve locally**
   ```bash
   cd build/web
   python -m http.server 8080
   ```

6. **Access the dashboard**
   Open your browser and navigate to:
    - http://localhost:8080
    - http://127.0.0.1:8080

### First Time Setup

1. **Create Administrator Account**
    - Open the web admin dashboard
    - Click "Create Admin Account" on login screen
    - Use an email containing "admin" (e.g., admin@qride.com)
    - Set a secure password (minimum 6 characters)

2. **Login to Dashboard**
    - Use your admin credentials to sign in
    - Explore the dashboard and driver management features

## 📱 Integration with Mobile App

The web admin dashboard is fully synchronized with the QRide mobile app:

### Shared Firebase Project

- **Project ID**: qride-new-2025
- **Collections**: drivers, users, ride_logs, activities
- **Real-time Sync**: Bi-directional data synchronization

### Data Flow

1. **Mobile App** ← → **Firebase Firestore** ← → **Web Admin**
2. Driver registration on web → Instantly available on mobile
3. QR code scans on mobile → Real-time updates on web dashboard
4. User activities → Live activity feed on web admin

## 🔧 Configuration

### Firebase Setup

The web admin uses the same Firebase configuration as the mobile app:

```dart
// Firebase configuration (already configured)
Project ID: qride-new-2025
Auth Domain: qride-new-2025.firebaseapp.com
Storage Bucket: qride-new-2025.firebasestorage.app
```

### Environment Variables

No additional environment variables required - all configuration is handled through Firebase.

## 📋 Usage Guide

### Dashboard Overview

- **System Status** - Real-time connection status and sync information
- **Quick Stats** - Driver count, user metrics, ride statistics
- **Recent Activity** - Latest system activities and user actions
- **Top Drivers** - Most active drivers by ride count

### Driver Management

1. **Add New Driver**
    - Click "Add Driver" button
    - Fill in driver details (name, plate, permit)
    - System automatically generates QR code
    - Driver instantly available on mobile app

2. **Edit Driver Information**
    - Click edit icon on any driver row
    - Update information as needed
    - Changes sync immediately across all platforms

3. **View QR Code**
    - Click QR code icon to view driver's QR code
    - QR code contains encrypted driver information
    - Can be downloaded for printing (coming soon)

4. **Search and Filter**
    - Use search bar to find specific drivers
    - Filter by active/inactive status
    - Real-time search results

### User Management (Coming Soon)

- View registered users
- Monitor user onboarding status
- Emergency contact management
- User activity tracking

### Analytics & Reports (Coming Soon)

- Detailed driver registration analytics
- User engagement metrics
- Safety system performance reports
- Custom date range filtering

## 🛠️ Development

### Project Structure

```
web-admin/
├── lib/
│   ├── models/          # Data models (Driver, User, Activity, etc.)
│   ├── services/        # Business logic and Firebase integration
│   ├── screens/         # UI screens and pages
│   ├── widgets/         # Reusable UI components
│   └── main.dart        # Application entry point
├── web/                 # Web-specific assets
├── assets/              # Images, icons, animations
└── build/web/           # Built web application
```

### Key Services

- **AuthService** - Firebase authentication management
- **DriverService** - Driver CRUD operations and real-time sync
- **AnalyticsService** - Data aggregation and analytics
- **Navigation** - App routing and navigation management

### Building and Deployment

#### Development Build

```bash
flutter run -d chrome  # Run in development mode
```

#### Production Build

```bash
flutter build web --release  # Build for production
```

#### Hosting Options

- **Firebase Hosting** - Recommended for Firebase integration
- **Netlify** - Simple static hosting
- **Vercel** - Modern web hosting
- **Apache/Nginx** - Traditional web server hosting

## 🔒 Security Features

### Authentication Security

- Firebase Authentication with secure token management
- Admin-only access with email validation
- Session timeout and automatic logout
- Password complexity requirements

### Data Security

- Real-time data validation
- Secure API communication (HTTPS)
- Input sanitization and validation
- Error handling without data exposure

### Access Control

- Role-based access (admin only)
- Protected routes with authentication guards
- Secure data operations with user verification

## 🚀 Performance

### Optimizations

- **Tree Shaking** - Removes unused code (99.4% icon reduction)
- **Code Splitting** - Efficient loading of application parts
- **Asset Optimization** - Compressed images and assets
- **Caching** - Browser caching for improved load times

### Real-time Performance

- **Efficient Listeners** - Optimized Firebase listeners
- **State Management** - Provider for reactive UI updates
- **Memory Management** - Proper resource cleanup

## 🌟 Roadmap

### Phase 1 (Current)

- ✅ Core dashboard with driver management
- ✅ Real-time Firebase synchronization
- ✅ Modern responsive UI
- ✅ Authentication and security

### Phase 2 (Next)

- 📊 Advanced analytics with interactive charts
- 👥 Complete user management system
- 📱 Enhanced mobile integration
- 🔄 Data export/import functionality

### Phase 3 (Future)

- 🌙 Dark theme support
- 📧 Email notifications and alerts
- 📈 Advanced reporting system
- 🔌 API endpoints for third-party integration

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📞 Support

For support and questions:

- Create an issue in the repository
- Check the documentation
- Review the mobile app integration guide

## 📄 License

This project is part of the QRide safety system. All rights reserved.

---

**🎉 QRide Web Admin Dashboard v1.0.0**

*Professional web admin dashboard for QRide safety system with real-time driver management,
analytics, and Firebase synchronization. Built with Flutter for modern web browsers.*