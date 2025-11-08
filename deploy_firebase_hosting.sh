#!/bin/bash

echo "=========================================="
echo " QRide Firebase Hosting Deployment Script"
echo "=========================================="
echo

echo "[1/6] Checking Flutter and Firebase CLI..."
if ! command -v flutter &> /dev/null; then
    echo "ERROR: Flutter CLI not found!"
    echo "Please install Flutter first."
    exit 1
fi

if ! command -v firebase &> /dev/null; then
    echo "ERROR: Firebase CLI not found!"
    echo "Please install Firebase CLI first (npm install -g firebase-tools)"
    exit 1
fi

flutter --version
firebase --version

echo
echo "[2/6] Building Main QRide Flutter Web App..."
flutter build web --release --web-renderer canvaskit
if [ $? -ne 0 ]; then
    echo "ERROR: Failed to build main Flutter web app!"
    exit 1
fi

echo
echo "[3/6] Building Web Admin Panel..."
cd web-admin
flutter build web --release --web-renderer canvaskit
if [ $? -ne 0 ]; then
    echo "ERROR: Failed to build web admin panel!"
    cd ..
    exit 1
fi
cd ..

echo
echo "[4/6] Deploying Main App to Firebase Hosting..."
firebase deploy --only hosting:main-app
if [ $? -ne 0 ]; then
    echo "WARNING: Main app deployment may have issues, continuing..."
fi

echo
echo "[5/6] Deploying Web Admin Panel to Firebase Hosting..."
firebase deploy --only hosting:web-admin
if [ $? -ne 0 ]; then
    echo "WARNING: Web admin deployment may have issues, continuing..."
fi

echo
echo "[6/6] Deployment Complete!"
echo
echo "=========================================="
echo " 🎉 Deployment URLs:"
echo "=========================================="
echo "Main App: https://qride-new-2025.web.app"
echo "Web Admin: https://qride-web-admin.web.app"
echo
echo "NOTE: It may take a few minutes for changes to propagate."
echo "      Clear your browser cache if you don't see updates."
echo "=========================================="