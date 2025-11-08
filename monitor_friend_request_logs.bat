@echo off
echo ========================================
echo    Friend Request Log Monitor
echo ========================================
echo.
echo 🔍 Monitoring Flutter logs for friend request activity...
echo 📝 Look for these key messages:
echo    - "Attempting to send friend request"
echo    - "FirestoreService friend request sent"
echo    - "PERMISSION_DENIED" errors
echo    - "Type casting" errors
echo.
echo Press Ctrl+C to stop monitoring
echo.

adb logcat -s flutter