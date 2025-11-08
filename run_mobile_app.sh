#!/bin/bash

# QRide Mobile App Wireless Launcher
# This script runs the Flutter app on your physical phone wirelessly

echo "📱 QRide Mobile App - Wireless Launcher"
echo "========================================"

# Check if Flutter is installed
if ! command -v flutter &> /dev/null; then
    echo "❌ Error: Flutter is not installed or not in PATH"
    echo "Please install Flutter SDK first: https://flutter.dev/docs/get-started/install"
    exit 1
fi

echo "✅ Flutter found: $(flutter --version | head -1)"

# Check if we're in a Flutter project directory
if [ ! -f "pubspec.yaml" ]; then
    echo "❌ Error: pubspec.yaml not found!"
    echo "Please run this script from the Flutter project root directory."
    exit 1
fi

echo "✅ Flutter project detected: QRide"

# Clean and get dependencies
echo "🧹 Cleaning project and getting dependencies..."
flutter clean
flutter pub get

# Check for connected devices
echo "📱 Checking for connected devices..."
DEVICES=$(flutter devices --machine 2>/dev/null)

if [ -z "$DEVICES" ] || [ "$DEVICES" = "[]" ]; then
    echo ""
    echo "📋 SETUP INSTRUCTIONS FOR WIRELESS CONNECTION:"
    echo "=============================================="
    echo ""
    echo "🔌 STEP 1: Enable USB Debugging on your phone"
    echo "   • Go to Settings > About Phone"
    echo "   • Tap 'Build Number' 7 times to enable Developer Options"
    echo "   • Go to Settings > Developer Options"
    echo "   • Enable 'USB Debugging'"
    echo ""
    echo "🔗 STEP 2: Connect via USB first"
    echo "   • Connect your phone to computer via USB cable"
    echo "   • Allow USB debugging when prompted on phone"
    echo "   • Run: adb devices (should show your device)"
    echo ""
    echo "📶 STEP 3: Enable Wireless Debugging (Android 11+)"
    echo "   • In Developer Options, enable 'Wireless Debugging'"
    echo "   • Connect phone and computer to same WiFi network"
    echo "   • Run: adb tcpip 5555"
    echo "   • Find your phone's IP: Settings > About Phone > Status > IP Address"
    echo "   • Run: adb connect YOUR_PHONE_IP:5555"
    echo "   • Disconnect USB cable"
    echo ""
    echo "🔄 STEP 4: Re-run this script"
    echo ""
    echo "🛠️  TROUBLESHOOTING:"
    echo "   • Ensure phone and computer are on same WiFi"
    echo "   • Check firewall settings"
    echo "   • Try: adb kill-server && adb start-server"
    echo ""
    read -p "Press Enter after setting up wireless connection..."
    
    # Check again after user setup
    DEVICES=$(flutter devices --machine 2>/dev/null)
    if [ -z "$DEVICES" ] || [ "$DEVICES" = "[]" ]; then
        echo "❌ No devices found. Please follow the setup instructions above."
        exit 1
    fi
fi

# Show available devices
echo "📱 Available devices:"
flutter devices

# Get device count
DEVICE_COUNT=$(echo "$DEVICES" | jq length 2>/dev/null || echo "0")

if [ "$DEVICE_COUNT" -eq 0 ]; then
    echo "❌ No devices available"
    exit 1
elif [ "$DEVICE_COUNT" -eq 1 ]; then
    DEVICE_ID=$(echo "$DEVICES" | jq -r '.[0].id' 2>/dev/null)
    DEVICE_NAME=$(echo "$DEVICES" | jq -r '.[0].name' 2>/dev/null)
    echo "✅ Using device: $DEVICE_NAME ($DEVICE_ID)"
else
    echo ""
    echo "🔢 Multiple devices found. Select device:"
    echo "$DEVICES" | jq -r '.[] | "\(.id): \(.name)"' 2>/dev/null || flutter devices
    echo ""
    read -p "Enter device ID: " DEVICE_ID
fi

# Check if device is wireless
if echo "$DEVICE_ID" | grep -q ":5555"; then
    echo "📶 Wireless connection detected!"
else
    echo "🔌 USB connection detected"
fi

# Build and run the app
echo ""
echo "🚀 Building and launching QRide mobile app..."
echo "📱 Target device: $DEVICE_ID"
echo ""

# Run in debug mode with hot reload
flutter run -d "$DEVICE_ID" --dart-define=ENVIRONMENT=development

echo ""
echo "🎯 QRide Mobile App Features:"
echo "   • QR Code Scanning for Driver Verification"
echo "   • Real-time GPS Location Tracking"
echo "   • Driver Safety Monitoring"
echo "   • Emergency Contact Integration"
echo "   • Offline Data Synchronization"
echo ""
echo "📱 App is now running on your phone!"
echo "⚡ Hot reload enabled - make changes and save to see updates instantly"
echo "🛑 To stop: Press 'q' + Enter, or Ctrl+C"