@echo off
echo ========================================
echo    QRide Friend Request Fix Test
echo ========================================
echo.

echo 🔧 Starting comprehensive fix validation...
echo.

echo 📱 Step 1: Cleaning Flutter build cache...
flutter clean
if %errorlevel% neq 0 (
    echo ❌ Flutter clean failed
    pause
    exit /b 1
)

echo.
echo 📦 Step 2: Getting Flutter packages...
flutter pub get
if %errorlevel% neq 0 (
    echo ❌ Flutter pub get failed
    pause
    exit /b 1
)

echo.
echo 🔨 Step 3: Building APK to check for compilation issues...
flutter build apk --debug --no-tree-shake-icons
if %errorlevel% neq 0 (
    echo ❌ Build failed - there are compilation errors
    pause
    exit /b 1
)

echo.
echo ✅ Build successful! No compilation errors detected.
echo.

echo 🚀 Step 4: Running app on connected device/emulator...
echo 📝 Please test the following features:
echo    1. Login/Registration
echo    2. Create Profile
echo    3. Send Friend Request (QR scan or manual)
echo    4. Check Firebase logs for permission errors
echo.
echo Press any key to start the app...
pause > nul

flutter run --debug
echo.

echo ========================================
echo    Testing Complete
echo ========================================
echo.
echo 📋 Did you notice any of these issues?
echo    - Permission denied errors in logs
echo    - Type casting errors 
echo    - Friend request failures
echo    - App crashes
echo.
echo If YES: Please share the error logs
echo If NO: Friend request fix is successful! 🎉
echo.
pause