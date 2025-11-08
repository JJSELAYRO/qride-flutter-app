#!/bin/bash

echo "============================================"
echo "   QRide Firebase Indexes Deployment"
echo "============================================"
echo ""
echo "This script will update your Firebase indexes"
echo "to fix the friend request synchronization issue."
echo ""
echo "Make sure you have Firebase CLI installed:"
echo "npm install -g firebase-tools"
echo ""
read -p "Press Enter to continue..."

echo ""
echo "Step 1: Logging into Firebase..."
firebase login

echo ""
echo "Step 2: Initializing Firebase project..."
firebase use --add

echo ""
echo "Step 3: Deploying indexes..."
firebase deploy --only firestore:indexes

echo ""
echo "============================================"
echo "   Deployment Complete!"
echo "============================================"
echo ""
echo "Your friend request indexes have been updated."
echo "The indexes are now building in Firebase Console."
echo ""
echo "Next steps:"
echo "1. Wait 5-10 minutes for indexes to build"
echo "2. Test the friend request feature in your app"
echo "3. Use the debug button in Balance Test Screen"
echo ""
read -p "Press Enter to exit..."