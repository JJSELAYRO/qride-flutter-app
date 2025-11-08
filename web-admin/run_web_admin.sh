#!/bin/bash

echo ""
echo "=========================================="
echo "  QRide Web Admin Dashboard"
echo "  Professional Flutter Web Admin Panel" 
echo "=========================================="
echo ""

echo "[1/4] Installing Flutter dependencies..."
flutter pub get
if [ $? -ne 0 ]; then
    echo "ERROR: Failed to install dependencies"
    exit 1
fi

echo ""
echo "[2/4] Generating model files..."
flutter packages pub run build_runner build
if [ $? -ne 0 ]; then
    echo "ERROR: Failed to generate model files"
    exit 1
fi

echo ""
echo "[3/4] Building web application..."
flutter build web
if [ $? -ne 0 ]; then
    echo "ERROR: Failed to build web application"
    exit 1
fi

echo ""
echo "[4/4] Starting web server..."
echo ""
echo "=========================================="
echo "  QRide Web Admin Dashboard is ready!"
echo "=========================================="
echo ""
echo "  🌐 Access your dashboard at:"
echo "  ✅ http://localhost:8080"
echo "  ✅ http://127.0.0.1:8080"
echo ""
echo "  📱 Synchronized with Firebase project:"
echo "  🔥 qride-new-2025.firebaseapp.com"
echo ""
echo "  🚀 Features available:"
echo "  ✅ Real-time driver management"
echo "  ✅ Firebase authentication"  
echo "  ✅ Live analytics dashboard"
echo "  ✅ QR code generation"
echo ""
echo "  Press Ctrl+C to stop the server"
echo "=========================================="
echo ""

cd build/web
python3 -m http.server 8080 || python -m http.server 8080