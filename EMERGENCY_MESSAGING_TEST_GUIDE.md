# 🔥 Emergency Messaging Test Guide - Infinix Device

## Pre-Test Setup on Your Infinix Device

### 1. **Prepare Two Test Accounts**

```
User 1 (Main): testuser1@qride.test
User 2 (Friend): testuser2@qride.test
```

### 2. **Required Test Data**

- **Emergency Contact**: 09171234567 (use a real number you can test)
- **Test SMS Number**: 09281234567 (different from emergency contact)
- **Driver QR**: Use existing driver QR or create test driver

### 3. **Network Conditions to Test**

- ✅ **Online**: WiFi + Mobile Data ON
- ⚠️ **Offline**: WiFi + Mobile Data OFF
- 📱 **SMS Only**: WiFi OFF, Mobile Data OFF, but SMS/Calls ON
- 💸 **No Load**: Remove mobile balance for SMS testing

---

## 🎯 Test Scenario 1: Perfect Conditions (Online + Load)

### Setup:

- ✅ Internet connected (WiFi or mobile data)
- ✅ Have SMS load balance
- ✅ Two users both have QRide app
- ✅ Users are friends on QRide
- ✅ Emergency contact matches friend's phone number

### Expected Result:

```
1. SMS app opens with pre-filled message ✅
2. User presses SEND in SMS app ✅  
3. SMS delivers to emergency contact ✅
4. SIMULTANEOUSLY: Friend gets app notification ✅
5. Friend can respond via QRide chat ✅
```

### Test Steps:

1. **User 1**: Scan driver QR → Start ride
2. **User 1**: Emergency alert triggers
3. **Check**: SMS app opens with message
4. **User 1**: Press SEND in SMS app
5. **Check**: User 2 gets both SMS AND app notification
6. **User 2**: Reply via QRide app chat
7. **Check**: User 1 receives chat reply

---

## 🎯 Test Scenario 2: No Load Balance (Online, No SMS Credit)

### Setup:

- ✅ Internet connected
- ❌ No SMS load balance
- ✅ Users are friends on QRide
- ✅ Emergency contact matches friend's phone number

### Expected Result:

```
1. SMS app opens but fails to send ❌
2. App detects SMS failure ✅
3. AUTOMATIC fallback to app messaging ✅
4. Friend gets app notification instantly ✅
5. User sees "SMS failed but app backup succeeded" ✅
```

### Test Steps:

1. **Preparation**: Remove SMS load balance
2. **User 1**: Scan driver QR → Start ride
3. **User 1**: Emergency alert triggers
4. **Check**: SMS app opens
5. **User 1**: Press SEND → SMS fails (no load)
6. **Check**: App shows "SMS failed but app backup successful"
7. **User 2**: Receives emergency message via QRide app
8. **User 2**: Reply via app chat
9. **Check**: User 1 gets immediate chat response

---

## 🎯 Test Scenario 3: Offline Mode (No Internet)

### Setup:

- ❌ No internet (WiFi and mobile data OFF)
- ✅ Have SMS load balance
- ❌ Cannot reach QRide servers
- ✅ SMS still works via cellular

### Expected Result:

```
1. SMS app opens and sends successfully ✅
2. App-to-app backup queued for later ⏳
3. When internet returns, queued messages send ✅
4. Local data preserved during offline period ✅
```

### Test Steps:

1. **Preparation**: Turn OFF WiFi and mobile data, keep cellular for SMS
2. **User 1**: Scan driver QR → Start ride
3. **User 1**: Emergency alert triggers
4. **Check**: SMS app opens with message
5. **User 1**: Press SEND → SMS delivers
6. **Check**: App shows "SMS sent, app backup queued"
7. **Turn ON internet**
8. **Check**: Queued app messages deliver to friends
9. **User 2**: Receives delayed app notification

---

## 🎯 Test Scenario 4: Complete Network Failure (No Internet + No SMS)

### Setup:

- ❌ No internet connection
- ❌ No SMS load balance
- ❌ No cellular signal for SMS
- ✅ Users are friends on QRide

### Expected Result:

```
1. SMS app opens but fails to send ❌
2. App-to-app backup also fails (no internet) ❌
3. Both messages queued for retry ⏳
4. User gets clear failure message with guidance ✅
5. When connectivity returns, both methods retry ✅
```

### Test Steps:

1. **Preparation**: Remove SMS load + turn OFF all internet
2. **User 1**: Scan driver QR → Start ride
3. **User 1**: Emergency alert triggers
4. **Check**: SMS app opens but fails
5. **Check**: App shows comprehensive failure message
6. **Check**: Messages queued for later retry
7. **Restore connectivity** (add load + turn on internet)
8. **Check**: Queued messages automatically retry and deliver

---

## 🎯 Test Scenario 5: Safety Broadcast (No Matching Friends)

### Setup:

- ✅ Internet connected
- ❌ No SMS load balance
- ✅ User has QRide friends
- ❌ NO friends match emergency contact phone numbers

### Expected Result:

```
1. SMS fails due to no load ❌
2. No direct friend matches found ❌
3. Safety broadcast sent to ALL friends ✅
4. Up to 5 friends get emergency alert ✅
5. Community safety network activated ✅
```

### Test Steps:

1. **Setup**: User 1 has emergency contact 09171234567
2. **Setup**: User 2 (friend) has different phone 09281234567
3. **Setup**: Remove User 1's SMS load balance
4. **User 1**: Scan driver QR → Start ride
5. **User 1**: Emergency alert triggers
6. **Check**: SMS fails
7. **Check**: No direct phone matches
8. **Check**: User 2 gets safety broadcast message
9. **User 2**: Can respond to help User 1

---

## 📱 Testing the Emergency Safety Dashboard

### Navigate to Dashboard:

```
Main Menu → Settings → Emergency Safety Dashboard
```

### Check Coverage Analysis:

1. **Safety Score**: Should show EXCELLENT/GOOD/MODERATE/SMS-ONLY
2. **Coverage Breakdown**:
    - Green contacts = Have QRide app
    - Orange contacts = SMS only
3. **App-to-App Status**: Friend count and backup availability
4. **SMS Status**: Pending/sent/failed counts
5. **Recommendations**: Personalized safety advice

### Test Dashboard Actions:

1. **Share QR Code** → Opens social dashboard
2. **Manage Emergency Contacts** → Opens emergency contacts screen
3. **Refresh Coverage** → Updates statistics

---

## 🔧 Debug Information to Monitor

### During Tests, Watch For:

#### Console Logs:

```
✅ SMSService: Starting enhanced app-to-app backup
✅ SMSService: Emergency message sent to friend via app
✅ SMSService: Safety broadcast sent to friend
❌ SMSService: SMS failed to send to contact
⏳ SMSService: Emergency message queued for friend
```

#### User Messages:

```
✅ "SMS APP OPENED SUCCESSFULLY!"
✅ "BACKUP SUCCESS: Emergency message sent via QRide App"
⚠️ "SMS APP FAILED TO OPEN"
❌ "UNABLE TO OPEN SMS APP"
```

#### Expected App Behavior:

- SMS app opens with pre-filled emergency message
- Clear success/failure messages
- Friends receive real-time app notifications
- Chat responses work immediately
- Messages queue for retry when offline

---

## 🏆 Success Criteria

### ✅ Test Passes If:

1. **SMS works when conditions are good** (load + signal)
2. **App-to-app backup activates when SMS fails**
3. **Friends receive instant app notifications**
4. **Chat responses work in real-time**
5. **Messages queue and retry when offline**
6. **Clear user feedback about what worked/failed**
7. **Safety dashboard shows accurate coverage**
8. **No app crashes during any scenario**

### ❌ Issues to Fix If:

- SMS app doesn't open
- App messages don't deliver to friends
- Friends don't get notifications
- Chat responses fail
- App crashes during emergency
- Wrong or confusing user messages

---

## 🚀 Quick Test Commands

### Build and Install:

```bash
flutter clean
flutter pub get
flutter build apk --debug
# Install on Infinix device
```

### Monitor Logs:

```bash
flutter logs
# Watch for SMSService debug messages
```

### Test Network Conditions:

```bash
# Turn OFF mobile data: Settings → Mobile Networks → Mobile Data OFF
# Turn OFF WiFi: Settings → WiFi → OFF
# Remove load: Dial *143# to check Globe balance
```

---

## 💡 Pro Testing Tips

### 1. **Use Real Phone Numbers**

- Use your actual contacts for realistic testing
- Test with family/friends who can install QRide

### 2. **Test All Network Conditions**

- Good signal + load balance
- Good signal + no load
- No signal + load balance
- No signal + no load
- WiFi only (no cellular)

### 3. **Monitor Both Devices**

- Watch sender device for success/failure messages
- Watch receiver device for notifications and chat

### 4. **Test Edge Cases**

- Multiple emergency contacts
- Mix of app friends and SMS-only contacts
- Airplane mode scenarios
- Battery saver mode effects

### 5. **Document Results**

- Screenshot success/failure messages
- Note timing of message delivery
- Record which scenarios work best

---

Ready to test? Start with **Test Scenario 1** (perfect conditions) to verify basic functionality,
then progressively test the failure scenarios to see how robust your emergency system is! 🔥