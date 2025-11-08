# Gradle Build Issue Fix Guide

## Problem

```
FAILURE: Build failed with an exception.
Execution failed for task ':app:packageDebug'.
java.io.IOException: Unable to delete directory 'app-debug.apk'
Failed to delete some children. This might happen because a process has files open.
```

## Root Cause

The APK file is being used by another process and Gradle can't delete it to create a new one.

## Quick Solution (Try First)

### Option 1: Use the Automated Script

1. **Run the fix script**: Double-click `fix_gradle_build_issue.bat`
2. **Wait for completion**: The script will automatically clean and rebuild
3. **Check result**: If successful, try `flutter run`

### Option 2: Manual Steps

1. **Close all applications** that might be using the APK:
    - Close Android Studio completely
    - Close VS Code if open
    - Close any File Explorer windows in the project folder

2. **Uninstall app from phone**:
    - Go to phone Settings → Apps → QRide → Uninstall
    - This releases any locks on the APK file

3. **Clean the project**:
   ```bash
   flutter clean
   flutter pub get
   ```

4. **Try building again**:
   ```bash
   flutter run
   ```

## Advanced Solutions (If Quick Fix Fails)

### Solution A: Force Delete Build Directory

1. **Open Command Prompt as Administrator**
2. **Navigate to project**:
   ```cmd
   cd "C:\User\selay\AndroidStudioProjects\app"
   ```
3. **Force delete build directory**:
   ```cmd
   rmdir /s /q build
   rmdir /s /q android\build
   ```
4. **Rebuild**:
   ```cmd
   flutter clean
   flutter pub get
   flutter run
   ```

### Solution B: Restart ADB

1. **Kill ADB server**:
   ```cmd
   adb kill-server
   adb start-server
   ```
2. **Check connected devices**:
   ```cmd
   flutter devices
   ```
3. **Try building again**:
   ```cmd
   flutter run
   ```

### Solution C: Use Different Build Command

Instead of `flutter run`, try:

```cmd
flutter run --no-build-cache
```

or

```cmd
flutter build apk --debug
flutter install
```

### Solution D: Restart Everything (Nuclear Option)

1. **Close all applications** (Android Studio, VS Code, etc.)
2. **Uninstall QRide app** from your phone completely
3. **Restart Windows** (this releases all file locks)
4. **Run the fix script** or manual commands
5. **Rebuild the app**

## Prevention Tips

### 1. Proper App Closure

- Always stop the app properly in Android Studio/VS Code
- Don't force-close the terminal while building
- Uninstall old versions before installing new ones

### 2. IDE Settings

- **Android Studio**: Enable "Instant Run" → "Enable Instant Run"
- **VS Code**: Use "Flutter: Hot Restart" instead of full rebuild when possible

### 3. Device Management

- Keep only one device connected during development
- Use `flutter devices` to check connected devices
- Unplug and replug device if needed

## Specific Commands for Your Issue

Based on your error, run these commands in order:

```batch
# 1. Navigate to project
cd "C:\User\selay\AndroidStudioProjects\app"

# 2. Stop all processes
taskkill /f /im dart.exe /t
taskkill /f /im adb.exe /t

# 3. Clean everything
flutter clean
rmdir /s /q build
rmdir /s /q android\build

# 4. Get dependencies  
flutter pub get

# 5. Restart ADB
adb kill-server
adb start-server

# 6. Build and run
flutter run
```

## Alternative Commands If Standard Build Fails

Try these in order:

1. **No cache build**:
   ```cmd
   flutter run --no-build-cache
   ```

2. **Release build** (if debug fails):
   ```cmd
   flutter build apk --release
   flutter install --release
   ```

3. **Specific device**:
   ```cmd
   flutter devices
   flutter run -d "device_id"
   ```

## Emergency Solution

If nothing else works:

1. **Download the fix script**: `fix_gradle_build_issue.bat`
2. **Right-click** → "Run as Administrator"
3. **Follow the script prompts**
4. **Restart computer if script suggests it**

The script will handle all the cleanup automatically and try multiple approaches to get your build
working.

## Success Indicators

You know it's fixed when you see:

```
✓ Built build\app\outputs\flutter-apk\app-debug.apk
🔥 Installing QRide on Infinix X6885...
✓ App installed successfully
Launching lib\main.dart on Infinix X6885 in debug mode...
```

After fixing, your QRide app will run with all the new improvements:

- ✅ Persistent emergency contacts
- ✅ Fast SMS sending (3-8 seconds)
- ✅ Smart safety message mode selection
- ✅ Robust QR friend scanning