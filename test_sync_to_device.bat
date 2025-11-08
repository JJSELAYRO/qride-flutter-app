@echo off
echo ================================================================
echo QRide App - Complete Sync Test to Wireless Device
echo ================================================================
echo.

REM Check if Flutter is installed
flutter --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Flutter is not installed or not in PATH
    echo Please install Flutter first: https://flutter.dev/docs/get-started/install
    pause
    exit /b 1
)

echo [1/8] Checking Flutter environment...
flutter doctor

echo.
echo [2/8] Getting dependencies...
flutter pub get

echo.
echo [3/8] Generating code files...
flutter packages pub run build_runner build --delete-conflicting-outputs

echo.
echo [4/8] Checking connected devices...
flutter devices

echo.
echo [5/8] Cleaning previous builds...
flutter clean
flutter pub get

echo.
echo [6/8] Building APK for device testing...
flutter build apk --debug

echo.
echo [7/8] Installing to connected wireless device...
flutter install --debug

echo.
echo [8/8] Running app with sync testing...
flutter run --debug

echo.
echo ================================================================
echo SYNC TESTING INSTRUCTIONS:
echo ================================================================
echo.
echo 1. APP INSTALLATION:
echo    - App should now be running on your wireless device
echo    - Check if QRide icon appears in app drawer
echo.
echo 2. DATA SYNC TESTING:
echo    a) REGISTRATION TEST:
echo       - Create new account with real name
echo       - Check if name appears on dashboard
echo       - Verify profile picture upload works
echo.
echo    b) OFFLINE MODE TEST:
echo       - Turn off WiFi/mobile data
echo       - Use all app features (QR scan, profile, etc.)
echo       - Verify everything works without internet
echo.
echo    c) ONLINE SYNC TEST:
echo       - Turn WiFi/mobile data back on
echo       - Watch for automatic sync indicators
echo       - Check web portal for data synchronization
echo.
echo    d) QR AUTO MODE TEST:
echo       - Scan driver QR codes (routes to safety)
echo       - Scan friend QR codes (routes to friends)
echo       - Verify auto-detection works offline
echo.
echo    e) RESPONSIVE DESIGN TEST:
echo       - Test on your phone screen size
echo       - Check for any overflow issues
echo       - Verify all elements fit properly
echo.
echo 3. WIRELESS DEVICE FEATURES:
echo    - Camera QR scanning
echo    - Profile picture capture
echo    - Real-time sync indicators
echo    - Offline persistence
echo.
echo ================================================================
echo Press any key to continue monitoring...
pause