@echo off
echo =====================================
echo QRide App - Fix Gradle Build Issue
echo =====================================
echo.

echo Step 1: Stopping any running Flutter processes...
taskkill /f /im dart.exe /t >nul 2>&1
taskkill /f /im flutter.exe /t >nul 2>&1
taskkill /f /im adb.exe /t >nul 2>&1

echo Step 2: Cleaning Flutter project...
flutter clean

echo Step 3: Getting Flutter dependencies...
flutter pub get

echo Step 4: Cleaning Gradle build cache...
cd android
if exist "build" (
    echo Removing Android build directory...
    rmdir /s /q build
)
if exist ".gradle" (
    echo Removing Gradle cache...
    rmdir /s /q .gradle
)
cd ..

echo Step 5: Cleaning app build directories...
if exist "build" (
    echo Removing main build directory...
    rmdir /s /q build
)

echo Step 6: Cleaning APK output directory specifically...
set APK_DIR="build\app\outputs\apk\debug"
if exist %APK_DIR% (
    echo Removing APK output directory...
    rmdir /s /q %APK_DIR%
)

echo Step 7: Restarting ADB (Android Debug Bridge)...
adb kill-server
adb start-server

echo Step 8: Attempting to build the app...
flutter build apk --debug

echo.
if %ERRORLEVEL% == 0 (
    echo =====================================
    echo ✅ SUCCESS: Build completed successfully!
    echo =====================================
    echo.
    echo Next steps:
    echo 1. Try running: flutter run
    echo 2. Or install APK from: build\app\outputs\apk\debug\app-debug.apk
    echo.
) else (
    echo =====================================
    echo ❌ Build still failed - trying alternative solution...
    echo =====================================
    echo.
    
    echo Alternative Step 1: Force close any apps using the APK...
    echo Please manually:
    echo 1. Close Android Studio completely
    echo 2. Close VS Code if open
    echo 3. Uninstall QRide app from your phone
    echo 4. Restart your computer if needed
    echo.
    
    echo Alternative Step 2: Manual cleanup...
    echo Attempting to force delete APK directory...
    rd /s /q "build\app\outputs\apk\debug" 2>nul
    
    echo Alternative Step 3: Try build again...
    flutter clean
    flutter pub get
    flutter build apk --debug
    
    if !ERRORLEVEL! == 0 (
        echo ✅ Alternative solution worked!
    ) else (
        echo ❌ Build still failing - manual intervention needed
        echo.
        echo MANUAL SOLUTION:
        echo 1. Close ALL apps (Android Studio, VS Code, File Explorer)
        echo 2. Uninstall QRide from your phone: Settings → Apps → QRide → Uninstall
        echo 3. Restart Windows
        echo 4. Run this script again
        echo.
        echo OR try:
        echo flutter run --no-build-cache
    )
)

echo.
echo Script completed. Press any key to exit.
pause >nul