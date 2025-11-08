@echo off
title QRide Friend Request System Debug & Fix
color 0A

echo.
echo ========================================================
echo    🔥 QRIDE FRIEND REQUEST SYSTEM - DEBUG & FIX
echo ========================================================
echo.
echo This script will help you debug and test the friend
echo request system after the comprehensive fix.
echo.

echo 📋 TESTING CHECKLIST:
echo.
echo ✅ 1. Firebase Rules Updated (DONE)
echo    - Fixed field naming inconsistencies
echo    - Added support for all field patterns
echo    - Updated allowed fields list
echo.
echo ✅ 2. SocialService Updated (DONE)  
echo    - Consistent field naming in Firestore writes
echo    - Enhanced query patterns
echo    - Fixed listener field names
echo.
echo 🔧 3. TESTING STEPS TO FOLLOW:
echo.

echo STEP 1: Check Firebase Console
echo --------------------------------
echo 1. Go to: https://console.firebase.google.com/project/qride-new-2025/firestore/data
echo 2. Look for 'friend_requests' collection
echo 3. Check if existing requests have consistent field names
echo.

echo STEP 2: Test Friend Request Flow
echo ---------------------------------
echo 1. Open QRide app on Device A
echo 2. Scan QR code of User B
echo 3. Send friend request
echo 4. Check Firebase Console for new document
echo 5. Verify fields: senderUid, receiverUid, senderId, receiverId, etc.
echo.

echo STEP 3: Test Receiving Friend Requests
echo ----------------------------------------
echo 1. Open QRide app on Device B (the receiver)
echo 2. Go to Social Tab > Requests
echo 3. Check if the request appears
echo 4. If not appearing, check console logs
echo.

echo STEP 4: Debug Console Output
echo ------------------------------
echo Look for these debug messages:
echo - "✅ SocialService: Firestore bidirectional update successful"
echo - "🔧 SocialService: Loading existing friend requests from Firestore..."
echo - "✅ SocialService: Processed X requests from receiverUid query"
echo.

pause

echo.
echo 🚀 LAUNCHING DEBUG BUILD...
echo.

echo Cleaning previous build...
flutter clean > nul 2>&1

echo Getting dependencies...
flutter pub get > nul 2>&1

echo Building debug APK with detailed logging...
flutter build apk --debug --verbose

if %ERRORLEVEL% EQU 0 (
    echo.
    echo ✅ DEBUG BUILD SUCCESSFUL!
    echo.
    echo 📱 Install APK on both test devices:
    echo    build\app\outputs\flutter-apk\app-debug.apk
    echo.
    echo 🔍 WHAT TO CHECK:
    echo.
    echo 1. FRIEND REQUEST SENDING:
    echo    - Does "Friend Request Sent" confirmation appear?
    echo    - Check Firebase Console for new document
    echo    - Verify all field names are present
    echo.
    echo 2. FRIEND REQUEST RECEIVING:
    echo    - Does the request appear in receiver's "Requests" tab?
    echo    - Check if real-time listeners are working
    echo    - Verify user can accept/decline
    echo.
    echo 3. FIRESTORE DOCUMENT STRUCTURE:
    echo    Expected fields in friend_requests collection:
    echo    - senderUid: [sender_firebase_uid]
    echo    - receiverUid: [receiver_firebase_uid]  
    echo    - senderId: [sender_firebase_uid]
    echo    - receiverId: [receiver_firebase_uid]
    echo    - fromUserId: [sender_firebase_uid]
    echo    - toUserId: [receiver_firebase_uid]
    echo    - senderName: [display_name]
    echo    - receiverName: [display_name]
    echo    - status: "pending"
    echo    - message: [optional_message]
    echo    - createdAt: [timestamp]
    echo    - app: "QRide"
    echo    - version: "2.0"
    echo.
    echo 4. CONSOLE LOGS TO WATCH:
    echo    - "🔧 SocialService: Starting friend request to [name]"
    echo    - "✅ SocialService: Firestore bidirectional update successful"
    echo    - "✅ SocialService: Added friend request from [query] - [sender] -> [receiver]"
    echo    - "🔧 SocialService: Processing Firestore snapshot from [queryType]"
    echo.
) else (
    echo.
    echo ❌ BUILD FAILED!
    echo Check the error messages above.
    echo.
)

echo.
echo 🔧 QUICK TROUBLESHOOTING:
echo.
echo If friend requests still not working:
echo.
echo 1. CHECK AUTHENTICATION:
echo    - Ensure both users are properly signed in
echo    - Verify Firebase UID is not null
echo.
echo 2. CHECK NETWORK:
echo    - Ensure both devices have internet
echo    - Check if Firebase rules are deployed
echo.
echo 3. CHECK FIRESTORE SECURITY:
echo    - Go to Firebase Console > Firestore > Rules
echo    - Verify rules were deployed successfully
echo    - Check timestamp: should be recent
echo.
echo 4. RESET IF NEEDED:
echo    - Sign out and sign back in on both devices
echo    - Clear app data if necessary
echo    - Restart the app
echo.

echo ========================================================
echo          🎯 TESTING COMPLETE - CHECK RESULTS
echo ========================================================

pause