@echo off
echo ========================================
echo    Friend Request Final Fix Test
echo ========================================
echo.

echo 🛠️ Testing comprehensive friend request fixes...
echo.

echo 📱 Key fixes implemented:
echo    ✅ Firestore rules updated and deployed
echo    ✅ Type casting error handling with auto-recovery
echo    ✅ Complete storage reset functionality
echo    ✅ Automatic retry mechanism
echo.

echo 🔧 Step 1: Getting packages...
flutter pub get
if %errorlevel% neq 0 (
    echo ❌ Failed to get packages
    pause
    exit /b 1
)

echo.
echo 🚀 Step 2: Running app...
echo.
echo 📋 Test checklist:
echo    1. Login/create account
echo    2. Create profile
echo    3. Try to send friend request via QR scan
echo    4. Watch for these NEW log messages:
echo       - "Storage automatically fixed, retrying friend request"
echo       - "Firebase friend request sent successfully" 
echo       - "Friend request sent successfully"
echo.
echo 🎯 Expected result: No more storage type errors!
echo.
pause

flutter run --debug