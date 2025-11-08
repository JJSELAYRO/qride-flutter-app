@echo off
echo 🔧 QRide CMake Build Issues Fix - Dual Device Testing Ready
echo ========================================================

echo.
echo 🚀 Step 1: Clean Build Directory and Gradle Cache
echo -------------------------------------------------

:: Navigate to project directory
cd /d "C:\Users\selay\AndroidStudioProjects\app"

:: Stop any running Gradle processes
echo Stopping Gradle daemon...
call gradlew --stop
if errorlevel 1 echo Warning: Could not stop Gradle daemon (may not be running)

:: Clean Flutter build cache
echo Cleaning Flutter build cache...
flutter clean

:: Clean Android build directory with force
echo Force cleaning Android build directory...
if exist build rmdir /s /q build
if exist android\app\build rmdir /s /q android\app\build
if exist android\.gradle rmdir /s /q android\.gradle

:: Clean Gradle cache directory
echo Cleaning Gradle cache...
if exist "%USERPROFILE%\.gradle\caches" (
    echo Cleaning global Gradle cache...
    rmdir /s /q "%USERPROFILE%\.gradle\caches" 2>nul
)

echo.
echo 🔧 Step 2: Fix Android Gradle Configuration
echo ------------------------------------------

:: Create gradle.properties with CMake fixes
echo Creating optimized gradle.properties...
echo # QRide Android Build Configuration > android\gradle.properties
echo # CMake and NDK Configuration >> android\gradle.properties
echo android.useAndroidX=true >> android\gradle.properties
echo android.enableJetifier=true >> android\gradle.properties
echo android.enableR8.fullMode=false >> android\gradle.properties
echo android.experimental.enableAGP8=false >> android\gradle.properties
echo # CMake Build Fixes >> android\gradle.properties
echo android.enableCMakeBuildCoexistence=false >> android\gradle.properties
echo android.experimental.cmake.version=3.18.1 >> android\gradle.properties
echo # Memory and Performance >> android\gradle.properties
echo org.gradle.jvmargs=-Xmx4096m -XX:MaxPermSize=512m -XX:+HeapDumpOnOutOfMemoryError -Dfile.encoding=UTF-8 >> android\gradle.properties
echo org.gradle.parallel=true >> android\gradle.properties
echo org.gradle.caching=true >> android\gradle.properties
echo org.gradle.daemon=true >> android\gradle.properties

echo.
echo 🔧 Step 3: Update Android Build Configuration
echo --------------------------------------------

:: Backup original build.gradle
if exist android\app\build.gradle.bak del android\app\build.gradle.bak
copy android\app\build.gradle android\app\build.gradle.bak

echo Updating android/app/build.gradle for CMake compatibility...

:: Create updated build.gradle
(
echo plugins {
echo     id "com.android.application"
echo     id "kotlin-android"
echo     id "dev.flutter.flutter-gradle-plugin"
echo     id "com.google.gms.google-services"
echo }
echo.
echo def localProperties = new Properties(^)
echo def localPropertiesFile = rootProject.file('local.properties'^)
echo if (localPropertiesFile.exists(^)^) {
echo     localPropertiesFile.withReader('UTF-8'^) { reader -^>
echo         localProperties.load(reader^)
echo     }
echo }
echo.
echo def flutterRoot = localProperties.getProperty('flutter.sdk'^)
echo if (flutterRoot == null^) {
echo     throw new GradleException("Flutter SDK not found. Define location with flutter.sdk in the local.properties file."^)
echo }
echo.
echo android {
echo     namespace "com.qride.app"
echo     compileSdk 34
echo     ndkVersion "25.1.8937393"
echo.
echo     compileOptions {
echo         sourceCompatibility JavaVersion.VERSION_1_8
echo         targetCompatibility JavaVersion.VERSION_1_8
echo     }
echo.
echo     kotlinOptions {
echo         jvmTarget = '1.8'
echo     }
echo.
echo     defaultConfig {
echo         applicationId "com.qride.app"
echo         minSdk 24
echo         targetSdk 34
echo         versionCode 1
echo         versionName "1.0.0"
echo         multiDexEnabled true
echo     }
echo.
echo     buildTypes {
echo         release {
echo             signingConfig signingConfigs.debug
echo             minifyEnabled false
echo             shrinkResources false
echo         }
echo         debug {
echo             signingConfig signingConfigs.debug
echo             debuggable true
echo         }
echo     }
echo }
echo.
echo flutter {
echo     source '../..'
echo }
echo.
echo dependencies {
echo     implementation 'androidx.multidex:multidex:2.0.1'
echo     implementation platform('com.google.firebase:firebase-bom:33.1.2'^)
echo     implementation 'com.google.firebase:firebase-analytics'
echo     implementation 'com.google.firebase:firebase-core'
echo     implementation 'com.google.firebase:firebase-auth'
echo     implementation 'com.google.firebase:firebase-firestore'
echo     implementation 'com.google.firebase:firebase-messaging'
echo }
) > android\app\build.gradle.new

:: Replace the old build.gradle
move android\app\build.gradle.new android\app\build.gradle

echo.
echo 🔧 Step 4: Fix Android Manifest for Dual Device Testing
echo ------------------------------------------------------

echo Updating AndroidManifest.xml for multi-device support...

:: Create backup
if exist android\app\src\main\AndroidManifest.xml.bak del android\app\src\main\AndroidManifest.xml.bak
copy android\app\src\main\AndroidManifest.xml android\app\src\main\AndroidManifest.xml.bak

:: Create updated manifest
(
echo ^<manifest xmlns:android="http://schemas.android.com/apk/res/android"^>
echo.
echo     ^<uses-permission android:name="android.permission.INTERNET" /^>
echo     ^<uses-permission android:name="android.permission.CAMERA" /^>
echo     ^<uses-permission android:name="android.permission.SEND_SMS" /^>
echo     ^<uses-permission android:name="android.permission.READ_SMS" /^>
echo     ^<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" /^>
echo     ^<uses-permission android:name="android.permission.ACCESS_WIFI_STATE" /^>
echo     ^<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" /^>
echo     ^<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" /^>
echo     ^<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" /^>
echo     ^<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" /^>
echo     ^<uses-permission android:name="android.permission.VIBRATE" /^>
echo     ^<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" /^>
echo     ^<uses-permission android:name="android.permission.WAKE_LOCK" /^>
echo     ^<uses-permission android:name="android.permission.FOREGROUND_SERVICE" /^>
echo.
echo     ^<application
echo         android:label="QRide"
echo         android:name="${applicationName}"
echo         android:icon="@mipmap/launcher_icon"
echo         android:allowBackup="false"
echo         android:usesCleartextTraffic="true"
echo         android:requestLegacyExternalStorage="true"^>
echo.
echo         ^<activity
echo             android:name=".MainActivity"
echo             android:exported="true"
echo             android:launchMode="singleTop"
echo             android:taskAffinity=""
echo             android:theme="@style/LaunchTheme"
echo             android:orientation="portrait"
echo             android:screenOrientation="portrait"
echo             android:windowSoftInputMode="adjustResize"^>
echo.
echo             ^<intent-filter android:autoVerify="true"^>
echo                 ^<action android:name="android.intent.action.MAIN"/^>
echo                 ^<category android:name="android.intent.category.LAUNCHER"/^>
echo             ^</intent-filter^>
echo.
echo             ^<intent-filter android:autoVerify="true"^>
echo                 ^<action android:name="android.intent.action.VIEW" /^>
echo                 ^<category android:name="android.intent.category.DEFAULT" /^>
echo                 ^<category android:name="android.intent.category.BROWSABLE" /^>
echo                 ^<data android:scheme="qride" /^>
echo             ^</intent-filter^>
echo         ^</activity^>
echo.
echo         ^<meta-data
echo             android:name="flutterEmbedding"
echo             android:value="2" /^>
echo.
echo         ^<meta-data
echo             android:name="com.google.firebase.messaging.default_notification_icon"
echo             android:resource="@drawable/ic_notification" /^>
echo.
echo         ^<service
echo             android:name="com.google.firebase.messaging.FirebaseMessagingService"
echo             android:exported="false"^>
echo             ^<intent-filter^>
echo                 ^<action android:name="com.google.firebase.MESSAGING_EVENT" /^>
echo             ^</intent-filter^>
echo         ^</service^>
echo.
echo     ^</application^>
echo.
echo     ^<queries^>
echo         ^<intent^>
echo             ^<action android:name="android.intent.action.SEND" /^>
echo             ^<data android:mimeType="*/*" /^>
echo         ^</intent^>
echo     ^</queries^>
echo.
echo ^</manifest^>
) > android\app\src\main\AndroidManifest.xml.new

move android\app\src\main\AndroidManifest.xml.new android\app\src\main\AndroidManifest.xml

echo.
echo 🔧 Step 5: Get Dependencies and Generate Code
echo --------------------------------------------

echo Getting Flutter dependencies...
flutter pub get

echo Generating Hive adapters and JSON serialization...
flutter packages pub run build_runner build --delete-conflicting-outputs

echo.
echo 🔧 Step 6: Clean and Rebuild
echo ---------------------------

echo Final clean and rebuild...
flutter clean
flutter pub get

echo.
echo 🚀 Step 7: Build APK for Dual Device Testing
echo -------------------------------------------

echo Building debug APK for installation on multiple devices...
flutter build apk --debug --target-platform android-arm,android-arm64,android-x64

if errorlevel 1 (
    echo.
    echo ❌ APK Build Failed - Trying Alternative Approach
    echo =================================================
    
    echo Trying with ARM64 only...
    flutter build apk --debug --target-platform android-arm64
    
    if errorlevel 1 (
        echo.
        echo ❌ ARM64 Build Also Failed - Using Profile Build
        echo ================================================
        
        echo Building profile APK (optimized debug^)...
        flutter build apk --profile --target-platform android-arm64
        
        if errorlevel 1 (
            echo.
            echo ❌ All build attempts failed. Manual steps needed:
            echo 1. Close Android Studio completely
            echo 2. Delete build folder manually
            echo 3. Run: flutter doctor --verbose
            echo 4. Update Flutter: flutter upgrade
            echo 5. Try building again
            pause
            exit /b 1
        )
    )
)

echo.
echo 🎉 SUCCESS: Build Completed!
echo ===========================

if exist build\app\outputs\apk\debug\app-debug.apk (
    echo ✅ Debug APK created: build\app\outputs\apk\debug\app-debug.apk
) else if exist build\app\outputs\apk\profile\app-profile.apk (
    echo ✅ Profile APK created: build\app\outputs\apk\profile\app-profile.apk
) else (
    echo ⚠️ APK location may vary. Check build\app\outputs\apk\ folder
)

echo.
echo 📱 DUAL DEVICE TESTING INSTRUCTIONS
echo ==================================
echo.
echo 1. INSTALL ON BOTH DEVICES:
echo    • Device 1: adb install build\app\outputs\apk\debug\app-debug.apk
echo    • Device 2: adb install build\app\outputs\apk\debug\app-debug.apk
echo.
echo 2. SET UP TEST USERS:
echo    • Device 1: Register as testuser1@qride.test
echo    • Device 2: Register as testuser2@qride.test
echo.
echo 3. CREATE PROFILES:
echo    • Both devices: Go to Profile tab and create profile
echo    • Add emergency contacts and setup profiles
echo.
echo 4. TEST QR FRIEND REQUESTS:
echo    • Device 1: Profile → "Show My QR Code"
echo    • Device 2: Friends → "Add Friend" → QR Scan
echo    • Device 2: Scan Device 1's QR code
echo    • Device 1: Check Friends tab → Requests → Accept
echo    • Both devices: Now friends! Test chat and messaging
echo.
echo 5. VERIFY FEATURES:
echo    • ✅ QR scanning works
echo    • ✅ Friend requests sent/received
echo    • ✅ Friend acceptance works
echo    • ✅ Chat between friends works
echo    • ✅ Friend lists sync across devices
echo.

if exist build\app\outputs\apk\debug\app-debug.apk (
    echo 🎉 Your QRide app is ready for dual device testing!
    echo Install the APK on two devices and test the QR friend system.
    echo.
    echo APK Location: build\app\outputs\apk\debug\app-debug.apk
) else (
    echo ⚠️ APK not found in expected location. Check the build output above.
)

echo.
echo 📋 TROUBLESHOOTING TIPS:
echo • If build still fails, run: flutter doctor --verbose
echo • Make sure both devices are connected: adb devices
echo • For network issues, check Firebase configuration
echo • For QR scanning, ensure camera permissions are granted
echo.

pause