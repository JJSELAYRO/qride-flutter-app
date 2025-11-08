# SMS API Setup Guide for QRide

## Overview

QRide now uses a professional SMS API service instead of the user's personal load/balance. This
ensures:

- Emergency messages are always delivered
- Users don't need to worry about SMS balance
- No more "Provider not found" errors
- Reliable SMS delivery for safety

## Setup Instructions

### 1. Choose an SMS Provider

**Recommended for Philippines:**

- **Semaphore SMS** (https://semaphore.co) - Filipino company, reliable for PH numbers
- **Twilio** (https://twilio.com) - International provider with PH support

### 2. Get API Credentials

**For Semaphore:**

1. Go to https://semaphore.co
2. Sign up for an account
3. Go to API settings
4. Copy your API key

**For Twilio:**

1. Go to https://twilio.com
2. Sign up for an account
3. Get your Account SID and Auth Token
4. Buy a phone number for sending

### 3. Configure QRide

Edit `lib/config/emergency_config.dart`:

```dart
// For Semaphore
static const Map<String, dynamic> smsApiConfig = {
  'provider': 'semaphore',
  'apiUrl': 'https://api.semaphore.co/api/v4/messages',
  'apiKey': 'YOUR_ACTUAL_API_KEY_HERE', // Replace this!
  'senderId': 'QRide',
  'maxMessageLength': 160,
  'retryAttempts': 3,
  'timeoutSeconds': 10,
};

// For Twilio (alternative)
static const Map<String, dynamic> smsApiConfig = {
  'provider': 'twilio',
  'apiUrl': 'https://api.twilio.com/2010-04-01/Accounts/YOUR_ACCOUNT_SID/Messages.json',
  'accountSid': 'YOUR_TWILIO_ACCOUNT_SID',
  'authToken': 'YOUR_TWILIO_AUTH_TOKEN',
  'fromNumber': '+1234567890', // Your Twilio phone number
  'maxMessageLength': 160,
  'retryAttempts': 3,
  'timeoutSeconds': 10,
};
```

### 4. Test the Setup

1. Set `useTestMode: true` in `emergency_config.dart`
2. Add your phone number to `testNumbers`
3. Run the app and try sending an emergency SMS
4. Check if you receive the test message

### 5. Go Live

1. Set `useTestMode: false`
2. Deploy the app

## Cost Estimates

**Semaphore:** ~₱0.50-1.00 per SMS
**Twilio:** ~$0.02-0.05 per SMS

For 1000 emergency SMS per month: ~₱500-1000 total cost

## Benefits

✅ **No user load required** - App pays for SMS  
✅ **Higher reliability** - Professional SMS gateway  
✅ **No provider errors** - Proper API integration  
✅ **Better tracking** - Delivery reports available  
✅ **Multiple carriers** - Works with Globe, Smart, TNT, DITO

## Troubleshooting

**"SMS API not configured" error:**

- Check that API key is not "YOUR_SEMAPHORE_API_KEY"
- Verify credentials are correct

**Messages not sending:**

- Check internet connection
- Verify API endpoint URL
- Check API key validity
- Review SMS provider dashboard for errors

**For support:** Contact your SMS provider's customer service.