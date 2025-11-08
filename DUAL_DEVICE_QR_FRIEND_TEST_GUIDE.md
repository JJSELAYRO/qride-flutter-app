@echo off
echo 🚨 EMERGENCY BUILD FIX FOR QR FRIEND REQUEST TESTING 🚨
echo.

echo Step 1: Cleaning all build artifacts...
flutter clean
if exist "android\.gradle" rmdir /s /q "android\.gradle"
if exist "build" rmdir /s /q "build"
if exist "ios\.symlinks" rmdir /s /q "ios\.symlinks"

echo Step 2: Fixing dependencies...
flutter pub get

echo Step 3: Trying ARM64 build (recommended for most Android devices)...
flutter build apk --target-platform android-arm64 --no-shrink

if %ERRORLEVEL% EQU 0 (
echo.
echo ✅ BUILD SUCCESS!
echo.
echo 📱 APK created successfully!
echo Location: build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
echo.
echo 🎯 NEXT STEPS FOR QR FRIEND REQUEST TESTING:
echo 1. Install APK on Device 1: user1@qride.test
echo 2. Install APK on Device 2: user2@qride.test  
echo 3. Device 1: Profile → Show My QR Code
echo 4. Device 2: Friends → Add Friend → QR Scan
echo 5. Point Device 2 at Device 1's QR code
echo 6. Confirm friend request sent and received
echo 7. Accept friend request on Device 1
echo 8. Test chat functionality between devices
echo.
pause
goto :end
)

echo Step 4: Trying universal APK build...
flutter build apk --no-shrink

if %ERRORLEVEL% EQU 0 (
echo.
echo ✅ UNIVERSAL BUILD SUCCESS!
echo.
echo 📱 Universal APK created!
echo Location: build\app\outputs\flutter-apk\app-release.apk
echo.
echo 🎯 Ready for dual device testing!
echo.
pause
goto :end
)

echo Step 5: Debug mode build attempt...
flutter build apk --debug --no-shrink

if %ERRORLEVEL% EQU 0 (
echo.
echo ✅ DEBUG BUILD SUCCESS!
echo.
echo 📱 Debug APK created!
echo Location: build\app\outputs\flutter-apk\app-debug.apk
echo.
echo ⚠️ Debug mode - will be slower but should work for testing
echo.
pause
goto :end
)

echo.
echo ❌ ALL BUILD ATTEMPTS FAILED
echo.
echo 🔧 MANUAL FIX REQUIRED:
echo 1. Check Android SDK installation
echo 2. Update Android Studio
echo 3. Check NDK installation
echo 4. Try: flutter doctor --android-licenses
echo 5. Consider using Web version for testing
echo.
pause

:end