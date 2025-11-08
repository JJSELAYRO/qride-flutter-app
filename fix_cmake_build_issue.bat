    @echo off
echo 🔧 FIXING CMAKE BUILD ISSUE FOR QR FRIEND REQUEST TESTING
echo.

echo Problem: CMake compiler configuration error
echo Solution: Clean build cache and force rebuild
echo.

echo Step 1: Stopping all Flutter/Gradle processes...
taskkill /F /IM dart.exe >nul 2>&1
taskkill /F /IM java.exe >nul 2>&1
taskkill /F /IM gradle.exe >nul 2>&1

echo Step 2: Cleaning Flutter cache...
flutter clean

echo Step 3: Removing problematic CMake cache...
if exist "android\app\.cxx" (
    echo Removing .cxx cache...
    rmdir /s /q "android\app\.cxx"
)

if exist "build" (
    echo Removing build directory...
    rmdir /s /q "build"
)

if exist "android\.gradle" (
    echo Removing Gradle cache...
    rmdir /s /q "android\.gradle"
)

echo Step 4: Getting fresh dependencies...
flutter pub get

echo Step 5: Attempting clean build without CMake issues...
echo This may take 2-3 minutes...

REM Try building without x86_64 (which is causing the CMake issue)
flutter build apk --release --target-platform android-arm64

if %ERRORLEVEL% EQU 0 (
    echo.
    echo ✅ SUCCESS! QRide APK built successfully!
    echo.
    echo 📍 APK Location: build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
    echo.
    echo 📱 DUAL DEVICE QR FRIEND REQUEST TEST STEPS:
    echo.
    echo Device 1 Setup:
    echo 1. Install APK on first device
    echo 2. Create account: testuser1@qride.test / password123
    echo 3. Complete profile setup with name: Test User 1
    echo 4. Go to Profile → Show My QR Code
    echo.
    echo Device 2 Setup:
    echo 1. Install APK on second device  
    echo 2. Create account: testuser2@qride.test / password123
    echo 3. Complete profile setup with name: Test User 2
    echo 4. Go to Friends → Add Friend → QR Scan tab
    echo.
    echo QR Friend Request Test:
    echo 5. Point Device 2 camera at Device 1's QR code
    echo 6. Verify: "Friend request sent!" appears on Device 2
    echo 7. Device 1: Check Friends → Requests tab
    echo 8. Device 1: Accept the friend request
    echo 9. Both devices: Verify friend appears in Friends list
    echo 10. Test chat: Tap friend → Chat → Send messages
    echo.
    echo ✅ QR Friend Request System is ready for testing!
    echo.
) else (
    echo.
    echo ❌ Build still failing. Trying alternative approach...
    echo.
    
    REM Try profile mode which sometimes works better
    flutter build apk --profile --target-platform android-arm64
    
    if %ERRORLEVEL% EQU 0 (
        echo ✅ Profile build successful!
        echo APK: build\app\outputs\flutter-apk\app-arm64-v8a-profile.apk
    ) else (
        echo ❌ Profile build also failed. Manual intervention required.
        echo.
        echo 🔧 MANUAL SOLUTIONS:
        echo.
        echo Option 1: Update Android Components
        echo - Open Android Studio
        echo - Tools → SDK Manager
        echo - Update to latest Android SDK
        echo - Update NDK to latest version
        echo.
        echo Option 2: Use Different Build Command
        echo flutter build apk --debug --no-tree-shake-icons
        echo.
        echo Option 3: Test on Web Instead
        echo flutter run -d chrome --web-port=8080
        echo Then open localhost:8080 in two browser windows
        echo.
        echo Option 4: Use Android Studio Direct Build
        echo - Open project in Android Studio
        echo - Build → Generate Signed Bundle/APK
        echo - Choose APK and build
        echo.
    )
)

echo.
echo Press any key to continue...
pause >nul