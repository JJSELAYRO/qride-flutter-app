@echo off
echo 🔧 Testing Microtask Loop Fix...
echo.

echo 🔥 Step 1: Cleaning Flutter cache...
flutter clean

echo.
echo 📦 Step 2: Getting dependencies...
flutter pub get

echo.
echo 🚀 Step 3: Running app to test fix...
echo    - Watch for microtask loop errors
echo    - App should launch without hanging
echo    - Check console for error messages
echo.

flutter run --debug --verbose