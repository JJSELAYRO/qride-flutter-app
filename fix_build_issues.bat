@echo off
echo ========================================
echo QRide Build Issues Fix Script
echo ========================================

echo Step 1: Stopping Flutter and Dart processes...
taskkill /F /IM flutter.exe >nul 2>&1
taskkill /F /IM dart.exe >nul 2>&1
taskkill /F /IM java.exe >nul 2>&1
taskkill /F /IM gradle.exe >nul 2>&1

echo Step 2: Waiting for processes to fully stop...
timeout /t 3 >nul

echo Step 3: Removing build directories...
if exist "build" (
    echo Removing build directory...
    rmdir /s /q "build" 2>nul
    if exist "build" (
        echo Some build files are still locked, trying alternative method...
        powershell -Command "Get-ChildItem -Path 'build' -Recurse | Remove-Item -Force -Recurse -ErrorAction SilentlyContinue"
    )
)

echo Step 4: Removing .dart_tool cache...
if exist ".dart_tool" (
    rmdir /s /q ".dart_tool" 2>nul
)

echo Step 5: Removing Android build files...
if exist "android\build" (
    rmdir /s /q "android\build" 2>nul
)

if exist "android\app\build" (
    rmdir /s /q "android\app\build" 2>nul
)

echo Step 6: Removing gradle cache...
if exist "%USERPROFILE%\.gradle\caches" (
    echo Cleaning Gradle caches...
    rmdir /s /q "%USERPROFILE%\.gradle\caches" 2>nul
)

echo Step 7: Setting JAVA_HOME if not set...
if "%JAVA_HOME%"=="" (
    echo Setting JAVA_HOME to Android Studio's embedded JDK...
    for /d %%i in ("C:\Program Files\Android\Android Studio\jbr*") do (
        set "JAVA_HOME=%%i"
        echo JAVA_HOME set to: %%i
        goto :java_set
    )
    for /d %%i in ("%LOCALAPPDATA%\Android\Sdk\jdk*") do (
        set "JAVA_HOME=%%i"
        echo JAVA_HOME set to: %%i
        goto :java_set
    )
    echo Warning: Could not find Java installation automatically
) else (
    echo JAVA_HOME is already set to: %JAVA_HOME%
)

:java_set

echo Step 8: Running Flutter doctor to check setup...
flutter doctor

echo Step 9: Getting Flutter dependencies...
flutter pub get

echo Step 10: Running Flutter clean...
flutter clean

echo Step 11: Attempting to run Flutter build...
echo This will try to build the app to verify everything is working...
flutter build apk --debug

echo ========================================
echo Build fix script completed!
echo If you still encounter issues, please:
echo 1. Restart your computer
echo 2. Close Android Studio completely
echo 3. Run this script again
echo ========================================

pause