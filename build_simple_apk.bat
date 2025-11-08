@echo off
title QRide APK Builder - Simple & Reliable
color 0A

echo.
echo ╔════════════════════════════════════════════════════════════════════╗
echo ║                    QRide Community APK Builder                     ║
echo ║                     Simple and Reliable Build                      ║
echo ╚════════════════════════════════════════════════════════════════════╝
echo.

echo [INFO] Starting simple APK build process...

REM Step 1: Clean project
echo [STEP 1/4] Cleaning project...
call flutter clean
if %errorlevel% neq 0 (
    echo ❌ ERROR: Flutter clean failed
    pause
    exit /b 1
)
echo ✅ Project cleaned successfully

REM Step 2: Get dependencies
echo [STEP 2/4] Getting dependencies...
call flutter pub get
if %errorlevel% neq 0 (
    echo ❌ ERROR: Failed to get dependencies
    pause
    exit /b 1
)
echo ✅ Dependencies resolved successfully

REM Step 3: Build APK (try release first, fallback to debug)
echo [STEP 3/4] Building APK...
echo [TRYING] Release build...
call flutter build apk --release --no-tree-shake-icons
if %errorlevel% equ 0 (
    echo ✅ Release APK built successfully!
    set APK_TYPE=release
    set APK_FILE=app-release.apk
) else (
    echo ⚠️ Release build failed, trying debug build...
    call flutter build apk --debug
    if %errorlevel% equ 0 (
        echo ✅ Debug APK built successfully!
        set APK_TYPE=debug
        set APK_FILE=app-debug.apk
    ) else (
        echo ❌ ERROR: Both release and debug builds failed
        pause
        exit /b 1
    )
)

REM Step 4: Copy APK to community folder
echo [STEP 4/4] Preparing for distribution...
if not exist "community_release" mkdir community_release

set SOURCE_APK=build\app\outputs\flutter-apk\%APK_FILE%
set DEST_APK=community_release\QRide-v1.0.0-Community-Release.apk

if exist "%SOURCE_APK%" (
    copy "%SOURCE_APK%" "%DEST_APK%"
    echo ✅ APK copied to community_release folder
) else (
    echo ❌ ERROR: APK file not found at %SOURCE_APK%
    pause
    exit /b 1
)

REM Success summary
echo.
echo ╔════════════════════════════════════════════════════════════════════╗
echo ║                         BUILD SUCCESSFUL!                         ║
echo ╚════════════════════════════════════════════════════════════════════╝
echo.
echo 📱 APK Ready for Community Distribution:
echo.
echo ✅ APK Type: %APK_TYPE%
echo ✅ Location: community_release\QRide-v1.0.0-Community-Release.apk
echo ✅ Ready to share with your community!
echo.
echo 🚀 NEXT STEPS:
echo 1. Upload APK to Google Drive/Dropbox
echo 2. Set sharing to "Anyone with link can download"
echo 3. Share link with your community
echo 4. Include installation guide from community_release folder
echo.
echo ════════════════════════════════════════════════════════════════════
echo Press any key to open community_release folder...
pause
explorer community_release
echo.
echo 🎉 Your QRide APK is ready for community testing!
pause