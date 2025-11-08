#!/bin/bash

echo "🎨 QRide Modern WebApp Test Script"
echo "====================================="
echo

echo "🔍 Checking Flutter installation..."
if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter not found! Please install Flutter first."
    exit 1
fi

flutter --version
echo

echo "📦 Getting dependencies..."
flutter pub get
if [ $? -ne 0 ]; then
    echo "❌ Failed to get dependencies!"
    exit 1
fi

echo
echo "🌐 Starting Modern WebApp in Chrome..."
echo
echo "🎯 Features to test:"
echo "  ✨ Animated Dashboard"
echo "  📊 Real-time Charts"  
echo "  🎨 Modern UI Design"
echo "  📱 Responsive Layout"
echo "  🔄 Firebase Sync"
echo
echo "🌐 URL: http://localhost:8080"
echo "🔑 No login required (testing mode)"
echo

# Open browser (works on macOS and most Linux distributions)
if command -v open &> /dev/null; then
    open "http://localhost:8080"
elif command -v xdg-open &> /dev/null; then
    xdg-open "http://localhost:8080"
fi

# Start Flutter web app
flutter run -d chrome --web-port=8080 --web-browser-flag="--disable-web-security"