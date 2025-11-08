@echo off
echo 🔥 FIREBENDER QRide - Firestore Permission Fix Script
echo =====================================================

echo.
echo 📋 STEP 1: Backing up current rules...
copy firestore.rules firestore_backup_%date:~10,4%%date:~4,2%%date:~7,2%.rules 2>nul

echo.
echo 📋 STEP 2: Copying optimized rules...
if exist firestore_optimized_rules.rules (
    copy firestore_optimized_rules.rules firestore.rules
    echo ✅ Optimized rules copied to firestore.rules
) else (
    echo ⚠️ firestore_optimized_rules.rules not found - using fallback
    echo rules_version = '2'; > firestore.rules
    echo service cloud.firestore { >> firestore.rules
    echo   match /databases/{database}/documents { >> firestore.rules
    echo     match /{document=**} { >> firestore.rules
    echo       allow read, write: if request.auth != null; >> firestore.rules
    echo     } >> firestore.rules
    echo   } >> firestore.rules
    echo } >> firestore.rules
    echo ✅ Created temporary permissive rules for testing
)

echo.
echo 📋 STEP 3: Deploying to Firebase...
firebase deploy --only firestore:rules

if %ERRORLEVEL% EQU 0 (
    echo.
    echo ✅ SUCCESS: Firestore rules deployed!
    echo 📱 Your app should now work without permission errors
    echo.
    echo 🔄 NEXT STEPS:
    echo 1. Test your app - permission errors should be gone
    echo 2. Check Firebase Console for rule deployment
    echo 3. Monitor debug logs for any remaining issues
    echo.
    echo 🧪 TEST COMMANDS:
    echo flutter run --debug
    echo flutter logs --verbose
) else (
    echo.
    echo ❌ DEPLOYMENT FAILED
    echo 🔧 TROUBLESHOOTING:
    echo 1. Make sure you're logged in: firebase login
    echo 2. Check if you're in the right project: firebase use --add
    echo 3. Verify Firebase CLI is installed: firebase --version
    echo 4. Check internet connection
    echo.
    echo 📝 MANUAL DEPLOYMENT:
    echo 1. Open Firebase Console: https://console.firebase.google.com
    echo 2. Go to Firestore Database ^> Rules
    echo 3. Copy rules from firestore.rules file
    echo 4. Click Publish
)

echo.
echo 📊 CURRENT RULES CONTENT:
echo ========================
type firestore.rules

echo.
echo 🔥 FIREBENDER Permission Fix Complete!
pause