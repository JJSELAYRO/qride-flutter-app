# QRide Firebase Web Admin Dashboard

A comprehensive web-based admin dashboard for the QRide safety app, powered by Firebase for
real-time data management and analytics.

## 🚀 Features

### Real-Time Analytics

- **Live User Metrics**: Track total users, active users, and growth trends
- **Safety Intelligence**: Monitor emergency alerts, response times, and safety scores
- **Message Analytics**: Analyze SMS and app notification delivery rates
- **Scan Analytics**: Track QR code scans by type (driver, friend, emergency)

### User Management

- **User Directory**: Browse and search all registered users
- **Detailed Profiles**: View user activity history, emergency contacts, and safety scores
- **Status Monitoring**: Track online/offline status and last activity
- **Premium Users**: Identify users with enhanced safety features

### Real-Time Activity Feed

- **Live Updates**: Real-time stream of user activities and system events
- **Emergency Alerts**: Immediate notifications for safety incidents
- **Activity Details**: Comprehensive information about each user interaction
- **Export Capabilities**: Download activity data for analysis

## 🔥 Firebase Integration

### Data Sources

The dashboard connects to your Firebase project and reads from:

- **Users Collection**: User profiles, authentication data, and preferences
- **Activities Collection**: User activities, rides, and interactions
- **Messages Collection**: SMS logs, notifications, and delivery status
- **Real-time Database**: Live metrics and system status

### Configuration

Update the Firebase configuration in `scripts/firebase-config.js`:

```javascript
const firebaseConfig = {
    apiKey: "your-api-key",
    authDomain: "your-project.firebaseapp.com",
    databaseURL: "https://your-project-rtdb.region.firebasedatabase.app",
    projectId: "your-project-id",
    storageBucket: "your-project.appspot.com",
    messagingSenderId: "your-sender-id",
    appId: "your-app-id"
};
```

## 📊 Data Structure

### Expected Firebase Collections

#### Users Collection (`/users`)

```javascript
{
  "uid": {
    "displayName": "User Name",
    "email": "user@email.com",
    "phoneNumber": "+63 917 123 4567",
    "photoURL": "https://...",
    "createdAt": timestamp,
    "lastLoginTime": timestamp,
    "isOnline": boolean,
    "location": "City, Country",
    "emergencyContacts": [...],
    "emailVerified": boolean
  }
}
```

#### Activities Collection (`/activities` or `/rides`)

```javascript
{
  "activityId": {
    "userId": "user-uid",
    "type": "ride|scan|emergency|message",
    "passengerName": "User Name",
    "driverName": "Driver Name",
    "plateNumber": "ABC-1234",
    "location": "Location Name",
    "createdAt": timestamp,
    "status": "completed|pending|failed",
    "emergencyContacts": [...]
  }
}
```

#### Messages Collection (`/messages`)

```javascript
{
  "messageId": {
    "userId": "user-uid",
    "content": "Message content",
    "recipient": "+63 917 123 4567",
    "type": "sms|app|push",
    "status": "sent|pending|failed",
    "createdAt": timestamp
  }
}
```

## 🛠️ Setup Instructions

1. **Clone the Repository**
   ```bash
   git clone <repository-url>
   cd web-admin
   ```

2. **Configure Firebase**
    - Update `scripts/firebase-config.js` with your project credentials
    - Ensure Firestore rules allow admin access
    - Set up real-time database for live metrics

3. **Deploy the Dashboard**
    - Upload files to your web server
    - Or use Firebase Hosting:
   ```bash
   firebase deploy --only hosting
   ```

4. **Access the Dashboard**
    - Open `index.html` in a web browser
    - The dashboard will automatically connect to Firebase
    - Real-time data will begin loading immediately

## 🔧 Customization

### Adding New Metrics

Extend the analytics engine by modifying `scripts/analytics-engine.js`:

- Add new chart types in `initializeCharts()`
- Create data processing functions for your metrics
- Update the Firebase listeners for real-time updates

### Modifying User Interface

Customize the appearance by editing:

- `styles/modern-admin.css` - Main styles
- `styles/components.css` - Component-specific styles
- `styles/responsive.css` - Mobile responsiveness

### Extending Data Sources

Add new Firebase collections by updating:

- `scripts/firebase-config.js` - Add new data fetching methods
- `scripts/analytics-engine.js` - Process new data types
- `index.html` - Add UI elements for new data

## 📱 Mobile Responsive

The dashboard is fully responsive and works on:

- Desktop computers (1200px+)
- Tablets (768px - 1199px)
- Mobile phones (below 768px)

## 🔒 Security

- Uses Firebase Authentication for secure access
- Implements Firestore security rules
- Supports admin role verification
- Includes data validation and sanitization

## 📈 Performance

- Real-time updates with Firebase listeners
- Efficient data pagination
- Optimized chart rendering with Chart.js
- Lazy loading for large datasets
- Client-side caching for improved performance

## 🛟 Support

For issues or questions:

1. Check the browser console for Firebase connection errors
2. Verify Firebase project configuration
3. Ensure proper Firestore security rules
4. Review network connectivity to Firebase services

## 📄 License

This project is part of the QRide safety application suite.