# 📱 QRide APK Build & Install Guide for Infinix X6885

## 🔥 **Quick Build & Install Process**

### Method 1: Use Existing Build Script (Recommended)

1. **Run the Simple Build Script:**
   ```cmd
   build_simple_apk.bat
   ```
   This will:
    - Clean the project
    - Get dependencies
    - Build release APK (or debug as fallback)
    - Copy APK to `community_release` folder

2. **APK Location:**
   ```
   community_release/QRide-v1.0.0-Community-Release.apk
   ```

### Method 2: Manual Flutter Build

If you prefer manual control:

```cmd
# Clean project
flutter clean

# Get dependencies
flutter pub get

# Build release APK
flutter build apk --release

# Or build debug APK (if release fails)
flutter build apk --debug
```

**APK will be located at:**

- Release: `build/app/outputs/flutter-apk/app-release.apk`
- Debug: `build/app/outputs/flutter-apk/app-debug.apk`

## 📲 **Installing on Infinix X6885**

### Option A: Direct Device Connection (USB Debugging)

1. **Enable Developer Options on Infinix X6885:**
    - Go to `Settings` → `About Phone`
    - Tap `Build Number` 7 times
    - Developer options will be enabled

2. **Enable USB Debugging:**
    - Go to `Settings` → `Developer Options`
    - Enable `USB Debugging`
    - Enable `Install via USB` (if available)

3. **Connect Device and Install:**
   ```cmd
   # Check if device is connected
   flutter devices
   
   # Install and run directly
   flutter install --device-id=<your-infinix-device-id>
   
   # Or install APK using ADB
   adb install community_release/QRide-v1.0.0-Community-Release.apk
   ```

### Option B: APK Transfer and Manual Install

1. **Transfer APK to Infinix X6885:**
    - **Via USB Cable:** Copy APK to phone storage
    - **Via Cloud:** Upload to Google Drive/Dropbox, download on phone
    - **Via Bluetooth:** Send from PC to phone
    - **Via Email:** Email APK to yourself, download on phone

2. **Install APK on Infinix X6885:**
    - Open File Manager on phone
    - Navigate to APK location
    - Tap on `QRide-v1.0.0-Community-Release.apk`
    - Allow "Install from Unknown Sources" if prompted
    - Tap "Install"

### Option C: Flutter Run Command (Direct Install & Run)

```cmd
# Connect Infinix X6885 via USB with debugging enabled
flutter run --release
```

This will build and install the app directly on your connected device.

## 🔧 **Infinix X6885 Specific Settings**

### Required Permissions for QRide:

1. **Camera** - For QR code scanning
2. **Location** - For trip tracking
3. **SMS** - For emergency messaging
4. **Contacts** - For emergency contacts
5. **Phone** - For emergency calling
6. **Storage** - For local data storage

### Infinix-Specific Setup:

1. **Battery Optimization:**
    - Go to `Settings` → `Battery` → `Power Marathon`
    - Add QRide to "Protected Apps" list
    - This prevents the app from being killed in background

2. **Auto-Start Management:**
    - Go to `Settings` → `Apps` → `Auto-start Manager`
    - Enable auto-start for QRide

3. **Notification Settings:**
    - Go to `Settings` → `Notifications`
    - Enable all notifications for QRide
    - Set to "Important" or "High Priority"

## 🚀 **Complete Commands for Quick Install**

### One-Line Install Process:

```cmd
# Build and install in one go (if device connected)
flutter clean && flutter pub get && flutter run --release
```

### Or step-by-step:

```cmd
# 1. Build APK
build_simple_apk.bat

# 2. Install on connected device
adb install community_release/QRide-v1.0.0-Community-Release.apk

# 3. Launch app
adb shell am start -n com.qride.app/com.qride.app.MainActivity
```

## 📋 **Pre-Installation Checklist**

- [ ] Flutter SDK installed and in PATH
- [ ] Android SDK and ADB available
- [ ] Infinix X6885 developer options enabled
- [ ] USB debugging enabled on device
- [ ] Device connected and recognized (`adb devices`)
- [ ] All dependencies resolved (`flutter pub get`)

## 🔍 **Troubleshooting Common Issues**

### Issue: "App not installed" error

**Solution:**

- Uninstall any previous version first
- Enable "Install from Unknown Sources"
- Clear download/install cache

### Issue: Device not recognized

**Solution:**

```cmd
# Check device connection
adb devices

# If not listed, restart ADB
adb kill-server
adb start-server
```

### Issue: Build failures

**Solution:**

```cmd
# Clean and rebuild
flutter clean
flutter pub get
flutter build apk --debug  # Try debug first
```

### Issue: Permissions denied on Infinix

**Solution:**

- Go to `Settings` → `Apps` → `QRide` → `Permissions`
- Enable all required permissions manually
- Check "Special app access" settings

## 📱 **Device Specs Verification**

**Infinix X6885 Compatibility:**

- ✅ Android 11+ (QRide minimum requirement)
- ✅ 4GB+ RAM (QRide works with 2GB+)
- ✅ ARM64 architecture (Flutter supports)
- ✅ 32GB+ storage (QRide needs ~100MB)

## 🎯 **Final Installation Command**

For the quickest installation on your Infinix X6885:

```cmd
# One command to rule them all
build_simple_apk.bat && adb install community_release/QRide-v1.0.0-Community-Release.apk
```

## 📞 **Post-Installation Setup on Infinix X6885**

1. **Open QRide app**
2. **Grant all permissions** when prompted
3. **Create account** or **sign in**
4. **Add emergency contact** (the one showing in your logs: 09676748338)
5. **Test QR code scanning** functionality
6. **Verify SMS permissions** work correctly

Your Infinix X6885 should now have QRide installed and working with the latest phone number
persistence fixes!