@echo off
echo 🔍 FIREBENDER QRide - Firestore Debug Helper
echo ============================================

echo.
echo 📋 CHECKING FIREBASE CONFIGURATION...
echo.

echo 🔧 Firebase CLI Version:
firebase --version

echo.
echo 🎯 Current Firebase Project:
firebase use

echo.
echo 📊 Firestore Rules Status:
firebase firestore:rules:get

echo.
echo 📱 TESTING APP STARTUP WITH DETAILED LOGGING...
echo Starting Flutter app with verbose logging...
echo Press Ctrl+C when you see the permission denied error
echo.

start cmd /k "flutter run --debug --verbose | findstr /i \"firestore permission denied auth error exception\""

echo.
echo 🧪 COMMON FIRESTORE ERROR PATTERNS TO LOOK FOR:
echo ================================================
echo.
echo 🔒 PERMISSION DENIED:
echo   - "cloud_firestore/permission-denied"
echo   - "Missing or insufficient permissions"
echo   - Look for: collection name causing the error
echo.
echo 🔐 AUTHENTICATION ISSUES:
echo   - "User not authenticated"
echo   - "request.auth is null"
echo   - Look for: auth state when error occurs
echo.
echo 📡 NETWORK ISSUES:
echo   - "network error"
echo   - "unavailable"
echo   - Look for: connection status messages
echo.
echo 🏗️ RULES STRUCTURE:
echo   - "request.resource.data" errors
echo   - "resource.data" null reference
echo   - Look for: field access patterns
echo.

timeout /t 3 >nul

echo.
echo 🔍 DEBUGGING CHECKLIST:
echo ======================
echo.
echo ✅ 1. Is user authenticated when error occurs?
echo    Look for: "Authentication confirmed" or "User not authenticated"
echo.
echo ✅ 2. Which collection is causing the permission denied?
echo    Look for: collection name in error message
echo.
echo ✅ 3. What operation failed? (read/write/create/update/delete)
echo    Look for: operation type in error message
echo.
echo ✅ 4. Is the error during app startup or user action?
echo    Look for: when the error occurs in the log timeline
echo.
echo ✅ 5. Are the rules deployed correctly?
echo    Check: Firebase Console > Firestore > Rules
echo.

echo.
echo 📝 QUICK FIXES TO TRY:
echo =====================
echo.
echo 🚀 1. TEMPORARY FIX (for testing):
echo    Deploy permissive rules: run fix_firestore_permissions.bat
echo.
echo 🔒 2. AUTHENTICATION FIX:
echo    Make sure user logs in before Firestore operations
echo.
echo 📊 3. RULES VALIDATION:
echo    Test rules in Firebase Console Rules Playground
echo.
echo 🔄 4. SERVICE ORDER FIX:
echo    Use main_optimized.dart to fix service loading order
echo.

echo.
echo 💡 ADVANCED DEBUGGING:
echo ======================
echo.
echo 📱 To see all Firestore operations:
echo flutter logs --verbose ^| findstr firestore
echo.
echo 🔍 To see authentication flow:
echo flutter logs --verbose ^| findstr auth
echo.
echo 📊 To see service initialization:
echo flutter logs --verbose ^| findstr "service\|Service\|initialized"
echo.
echo 🔥 To see FIREBENDER logs only:
echo flutter logs --verbose ^| findstr "FIREBENDER\|🔥"
echo.

pause