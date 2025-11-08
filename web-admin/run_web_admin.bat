@echo off
echo.
echo ==========================================
echo   QRide Web Admin Dashboard
echo   Professional Flutter Web Admin Panel
echo ==========================================
echo.

echo [1/4] Installing Flutter dependencies...
call flutter pub get
if errorlevel 1 (
    echo ERROR: Failed to install dependencies
    pause
    exit /b 1
)

echo.
echo [2/4] Generating model files...
call flutter packages pub run build_runner build
if errorlevel 1 (
    echo ERROR: Failed to generate model files
    pause
    exit /b 1
)

echo.
echo [3/4] Building web application...
call flutter build web
if errorlevel 1 (
    echo ERROR: Failed to build web application
    pause
    exit /b 1
)

echo.
echo [4/4] Starting web server...
echo.
echo ==========================================
echo   QRide Web Admin Dashboard is ready!
echo ==========================================
echo.
echo   🌐 Access your dashboard at:
echo   ✅ http://localhost:8080
echo   ✅ http://127.0.0.1:8080
echo.
echo   📱 Synchronized with Firebase project:
echo   🔥 qride-new-2025.firebaseapp.com
echo.
echo   🚀 Features available:
echo   ✅ Real-time driver management
echo   ✅ Firebase authentication
echo   ✅ Live analytics dashboard
echo   ✅ QR code generation
echo.
echo   Press Ctrl+C to stop the server
echo ==========================================
echo.

cd build\web
python -m http.server 8080

pause