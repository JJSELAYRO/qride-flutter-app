@echo off
echo ===========================================
echo QRide App Startup Test (Post-Firestore Fix)
echo ===========================================
echo.

echo [STEP 1] Checking Flutter installation...
flutter --version
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Flutter not found in PATH
    pause
    exit /b 1
)

echo.
echo [STEP 2] Getting Flutter dependencies...
flutter pub get
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Failed to get dependencies
    pause
    exit /b 1
)

echo.
echo [STEP 3] Running Flutter analyze...
flutter analyze --no-fatal-infos
if %ERRORLEVEL% NEQ 0 (
    echo WARNING: Analysis found issues, but continuing...
)

echo.
echo [STEP 4] Checking connected devices...
flutter devices
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: No devices found
    echo Please connect an Android device or start an emulator
    pause
    exit /b 1
)

echo.
echo [STEP 5] Starting app in debug mode...
echo This will test if the Firestore permission fix works
echo App should load without getting stuck on splash screen
echo.
echo Press Ctrl+C to stop the app once it loads successfully
echo.

flutter run --debug --verbose

echo.
echo ===========================================
echo Test completed!
echo If the app loaded to dashboard, the fix worked!
echo ===========================================
pause