@echo off
echo ========================================
echo Firebase Firestore Compilation Fix
echo ========================================

echo Step 1: Stopping all related processes...
taskkill /F /IM flutter.exe /IM dart.exe /IM java.exe /IM gradle.exe >nul 2>&1

echo Step 2: Removing problematic build artifacts...
if exist "build\cloud_firestore" (
    echo Removing cloud_firestore build artifacts...
    rmdir /s /q "build\cloud_firestore" 2>nul
)

if exist ".dart_tool\flutter_build" (
    echo Removing Flutter build cache...
    rmdir /s /q ".dart_tool\flutter_build" 2>nul
)

echo Step 3: Clearing Gradle daemon and caches...
cd android
if exist ".\gradlew.bat" (
    echo Stopping Gradle daemon...
    .\gradlew.bat --stop 2>nul
)
cd ..

if exist "%USERPROFILE%\.gradle\caches" (
    echo Clearing Gradle caches...
    rmdir /s /q "%USERPROFILE%\.gradle\caches" 2>nul
)

echo Step 4: Flutter clean...
flutter clean

echo Step 5: Get dependencies...
flutter pub get

echo Step 6: Try building with verbose output...
echo Building with detailed error information...
flutter build apk --debug --verbose

echo ========================================
echo Fix script completed!
echo ========================================
pause