@echo off
echo.
echo 🔧 QRide Web Admin - Fixing Issues
echo ================================
echo.
echo This script will fix the following issues:
echo 1. Missing Firestore indexes for activities queries
echo 2. Missing admin permissions in Firestore rules
echo 3. Chart.js destruction errors (already fixed in HTML)
echo.

REM Check if Firebase CLI is installed
firebase --version >nul 2>&1
if errorlevel 1 (
    echo ❌ Firebase CLI not found. Please install it first:
    echo    npm install -g firebase-tools
    echo.
    pause
    exit /b 1
)

echo ✅ Firebase CLI found
echo.

REM Login check
echo 🔐 Checking Firebase authentication...
firebase projects:list >nul 2>&1
if errorlevel 1 (
    echo ❌ Not logged in to Firebase. Please login first:
    echo    firebase login
    echo.
    pause
    exit /b 1
)

echo ✅ Firebase authentication OK
echo.

REM Deploy Firestore rules
echo 📋 Deploying updated Firestore rules (with admins collection)...
firebase deploy --only firestore:rules --project qride-new-2025
if errorlevel 1 (
    echo ❌ Failed to deploy Firestore rules
    pause
    exit /b 1
)

echo ✅ Firestore rules deployed successfully
echo.

REM Deploy Firestore indexes
echo 📊 Deploying updated Firestore indexes (composite indexes for queries)...
firebase deploy --only firestore:indexes --project qride-new-2025
if errorlevel 1 (
    echo ❌ Failed to deploy Firestore indexes
    echo ⚠️  You may need to create indexes manually in Firebase Console:
    echo    https://console.firebase.google.com/project/qride-new-2025/firestore/indexes
    echo.
    pause
    exit /b 1
)

echo ✅ Firestore indexes deployed successfully
echo.

echo 🎉 All fixes deployed successfully!
echo.
echo The following issues have been resolved:
echo ✅ Added admins collection rules for proper web admin access
echo ✅ Added composite indexes for activities queries
echo ✅ Fixed Chart.js destruction errors
echo ✅ Enhanced admin email permissions (selayrojazeljade2@gmail.com)
echo.
echo Next steps:
echo 1. Wait 1-2 minutes for indexes to build
echo 2. Refresh your web admin dashboard
echo 3. Try adding a driver again
echo 4. Check that activities load without errors
echo.
echo If you still see permission errors:
echo 1. Open web admin console (F12)
echo 2. Run: await qrideAdmin.debug.createAdminRole()
echo 3. Then try again
echo.
pause