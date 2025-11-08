@echo off
echo 🎨 QRide Modern WebApp Test Script
echo =====================================
echo.

echo 🔍 Checking Flutter installation...
flutter --version
if %errorlevel% neq 0 (
    echo ❌ Flutter not found! Please install Flutter first.
    pause
    exit /b 1
)

echo.
echo 📦 Getting dependencies...
call flutter pub get
if %errorlevel% neq 0 (
    echo ❌ Failed to get dependencies!
    pause
    exit /b 1
)

echo.
echo 🌐 Starting Modern WebApp in Chrome...
echo.
echo 🎯 Features to test:
echo   ✨ Animated Dashboard
echo   📊 Real-time Charts  
echo   🎨 Modern UI Design
echo   📱 Responsive Layout
echo   🔄 Firebase Sync
echo.
echo 🌐 URL: http://localhost:8080
echo 🔑 No login required (testing mode)
echo.

start "" "http://localhost:8080"
flutter run -d chrome --web-port=8080 --web-browser-flag="--disable-web-security"

pause