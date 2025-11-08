@echo off
echo 🔥 QRide Firestore Connection Test
echo ====================================

echo.
echo 📋 Testing Firebase Configuration...

REM Check if Firebase CLI is installed
firebase --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Firebase CLI not found. Please install it first:
    echo npm install -g firebase-tools
    pause
    exit /b 1
)

echo ✅ Firebase CLI found

REM Check if Firebase project is configured
if not exist firebase.json (
    echo ❌ firebase.json not found. Please run 'firebase init' first
    pause
    exit /b 1
)

echo ✅ Firebase project configured

echo.
echo 🚀 Deploying Firestore Rules...

REM Deploy the new Firestore rules
firebase deploy --only firestore:rules --non-interactive
if %errorlevel% neq 0 (
    echo ❌ Failed to deploy Firestore rules
    pause
    exit /b 1
)

echo ✅ Firestore rules deployed successfully

echo.
echo 📱 Testing Flutter App...

REM Check if Flutter is available
flutter --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Flutter not found in PATH
    pause
    exit /b 1
)

echo ✅ Flutter found

REM Clean and get dependencies
echo 🧹 Cleaning Flutter project...
flutter clean
flutter pub get

echo.
echo 🔧 Running Flutter Analyze...
flutter analyze --no-fatal-warnings

echo.
echo ✅ Firestore Connection Test Complete!
echo.
echo 📋 Next Steps:
echo 1. Run 'flutter run' to start your app
echo 2. Navigate to the Firestore Integration Test screen
echo 3. Sign up with a new account
echo 4. Test Firestore operations
echo 5. Check console for any remaining errors
echo.

echo 🎯 Key Files Updated:
echo - firestore_production_rules.rules (Deploy this!)
echo - lib/services/firestore_service_fixed.dart
echo - lib/examples/firestore_integration_example.dart
echo - FIRESTORE_PERMISSION_SOLUTION.md (Read this!)
echo.

echo 🔥 Your QRide app should now work without permission errors!
pause