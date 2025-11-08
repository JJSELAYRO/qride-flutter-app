#!/bin/bash

echo "🔧 Friend Request Bug Fix Deployment"
echo "===================================="

# Step 1: Backup current files
echo "📦 Backing up current files..."
cp lib/api/social_service.dart lib/api/social_service_backup.dart
cp firestore.rules firestore.rules.backup

# Step 2: Deploy fixed social service
echo "🔧 Deploying fixed social service..."
cp lib/api/social_service_fixed.dart lib/api/social_service.dart

# Step 3: Update Firestore rules
echo "🔥 Updating Firestore security rules..."
cat > firestore.rules << 'EOF'
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isOwner(userId) {
      return request.auth != null && request.auth.uid == userId;
    }
    
    // 🔥 FIXED friend_requests collection with comprehensive permissions
    match /friend_requests/{requestId} {
      allow read: if isAuthenticated() && (
        (resource.data != null && (
          resource.data.receiverUid == request.auth.uid ||
          resource.data.senderUid == request.auth.uid ||
          resource.data.toId == request.auth.uid ||     // Legacy compatibility
          resource.data.fromId == request.auth.uid      // Legacy compatibility
        )) ||
        (request.resource.data != null && 
          request.resource.data.senderUid == request.auth.uid)
      );
      
      allow create: if isAuthenticated() && 
        request.resource.data != null &&
        (request.resource.data.senderUid == request.auth.uid ||
         request.resource.data.fromId == request.auth.uid);  // Legacy compatibility
      
      allow update: if isAuthenticated() && (
        (resource.data != null && (
          resource.data.receiverUid == request.auth.uid ||    // Can accept/decline
          resource.data.senderUid == request.auth.uid ||      // Can cancel/update
          resource.data.toId == request.auth.uid              // Legacy compatibility
        ))
      );
      
      allow delete: if isAuthenticated() && (
        resource.data.senderUid == request.auth.uid ||
        resource.data.fromId == request.auth.uid              // Legacy compatibility
      );
    }
    
    // Profiles collection
    match /profiles/{profileId} {
      allow read: if isAuthenticated();
      allow write: if isOwner(profileId);
      allow create: if isAuthenticated() && request.auth.uid == profileId;
    }
    
    // Users collection
    match /users/{userId} {
      allow read, write: if isOwner(userId);
      allow create: if isAuthenticated() && request.auth.uid == userId;
    }
    
    // Activities collection
    match /activities/{activityId} {
      allow read, write: if isAuthenticated();
      allow create: if isAuthenticated();
    }
    
    // Messages collection
    match /messages/{messageId} {
      allow read, write: if isAuthenticated();
      allow create: if isAuthenticated();
    }
  }
}
EOF

# Step 4: Deploy to Firebase
echo "🚀 Deploying to Firebase..."
firebase deploy --only firestore:rules

# Step 5: Clean and rebuild Flutter app
echo "🔧 Cleaning and rebuilding Flutter app..."
flutter clean
flutter pub get
flutter packages pub run build_runner build --delete-conflicting-outputs

# Step 6: Create testing script
echo "🧪 Creating testing script..."
cat > test_friend_requests.sh << 'EOF'
#!/bin/bash

echo "🧪 Testing Friend Request Fix"
echo "============================"

echo "📱 Follow these steps to test:"
echo ""
echo "1. User A: Open QRide app"
echo "2. User A: Go to Social → Add Friend → Scan QR"  
echo "3. User A: Scan User B's QR code"
echo "4. User A: Send friend request"
echo "5. Check console logs for: '✅ VERIFIED: Document exists with data'"
echo ""
echo "6. User B: Open QRide app"
echo "7. User B: Go to Social → Friends → Requests tab"
echo "8. User B: Tap 'Refresh' button"
echo "9. Should see: '📨 Received 1 friend requests'"
echo "10. Friend request should appear in the list"
echo ""
echo "✅ SUCCESS: When User B can see and accept the request"
echo "❌ FAILURE: If request doesn't appear in User B's Requests tab"
echo ""
echo "🔍 Debug commands:"
echo "flutter logs | grep -E '(friend|request|📨|✅|❌)'"
echo "firebase firestore:get friend_requests --limit 10"
EOF

chmod +x test_friend_requests.sh

# Step 7: Create rollback script
echo "🔄 Creating rollback script..."
cat > rollback_friend_fix.sh << 'EOF'
#!/bin/bash

echo "🔄 Rolling back friend request fix..."

# Restore backups
cp lib/api/social_service_backup.dart lib/api/social_service.dart
cp firestore.rules.backup firestore.rules

# Redeploy original rules
firebase deploy --only firestore:rules

# Clean build
flutter clean
flutter pub get

echo "✅ Rollback complete"
EOF

chmod +x rollback_friend_fix.sh

echo ""
echo "✅ Friend Request Bug Fix Deployed!"
echo "=================================="
echo ""
echo "🔧 Changes Applied:"
echo "1. Fixed social_service.dart with proper Firestore sync"
echo "2. Updated Firestore rules with comprehensive permissions"
echo "3. Added legacy field compatibility (fromId/toId)"
echo "4. Enhanced data validation and error handling"
echo "5. Added immediate verification checks"
echo ""
echo "🧪 Next Steps:"
echo "1. Run: ./test_friend_requests.sh"
echo "2. Test with two devices/accounts"
echo "3. Check debug logs for verification messages"
echo "4. If issues persist: ./rollback_friend_fix.sh"
echo ""
echo "🔍 Expected Debug Messages:"
echo "✅ Added to Firestore with ID: [document_id]"
echo "✅ VERIFIED: Document exists with data"
echo "📨 Incoming requests (receiverUid): 1"
echo "✅ Added friend request from [sender_name]"
echo ""
echo "🎯 Bug should be fixed when:"
echo "- User A sends request → sees success message"
echo "- User B refreshes → sees 1 pending request"
echo "- User B accepts → both become friends"