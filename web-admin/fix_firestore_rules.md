# 🔧 Manual Fix: Firestore Security Rules

## Problem: "Failed to load users from Firebase"

**Cause:** Firestore security rules are blocking web access to the `users` collection.

## Solution: Update Firestore Rules

### Step 1: Access Firebase Console

1. Go to: https://console.firebase.google.com
2. Select your project: `qride-new-2025`
3. Click on **"Firestore Database"** in the left menu
4. Click on the **"Rules"** tab

### Step 2: Check Current Rules

You'll see something like:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // This is likely blocking access:
    match /{document=**} {
      allow read, write: if false; // BLOCKS EVERYTHING
    }
  }
}
```

### Step 3: Update Rules for Testing (Temporary)

Replace with this **TESTING ONLY** rule:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // TESTING ONLY - Allow all access
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

### Step 4: Apply Rules

1. Click **"Publish"** button
2. Wait for rules to deploy (30 seconds)
3. Test your app again

### Step 5: Secure Rules for Production (Later)

After testing works, use these more secure rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users collection - allow read for admin dashboard
    match /users/{userId} {
      allow read: if true; // Admin dashboard can read all users
      allow write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Activities/rides collections
    match /{collection=**} {
      allow read: if true; // Admin dashboard can read all data
      allow write: if request.auth != null;
    }
  }
}
```

## ⚠️ IMPORTANT SECURITY NOTE:

- The `if true` rule is **ONLY for testing**
- Never use `if true` in production
- Always implement proper authentication checks
- The temporary rule allows anyone to read your data

## ✅ How to Verify Fix:

1. Apply the testing rules above
2. Refresh your QRide admin dashboard
3. Check if "Failed to load users" error disappears
4. You should see user data loading