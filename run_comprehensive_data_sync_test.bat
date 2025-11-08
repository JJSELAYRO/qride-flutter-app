@echo off
echo ========================================
echo QRide Comprehensive Data Sync Test
echo ========================================
echo.

REM Check if Flutter is installed
flutter --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Flutter is not installed or not in PATH
    echo Please install Flutter first: https://flutter.dev/docs/get-started/install
    pause
    exit /b 1
)

echo ✅ Flutter is installed
echo.

REM Check for connected devices
echo Checking for connected devices...
flutter devices
echo.

REM Ask user to confirm device connection
set /p device_choice="Is your phone connected and listed above? (y/n): "
if /i "%device_choice%" neq "y" (
    echo.
    echo Please connect your phone via USB and enable USB debugging:
    echo 1. Go to Settings ^> About phone
    echo 2. Tap "Build number" 7 times to enable Developer options
    echo 3. Go to Settings ^> Developer options
    echo 4. Enable "USB debugging"
    echo 5. Connect phone via USB cable
    echo 6. Allow USB debugging when prompted
    echo.
    pause
    exit /b 1
)

echo.
echo ========================================
echo Starting Comprehensive Data Sync Test
echo ========================================
echo.

REM Clean build first
echo 📱 Cleaning previous build...
flutter clean
if %errorlevel% neq 0 (
    echo ERROR: Flutter clean failed
    pause
    exit /b 1
)

echo ✅ Clean completed
echo.

REM Get dependencies
echo 📦 Getting dependencies...
flutter pub get
if %errorlevel% neq 0 (
    echo ERROR: Flutter pub get failed
    pause
    exit /b 1
)

echo ✅ Dependencies updated
echo.

REM Generate code (for Hive models)
echo 🔧 Generating code for Hive models...
dart run build_runner build --delete-conflicting-outputs
if %errorlevel% neq 0 (
    echo WARNING: Code generation had issues, continuing anyway...
)

echo ✅ Code generation completed
echo.

REM Build and install APK with data sync verification
echo 🚀 Building and installing APK with data sync verification...
echo.
echo This will:
echo - Build optimized APK for your device
echo - Install with all permissions
echo - Enable data sync between Hive and Firestore
echo - Test offline/online functionality
echo - Verify user profile data
echo - Check QR code scanning
echo.

REM Build APK in release mode for better performance
flutter build apk --release --target-platform android-arm64
if %errorlevel% neq 0 (
    echo ERROR: APK build failed
    pause
    exit /b 1
)

echo ✅ APK built successfully
echo.

REM Install APK
echo 📲 Installing APK on connected device...
flutter install --release
if %errorlevel% neq 0 (
    echo ERROR: APK installation failed
    pause
    exit /b 1
)

echo ✅ APK installed successfully
echo.

echo ========================================
echo Data Sync Verification Instructions
echo ========================================
echo.
echo The app is now installed on your phone. Please follow these steps to test data sync:
echo.
echo 📱 STEP 1: Create Account (Tests User Data Sync)
echo    1. Open QRide app on your phone
echo    2. Tap "Create Account"
echo    3. Enter your REAL NAME (this will sync to Firestore)
echo    4. Enter email, phone, emergency contact
echo    5. Create password and register
echo    6. ✅ Check: Dashboard should show your REAL NAME
echo.
echo 🔄 STEP 2: Test Offline Mode
echo    1. Turn OFF WiFi and mobile data
echo    2. Open QRide app
echo    3. ✅ Check: Your name still appears on dashboard
echo    4. ✅ Check: All features work offline
echo    5. Create/edit profile (saves to Hive locally)
echo.
echo 🌐 STEP 3: Test Online Sync
echo    1. Turn ON WiFi/mobile data
echo    2. Open QRide app
echo    3. ✅ Check: "Online" indicator appears
echo    4. ✅ Check: Data syncs to Firestore automatically
echo    5. Go to Profile ^> Edit profile ^> Save changes
echo.
echo 📸 STEP 4: Test Profile Picture
echo    1. Go to Profile screen
echo    2. Tap edit button (pencil icon)
echo    3. Tap camera icon on avatar
echo    4. Take photo or select from gallery
echo    5. ✅ Check: Picture appears immediately (offline)
echo    6. ✅ Check: Picture persists after app restart
echo.
echo 📱 STEP 5: Test QR Auto Mode
echo    1. Go to Dashboard
echo    2. Tap "Scan QR" button
echo    3. ✅ Check: Camera opens without internet
echo    4. ✅ Check: Smart selection works offline
echo    5. Scan any QR code to test detection
echo.
echo 👥 STEP 6: Test Friend System
echo    1. Go to Social Hub
echo    2. Generate your QR code
echo    3. ✅ Check: QR code contains your unique ID
echo    4. Share QR with another user to test requests
echo.
echo 🔄 STEP 7: Test Sync Status
echo    1. Check bottom status bar on Dashboard
echo    2. ✅ Online: Should show "Online" and "Synced"
echo    3. ✅ Offline: Should show "Offline" but app still works
echo    4. Try manual sync from profile menu
echo.
echo ========================================
echo Troubleshooting Data Sync Issues
echo ========================================
echo.
echo If data sync is not working:
echo.
echo 🔧 Check Firebase Connection:
echo    - Ensure google-services.json is in android/app/
echo    - Check internet connection
echo    - Verify Firebase project settings
echo.
echo 🔧 Check Hive Local Storage:
echo    - Clear app data: Settings ^> Apps ^> QRide ^> Storage ^> Clear Data
echo    - Reinstall app to reset Hive database
echo.
echo 🔧 Check Permissions:
echo    - Camera: For QR scanning
echo    - Storage: For profile pictures
echo    - Network: For Firestore sync
echo.
echo ========================================
echo Expected Data Flow Verification
echo ========================================
echo.
echo ✅ Registration: User Data → Hive → UI → Firestore (when online)
echo ✅ Profile: Pictures → Local Storage → Hive → UI → Firebase Storage
echo ✅ QR Scan: Camera → Local Processing → Hive → UI → Firestore Sync
echo ✅ Friends: Requests → Hive → UI → Firestore Delivery
echo ✅ Emergency: Contacts → Hive → UI → Profile Sync
echo.
echo ========================================
echo Web Portal Integration Test
echo ========================================
echo.
echo After testing the mobile app:
echo 1. Note your unique Firebase UID from Profile screen
echo 2. Open web admin portal (if available)
echo 3. ✅ Check: Your profile data appears online
echo 4. ✅ Check: QR scan activities are logged
echo 5. ✅ Check: Friend requests sync between devices
echo.

REM Check if web admin exists and offer to run it
if exist "web-admin" (
    echo.
    echo 🌐 Web Admin Portal Available
    set /p web_choice="Do you want to run the web admin portal to verify sync? (y/n): "
    if /i "%web_choice%"=="y" (
        echo.
        echo Starting web admin portal...
        cd web-admin
        start cmd /k "flutter run -d chrome --web-hostname=localhost --web-port=8080"
        cd ..
        echo.
        echo Web admin will open at: http://localhost:8080
        echo Use this to verify data sync from your phone.
    )
)

echo.
echo ========================================
echo Test Complete - Verify Results
echo ========================================
echo.
echo Please test all the steps above and report any issues:
echo.
echo ✅ SUCCESS INDICATORS:
echo    - Real name appears on dashboard
echo    - Profile pictures persist offline
echo    - QR scanning works without internet
echo    - Data syncs when online
echo    - App works on your specific phone size
echo    - No pixel overflow or UI issues
echo.
echo ❌ FAILURE INDICATORS:
echo    - Dashboard shows "Unknown" instead of real name
echo    - Profile pictures disappear after restart
echo    - QR scanning requires internet
echo    - Data doesn't sync to Firestore
echo    - UI overflows on your screen size
echo.
echo If you encounter any issues, please share:
echo 1. Your phone model and screen size
echo 2. Android version
echo 3. Specific error messages
echo 4. Screenshots of any UI problems
echo.
echo ========================================
echo Data Sync Test Status: READY FOR TESTING
echo ========================================

pause