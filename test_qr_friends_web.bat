@echo off
echo 🌐 QR Friend Request Web Testing
echo ================================
echo Testing your QR friend system using web browsers
echo (Alternative to physical devices)
echo.

cd /d "C:\Users\selay\AndroidStudioProjects\app"

echo Step 1: Enable web support...
call flutter config --enable-web
echo Web support enabled

echo.
echo Step 2: Build web version...
call flutter build web --dart-define=Dart2jsOptimization=O0
echo Web build completed

echo.
echo Step 3: Start web server...
echo Starting QRide web app on http://localhost:8080
echo.
echo 📱 TWO-BROWSER QR FRIEND TESTING:
echo.
echo Browser Tab 1 (User A):
echo 1. Open: http://localhost:8080
echo 2. Register: testuser1@qride.com / "Test User 1"  
echo 3. Complete profile setup
echo 4. Go to Profile → Show My QR Code
echo 5. Take screenshot or leave tab open
echo.
echo Browser Tab 2 (User B):
echo 1. Open new tab: http://localhost:8080
echo 2. Register: testuser2@qride.com / "Test User 2"
echo 3. Complete profile setup  
echo 4. Go to Friends → Add Friend → QR Scan tab
echo 5. If camera doesn't work, try manual methods:
echo    - Unique ID tab: Enter User A's Firebase UID
echo    - Email tab: Enter testuser1@qride.com
echo.
echo ✅ EXPECTED QR FRIEND REQUEST FLOW:
echo → User B scans/finds User A
echo → Friend request sent notification
echo → User A sees request in Friends → Requests
echo → User A accepts request
echo → Both users see each other in Friends → Friends
echo → Both can tap chat icon to message each other
echo.

start /B flutter run -d chrome --web-port 8080

echo.
echo 🎯 Testing your Meta Messenger-like QR friend system...
echo The web server is starting. Open browser tabs as instructed above.
echo.
echo 📝 TESTING CHECKLIST:
echo ☐ QR code displays in Profile tab
echo ☐ Camera scanning works in Friends → Add Friend
echo ☐ Friend request sends successfully  
echo ☐ Friend request appears in recipient's Requests tab
echo ☐ Accept/Decline buttons work
echo ☐ Accepted friends appear in Friends tab
echo ☐ Chat functionality works between friends
echo ☐ Real-time sync between browser tabs
echo.
echo Press Ctrl+C to stop web server when done testing.

pause