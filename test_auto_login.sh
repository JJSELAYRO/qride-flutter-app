#!/bin/bash

# 🚀 QRide Auto-Login & UI Test Script
# Test on Infinix X6885 wirelessly

echo "🚀 QRide: Testing Auto-Login & Clean UI on Infinix X6885"
echo ""

# Check connection
echo "📱 Checking Infinix connection..."
if ! adb devices | grep -q "device"; then
    echo "❌ Infinix not connected!"
    echo "💡 Connect via USB or wireless: adb connect [IP]:5555"
    exit 1
fi

echo "✅ Infinix X6885 connected!"
adb devices
echo ""

# Build and run with hot reload
echo "🏗️ Building and running QRide with auto-login..."
echo ""

flutter run --debug

echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║                 🎉 AUTO-LOGIN TESTING! 🎉                     ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""
echo "📱 **TEST CHECKLIST ON YOUR INFINIX:**"
echo ""
echo "🔐 **AUTO-LOGIN TESTING:**"
echo "   • First time: Register/login normally"
echo "   • Close app completely (recent apps → swipe away)"
echo "   • Reopen app → Should auto-login to dashboard"
echo "   • No login screen should appear on reopening"
echo ""
echo "🎨 **UI DESIGN TESTING:**"
echo "   • Dashboard shows REAL NAME (not 'Unknown')"
echo "   • Quick Actions has ONLY QR scan button"
echo "   • NO emergency button beside QR scan"
echo "   • Emergency still available in Features grid"
echo "   • QR scan button is full-width and prominent"
echo ""
echo "💾 **DATA FLOW TESTING:**"
echo "   • All data saves to Hive first (instant)"
echo "   • Then syncs to Firebase when online"
echo "   • Works offline perfectly"
echo "   • Auto-login persists across app restarts"
echo ""
echo "🛡️ **Perfect for community distribution!**"
echo "📱 Users never need to login again after first time!"
echo ""