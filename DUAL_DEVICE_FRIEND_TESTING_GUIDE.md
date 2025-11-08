# Dual Device Friend Request Testing Guide

## 🎯 **SETUP COMPLETE**

### **Connected Devices:**

- 📱 **Device 1**: Infinix X6827 (Android 12 API 31) ✅ RUNNING
- 📱 **Device 2**: Infinix X6885 (Android 15 API 35) ✅ STARTING

## 🔥 **TESTING WORKFLOW**

### **Step 1: Verify App Status on Both Devices**

**Device 1 (X6827):**

- ✅ App running
- ✅ User: "aldrin john" logged in
- ✅ Profile created
- ✅ Firebase initialized
- ✅ Emergency contact service active

**Device 2 (X6885):**

- 🔄 Should be launching now in new terminal
- ⏳ Wait for app to fully load
- ⏳ Create different user account

### **Step 2: Create Different Users**

**Device 1 User Setup:** (X6827 - Already running)
```
Email: aldrin@qride.test (or existing account)
Name: Aldrin John  
Phone: 09171234567
Status: ✅ Already logged in and profile created
```

**Device 2 User Setup:** (X6885 - Starting)
```
Email: selayrojazeljade2@gmail.com
Name: Selay Rojazel Jade
Phone: 09281234567
Status: 🔄 Need to login and create profile
```

### **Step 3: Access Debug Friend QR Feature**

On **BOTH** devices:

1. **Open QRide App**
2. **Go to Dashboard**
3. **Look for "Debug Friend QR"** (purple button with bug icon)
4. **Tap to open Debug Friend QR Screen**

### **Step 4: Create Profiles (If Needed)**

If profile doesn't exist on either device:

1. **In Debug Friend QR screen**
2. **Tap "Create Profile" button**
3. **Verify "Profile Created: OK" status**
4. **Check that "QR Code Generated: OK"**

### **Step 5: Test Friend Request System**

#### **Method 1: Direct QR Data Testing**

**On Device 1:**

1. Open Debug Friend QR screen
2. Tap **"Copy QR Data"**
3. Send QR data to Device 2 (WhatsApp, SMS, etc.)

**On Device 2:**

1. Open Debug Friend QR screen
2. Paste QR data in the text field
3. Tap **"Test Parse QR"** → Should show success
4. Tap **"Send Friend Request"** → Should show success

**Back on Device 1:**

1. Tap **"Refresh Data"**
2. Check **"Friend Requests Status"** section
3. Should show: "Pending Requests (Received): OK"

#### **Method 2: QR Scanner Testing**

**On Device 1:**

1. Open Debug Friend QR screen
2. Screenshot the QR code displayed
3. Send screenshot to Device 2

**On Device 2:**

1. Go to Dashboard
2. Tap **"Scan QR Code"**
3. Point camera at Device 1's QR code (from screenshot)
4. Should detect friend profile and ask to send friend request

## 🔍 **DEBUGGING CHECKLIST**

### **Common Issues & Solutions:**

**Issue 1: No Profile Created**

- Solution: Use "Create Profile" button in Debug screen
- Verify: Profile Status shows all green checkmarks

**Issue 2: QR Data Not Parsing**

- Solution: Copy QR data exactly without extra spaces
- Verify: "Test Parse QR" shows valid profile data

**Issue 3: Friend Request Not Appearing**

- Solution: Tap "Refresh Data" on receiving device
- Verify: Friend Requests Status shows correct counts

**Issue 4: Firebase Sync Issues**

- Solution: App works offline-first, sync will happen later
- Verify: Local storage shows friend requests

## 📊 **Success Indicators**

### **Device 1 (Sender) Should Show:**

```
✅ Profile Status: All green
✅ QR Code Generated: Yes  
✅ Friend Requests Status:
   • Sent Requests: OK
   • Sent: 1
```

### **Device 2 (Receiver) Should Show:**

```
✅ Profile Status: All green
✅ Friend Requests Status:
   • Pending Requests (Received): OK
   • Pending: 1
   • From Aldrin John (aldrin@qride.test)
```

## 🎯 **Real-World Testing**

After debug testing works:

1. **Close Debug Screen**
2. **Use actual QR scanner**: Dashboard → "Scan QR Code"
3. **Scan friend's QR code directly**
4. **Should show friend request dialog**
5. **Accept/Decline requests in Friends screen**

### **Expected Friend Request Flow:**

**Device 2 should show request from:**

- **Name**: Aldrin John
- **Email**: aldrin@qride.test (or actual email used)

**Device 1 should show request to:**

- **Name**: Selay Rojazel Jade
- **Email**: selayrojazeljade2@gmail.com

## 📱 **Console Monitoring**

Watch the console logs for:

```
I/flutter: SocialService: Friend request sent to [Name]
I/flutter: SocialService: Friend request accepted from [Name]  
I/flutter: EmergencyContactService: Updated emergency contact
```

## 🚀 **Advanced Testing**

1. **Emergency Contact Sync**: Update emergency contact on one device, verify friend sees update
2. **SMS Integration**: Test if friend requests trigger SMS notifications
3. **Offline Mode**: Disconnect internet, verify friend requests queue and sync later
4. **Multi-Friend**: Send friend requests to multiple users

## ✅ **Success Criteria**

**Friend Request System Working When:**

- ✅ QR codes generate correctly on both devices
- ✅ QR parsing works in debug screen
- ✅ Friend requests send successfully
- ✅ Friend requests appear on receiving device
- ✅ Accept/decline functionality works
- ✅ Friends list updates correctly
- ✅ Emergency contact sync works between friends

## 🔧 **If Something Goes Wrong**

1. **Check Debug Friend QR screen first**
2. **Verify all status indicators are green**
3. **Use "Refresh Data" button**
4. **Clear test results and try again**
5. **Check console logs for error messages**
6. **Restart app if needed**

---

**Ready to test! Both devices should now be running the QRide app with friend request capabilities.
** 🎉