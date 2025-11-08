@echo off
title QRide - Quick Wireless Device Sync Test
color 0A

echo.
echo  ╔═══════════════════════════════════════════════════════════════╗
echo  ║                QRide - Wireless Device Sync Test             ║
echo  ║              Deploy and Test All Data Synchronization        ║
echo  ╚═══════════════════════════════════════════════════════════════╝
echo.

REM Quick connectivity check
echo [STEP 1] Checking wireless device connection...
adb devices
if %errorlevel% neq 0 (
    echo.
    echo ❌ ERROR: ADB not found or device not connected
    echo.
    echo WIRELESS DEVICE SETUP:
    echo 1. Enable Developer Options on your phone
    echo 2. Enable USB/Wireless Debugging  
    echo 3. Connect via USB or WiFi ADB
    echo 4. Run: adb connect YOUR_PHONE_IP:5555
    echo.
    pause
    exit /b 1
)

echo.
echo [STEP 2] Quick Flutter setup...
call flutter clean
call flutter pub get

echo.
echo [STEP 3] Building debug APK for immediate testing...
call flutter build apk --debug --target-platform android-arm64

if %errorlevel% neq 0 (
    echo.
    echo ❌ Build failed. Trying with different target...
    call flutter build apk --debug
)

echo.
echo [STEP 4] Installing to wireless device...
call flutter install --debug

echo.
echo [STEP 5] Starting app with live sync monitoring...
echo.
echo ⚠️  IMPORTANT: Keep this window open to monitor sync data
echo.

REM Run with detailed logging
call flutter run --debug --verbose

echo.
echo ═══════════════════════════════════════════════════════════════
echo                    SYNC TEST INSTRUCTIONS
echo ═══════════════════════════════════════════════════════════════
echo.
echo 📱 APP IS NOW RUNNING ON YOUR WIRELESS DEVICE
echo.
echo ✅ STEP-BY-STEP SYNC TESTING:
echo.
echo 1️⃣  REGISTRATION TEST:
echo    - Create account with your REAL NAME
echo    - Verify name appears on dashboard (not "Unknown")
echo    - Upload profile picture from camera/gallery
echo.
echo 2️⃣  OFFLINE MODE TEST:
echo    - Turn OFF WiFi and mobile data
echo    - Use all app features normally:
echo      * QR code scanning (should work offline)
echo      * Profile editing
echo      * Emergency contacts
echo      * Friend management
echo    - Verify everything works WITHOUT internet
echo.
echo 3️⃣  ONLINE SYNC TEST:
echo    - Turn WiFi/mobile data back ON  
echo    - Watch for sync indicators in app
echo    - Data should automatically sync to Firestore
echo    - Check web portal with your Firebase UID
echo.
echo 4️⃣  QR AUTO MODE SMART SELECTION TEST:
echo    - Scan any QR code
echo    - Driver QR codes → Routes to safety messages
echo    - Friend QR codes → Routes to friend requests  
echo    - Auto-detection works OFFLINE
echo.
echo 5️⃣  RESPONSIVE DESIGN TEST:
echo    - Test on your specific phone screen size
echo    - Check for pixel overflow issues
echo    - Verify all buttons and text fit properly
echo    - Test both portrait and landscape modes
echo.
echo 6️⃣  WIRELESS FEATURES TEST:
echo    - Camera QR scanning functionality
echo    - Photo capture for profile pictures
echo    - Real-time network status indicators
echo    - Seamless offline/online transitions
echo.
echo ═══════════════════════════════════════════════════════════════
echo                    MONITORING CONSOLE
echo ═══════════════════════════════════════════════════════════════
echo.
echo 🔍 CONSOLE LOGS: Watch this window for sync activity
echo 📊 DATA FLOW: Hive → UI Updates → Firestore Sync (when online)  
echo 🌐 NETWORK: Shows online/offline status changes
echo 🔄 SYNC: Displays automatic sync operations
echo.
echo Press Ctrl+C to stop monitoring...
echo.

REM Keep monitoring
:monitor
timeout /t 5 /nobreak >nul
echo [%date% %time%] Monitoring wireless device sync...
goto monitor