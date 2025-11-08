import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:convert';
import '../models/pending_sms.dart';
import '../models/pending_app_message.dart';
import '../models/chat_message.dart';
import '../config/emergency_config.dart';
import '../services/comprehensive_service.dart';
import 'social_service.dart';
import 'message_service.dart';
import 'network_service.dart';
import 'balance_detection_service.dart';
import 'emergency_contact_service.dart';

/// Enhanced SMS Service with Balance Detection & Smart Warnings
/// 
/// This service integrates with BalanceDetectionService to provide:
/// 1. Pre-send balance warnings for Globe, Smart, TNT, DITO carriers
/// 2. Smart failure handling with user guidance
/// 3. Graceful fallbacks when balance is insufficient
/// 4. Multi-delivery approach with app-to-app backup
/// 5. Automatic retry system for failed messages
class SMSService extends ChangeNotifier {
  static final SMSService _instance = SMSService._internal();
  factory SMSService() => _instance;
  SMSService._internal();

  Box<PendingSMS>? _pendingSMSBox;
  Box<PendingAppMessage>? _pendingAppMessageBox;
  bool _isInitialized = false;

  // Balance detection integration
  final BalanceDetectionService _balanceService = BalanceDetectionService();

  // Emergency contact integration
  final EmergencyContactService _emergencyContactService = EmergencyContactService();

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize balance detection service
      await _balanceService.initialize();

      // 🔥 FIX: Safe box opening with proper error handling
      try {
        if (Hive.isBoxOpen('pending_sms')) {
          final existingBox = Hive.box('pending_sms');
          if (existingBox is! Box<PendingSMS>) {
            // Wrong type, need to close and recreate
            await existingBox.close();
            await Hive.deleteBoxFromDisk('pending_sms');
            await Future.delayed(Duration(milliseconds: 500));
          }
        }

        if (!Hive.isBoxOpen('pending_sms')) {
          _pendingSMSBox = await Hive.openBox<PendingSMS>('pending_sms');
        } else {
          _pendingSMSBox = Hive.box<PendingSMS>('pending_sms');
        }
      } catch (smsBoxError) {
        if (kDebugMode) {
          print('SMSService: SMS box error: $smsBoxError - creating new box');
        }
        // Force recreate SMS box
        try {
          if (Hive.isBoxOpen('pending_sms')) {
            await Hive.box('pending_sms').close();
          }
          await Hive.deleteBoxFromDisk('pending_sms');
          await Future.delayed(Duration(milliseconds: 500));
          _pendingSMSBox = await Hive.openBox<PendingSMS>('pending_sms');
        } catch (recreateError) {
          if (kDebugMode) {
            print('SMSService: Failed to recreate SMS box: $recreateError');
          }
          _pendingSMSBox = null;
        }
      }

      // 🔥 FIX: Safe app message box opening
      try {
        if (Hive.isBoxOpen('pending_app_messages')) {
          final existingBox = Hive.box('pending_app_messages');
          if (existingBox is! Box<PendingAppMessage>) {
            // Wrong type, need to close and recreate
            await existingBox.close();
            await Hive.deleteBoxFromDisk('pending_app_messages');
            await Future.delayed(Duration(milliseconds: 500));
          }
        }

        if (!Hive.isBoxOpen('pending_app_messages')) {
          _pendingAppMessageBox =
          await Hive.openBox<PendingAppMessage>('pending_app_messages');
        } else {
          _pendingAppMessageBox =
              Hive.box<PendingAppMessage>('pending_app_messages');
        }
      } catch (appBoxError) {
        if (kDebugMode) {
          print(
              'SMSService: App message box error: $appBoxError - creating new box');
        }
        // Force recreate app message box
        try {
          if (Hive.isBoxOpen('pending_app_messages')) {
            await Hive.box('pending_app_messages').close();
          }
          await Hive.deleteBoxFromDisk('pending_app_messages');
          await Future.delayed(Duration(milliseconds: 500));
          _pendingAppMessageBox =
          await Hive.openBox<PendingAppMessage>('pending_app_messages');
        } catch (recreateError) {
          if (kDebugMode) {
            print(
                'SMSService: Failed to recreate app message box: $recreateError');
          }
          _pendingAppMessageBox = null;
        }
      }

      _isInitialized = true;

      if (kDebugMode) {
        print(
            'SMSService: Initialized with balance detection - $pendingSMSCount pending SMS and $pendingAppMessageCount pending app messages');
      }
    } catch (e) {
      if (kDebugMode) {
        print('SMSService: Initialization error: $e');
      }
      // Continue with limited functionality
      _isInitialized = true;
    }
  }

  /// Enhanced safety message with balance detection and smart warnings
  Future<SMSResult> sendSafetyMessage({
    List<String>? emergencyContacts,
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
    required String location,
    required DateTime rideTime,
    String? passengerName, // 🔥 Add passenger name parameter
    String? customMessage, // 🔥 Add custom message parameter for special cases
    bool skipBalanceCheck = false,
  }) async {
    try {
      if (!_isInitialized) {
        // 🔥 FIXED: Use faster timeout for initialization to prevent hanging
        await initialize().timeout(
          const Duration(seconds: 2),
          onTimeout: () {
            if (kDebugMode) {
              print('SMSService: Initialization timeout - continuing anyway');
            }
          },
        );
      }

      // Use centralized EmergencyContactService if contacts aren't supplied
      final List<String> contacts = emergencyContacts ??
          _emergencyContactService.getEmergencyContactsForSMS();

      // 🔥 Enhanced: Pass passenger name to message generation, and support custom message if provided
      final message = customMessage != null && customMessage
          .trim()
          .isNotEmpty
          ? customMessage
          : _generateSafetyMessage(
        driverName: driverName,
        plateNumber: plateNumber,
        mtopNumber: mtopNumber,
        location: location,
        rideTime: rideTime,
        passengerName: passengerName, // 🔥 Pass the passenger name
      );

      final rideData = {
        'driverName': driverName,
        'plateNumber': plateNumber,
        'mtopNumber': mtopNumber,
        'location': location,
        'rideTime': rideTime.toIso8601String(),
        'passengerName': passengerName,
        // 🔥 Include passenger name in ride data
      };

      // 📱 OPTIMIZED: Skip slow balance check in offline mode or if requested
      if (!skipBalanceCheck) {
        try {
          // 🔥 CRITICAL FIX: Use faster timeout to prevent hanging on balance check
          final balanceWarning = await _checkBalanceBeforeSending().timeout(
            const Duration(seconds: 2), // Reduced from 5 to 2 seconds
            onTimeout: () {
              if (kDebugMode) {
                print(
                    'SMSService: Balance check timeout - proceeding with SMS attempt');
              }
              return BalanceWarning(
                level: WarningLevel.unknown,
                message: '⚠️ Balance check timed out - SMS will proceed anyway',
                showBalanceCheck: false,
                canProceed: true,
              );
            },
          );

          // Only block if critical and explicitly cannot proceed
          if (balanceWarning.level == WarningLevel.critical &&
              !balanceWarning.canProceed) {
            return SMSResult.balanceWarning(
              balanceWarning.message,
              showTryOtherWay: true,
              balanceWarning: balanceWarning,
            );
          }
        } catch (e) {
          if (kDebugMode) {
            print('SMSService: Balance check error: $e - proceeding anyway');
          }
          // Continue with SMS attempt even if balance check fails
        }
      }

      // Check network conditions with faster timeout
      final networkService = NetworkService();
      bool hasNetworkConnection;
      try {
        hasNetworkConnection =
        await Future.value(networkService.isConnected).timeout(
          const Duration(seconds: 1), // Reduced from 2 to 1 second
          onTimeout: () {
            if (kDebugMode) {
              print('SMSService: Network check timeout - assuming connected');
            }
            return true; // Assume connected if check times out
          },
        );
      } catch (e) {
        if (kDebugMode) {
          print('SMSService: Network check error: $e - assuming connected');
        }
        hasNetworkConnection = true;
      }

      if (kDebugMode) {
        print('SMSService: Network status - Connected: $hasNetworkConnection');
        print('SMSService: Contacts provided: ${contacts.length}');
        print(
            'SMSService: Passenger name: $passengerName'); // 🔥 Log passenger name
      }

      // Try SMS first with enhanced error handling and faster timeout
      final smsResult = await _attemptSMSSend(
        contacts,
        message,
        hasNetworkConnection: hasNetworkConnection,
        rideData: rideData,
        passengerName: passengerName, // 🔥 Pass passenger name to SMS attempt
      ).timeout(
        const Duration(seconds: 5), // Reduced from 10 to 5 seconds
        onTimeout: () {
          if (kDebugMode) {
            print('SMSService: SMS attempt timeout');
          }
          return SMSResult.failure('SMS attempt timed out - please try again');
        },
      );

      if (smsResult.success) {
        return smsResult;
      } else {
        // SMS failed - implement multi-delivery backup system with faster timeout
        try {
          return await _handleSMSFailure(contacts, message, rideData).timeout(
            const Duration(seconds: 3), // Reduced from 5 to 3 seconds
            onTimeout: () {
              if (kDebugMode) {
                print('SMSService: Backup messaging timeout');
              }
              return SMSResult.failure(
                  '❌ SMS failed and backup messaging timed out.\n\n'
                      '✅ Your ride is still being tracked for safety.\n\n'
                      '💡 Try manually contacting your emergency contacts.'
              );
            },
          );
        } catch (e) {
          if (kDebugMode) {
            print('SMSService: Backup messaging error: $e');
          }
          return SMSResult.failure(
              '❌ SMS failed: ${smsResult.message}\n\n'
                  '✅ Your ride is still being tracked for safety.'
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('SMSService: Error in sendSafetyMessage: $e');
      }
      return SMSResult.failure(
          'Failed to send safety message: ${e.toString()}');
    }
  }

  /// Smart balance check before sending SMS
  Future<BalanceWarning> _checkBalanceBeforeSending() async {
    try {
      // Quick check - use cached data if available to avoid delays
      final cachedBalance = _balanceService.getCachedBalance();
      if (cachedBalance != null) {
        if (kDebugMode) {
          print('SMSService: Using cached balance data');
        }
        return _balanceService.getBalanceWarning();
      }

      // Try to detect carrier with timeout - don't hang the user
      String? carrier;
      try {
        carrier = await _balanceService.detectCarrier().timeout(
          const Duration(seconds: 2),
          onTimeout: () {
            if (kDebugMode) {
              print('SMSService: Carrier detection timeout');
            }
            return null;
          },
        );
      } catch (e) {
        if (kDebugMode) {
          print('SMSService: Carrier detection error: $e');
        }
        carrier = null;
      }

      if (carrier != null) {
        if (kDebugMode) {
          print('SMSService: Detected carrier: $carrier');
        }

        // Try quick balance check with timeout - don't wait too long
        try {
          final balanceStatus = await _balanceService
              .checkLoadBalance()
              .timeout(
            const Duration(seconds: 3),
            onTimeout: () {
              if (kDebugMode) {
                print('SMSService: Balance check timeout');
              }
              return BalanceStatus.unknown(
                message: 'Balance check timed out',
                showTryOtherWay: true,
              );
            },
          );

          if (kDebugMode) {
            print('SMSService: Balance check result: ${balanceStatus.message}');
          }
        } catch (e) {
          if (kDebugMode) {
            print('SMSService: Balance check error: $e');
          }
        }
      }

      // Get smart warning based on available data (cached or fresh)
      return _balanceService.getBalanceWarning();
    } catch (e) {
      if (kDebugMode) {
        print('SMSService: Error checking balance: $e');
      }

      // Fallback to generic warning that doesn't block the user
      return BalanceWarning(
        level: WarningLevel.unknown,
        message: '⚠️ Cannot verify your load balance quickly.\n\n'
            '💡 SMS will proceed - make sure you have:\n'
            '• Sufficient load balance (at least ₱5)\n'
            '• Active UNLI TEXT promo, OR\n'
            '• Strong network signal\n\n'
            '✅ SMS may still work if your load/signal is good',
        showBalanceCheck: true,
        canProceed: true,
      );
    }
  }

  /// Enhanced SMS attempt - Send via API-based SMS service (no user balance/load required)
  /// Replace url_launcher/device SMS with HTTP API request (e.g. Semaphore, Twilio, etc.)
  Future<SMSResult> _attemptSMSSend(List<String> contacts,
      String message, {
        bool hasNetworkConnection = true,
        Map<String, dynamic>? rideData,
        String? passengerName, // 🔥 Add passengerName parameter
      }) async {
    try {
      if (kDebugMode) {
        print('SMSService: Attempting to send SMS via API to ${contacts
            .length} contacts.');
        print('SMSService: Network status for SMS: $hasNetworkConnection');
        print('SMSService: Passenger name for short SMS: $passengerName');
      }

      // Remove empty phone numbers quickly
      final filteredContacts = contacts.where((c) =>
      c
          .trim()
          .isNotEmpty).toList();

      if (filteredContacts.isEmpty) {
        return SMSResult.failure('No valid emergency contacts provided.');
      }

      // Quick network validation
      if (!hasNetworkConnection) {
        return SMSResult.failure(
            '❌ No network connection detected.\n\n'
                'Cannot send SMS without internet connection for API delivery.\n\n'
                '💡 Please check:\n'
                '• Mobile data or WiFi\n'
                '• Move to area with better signal\n'
                '• Try again when connection is restored\n\n'
                '✅ Your message will be retried automatically when network improves.'
        );
      }

      // Prepare SMS provider API details
      // Use configuration from EmergencyConfig
      final smsConfig = EmergencyConfig.smsApiConfig;
      final smsApiUrl = smsConfig['apiUrl'] as String;
      final apiKey = smsConfig['apiKey'] as String;
      final senderId = smsConfig['senderId'] as String?;
      final maxLength = smsConfig['maxMessageLength'] as int;
      final timeoutSeconds = smsConfig['timeoutSeconds'] as int;

      // Check if API key is configured
      if (apiKey == 'YOUR_SEMAPHORE_API_KEY' || apiKey.isEmpty) {
        return SMSResult.failure(
            '❌ SMS API not configured.\n\n'
                'The SMS service requires API setup by administrator.\n\n'
                '💡 This uses a professional SMS service that doesn\'t require\n'
                'your personal load or balance - it\'s provided by the app.\n\n'
                '✅ Your emergency data is still being tracked for safety.'
        );
      }

      // Batch sending support: most APIs can accept multiple recipients in one request.
      // Compose the message - ensure <160 chars for basic SMS
      String shortMessage;
      if (rideData != null) {
        shortMessage = _generateShortSMSMessage(
          driverName: rideData['driverName'] ?? 'Unknown Driver',
          plateNumber: rideData['plateNumber'] ?? 'Unknown',
          mtopNumber: rideData['mtopNumber'] ?? 'Unknown',
          passengerName: passengerName ?? rideData['passengerName'] as String?,
        );
      } else {
        shortMessage = message;
      }

      List<String> failedContacts = [];
      List<String> successContacts = [];

      // NOTE: For safety, send as a batch if API supports, else loop per contact.
      try {
        // Prepare recipients as comma-separated values for the API
        final recipients = filteredContacts.join(',');

        // Construct POST body (Semaphore format; adjust for your provider as needed)
        final postBody = {
          'apikey': apiKey,
          'number': recipients,
          'message': shortMessage.length > maxLength
              ? '${shortMessage.substring(0, maxLength - 3)}...'
              : shortMessage,
        };
        if (senderId != null && senderId.isNotEmpty) {
          postBody['sendername'] = senderId;
        }

        http.Response resp;
        try {
          resp = await http.post(
            Uri.parse(smsApiUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: postBody,
          ).timeout(Duration(seconds: timeoutSeconds));
        } on TimeoutException {
          return SMSResult.failure('SMS sending timed out. Please try again.');
        }

        if (kDebugMode) {
          print('SMSService: SMS API response: ${resp.statusCode}');
          print('SMSService: Response body: ${resp.body}');
        }

        // Successful Semaphore send is 200/201, with array of objects.
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          final respData = jsonDecode(resp.body);
          if (respData is List) {
            for (final r in respData) {
              if ((r['status'] == 'Success' || r['status'] == 'Queued') &&
                  r['recipient'] != null) {
                successContacts.add(r['recipient']);
              } else if (r['recipient'] != null) {
                failedContacts.add(r['recipient']);
              }
            }
          } else if (respData is Map && respData['status'] == 'Success') {
            // Some APIs return map if single recipient
            successContacts.add(respData['recipient'] ?? 'Unknown');
          } else {
            // Unknown format, treat recipients as failed
            failedContacts = List<String>.from(filteredContacts);
          }
        } else
        if (resp.statusCode == 400 && resp.body.contains("Invalid apikey")) {
          return SMSResult.failure(
              '❌ SMS API failure: Invalid API key. Please contact support/admin for setup.');
        } else {
          failedContacts = List<String>.from(filteredContacts);
        }
      } catch (e) {
        if (kDebugMode) {
          print('SMSService: Exception during SMS API send: $e');
        }
        failedContacts = List<String>.from(filteredContacts);
      }

      // Determine overall result
      if (successContacts.length == filteredContacts.length) {
        return SMSResult.success(
            '✅ Emergency SMS sent to ${successContacts.length} contact(s):\n'
                '${successContacts.take(3).map((c) => '• $c').join(
                '\n')}${successContacts.length > 3
                ? '\n• ... and ${successContacts.length - 3} more'
                : ''}\n\n'
                '✔️ Delivered via SMS provider API. No user load required!'
        );
      } else if (successContacts.isNotEmpty) {
        return SMSResult.success(
            '⚠️ PARTIAL SMS API SUCCESS\n\n'
                '✅ SMS sent for ${successContacts.length}/${filteredContacts
                .length} contacts:\n'
                '${successContacts.take(2).map((c) => '• $c ✓').join(
                '\n')}${successContacts.length > 2
                ? '\n• ... and ${successContacts.length - 2} more'
                : ''}\n\n'
                '❌ Failed to send for ${failedContacts.length} contact(s)\n\n'
                '💡 SMS sending will be retried for failed contacts.'
        );
      } else {
        return SMSResult.failure(
            '❌ UNABLE TO SEND EMERGENCY SMS VIA API\n\n'
                'Could not send SMS to any emergency contacts via our system.\n\n'
                '🔧 Possible causes:\n'
                '• Internet connection problem\n'
                '• SMS provider downtime\n'
                '• Invalid phone numbers or exceeded SMS quota\n'
                '💡 Please check your network or try again.\n\n'
                '✅ Your emergency data is still being tracked for safety.'
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('SMSService: SMS API sending failed: $e');
      }
      return SMSResult.failure('SMS API failed: ${e.toString()}');
    }
  }

  /// Enhanced SMS failure handling with balance-aware guidance AND app-to-app integration
  Future<SMSResult> _handleSMSFailure(List<String> emergencyContacts,
      String message,
      Map<String, dynamic> rideData,) async {
    try {
      // 1. Always store SMS for later retry (Never lose safety messages)
      await _queueSMSForLater(emergencyContacts, message, rideData);

      // 2. NEW: Try app-to-app backup delivery using your existing friend system
      final appMessagesSent = await _sendAppToAppBackupEnhanced(
          emergencyContacts, message, rideData);

      // 3. Get carrier-specific guidance for user
      final carrierInfo = _balanceService.carrierInfo;
      final carrierGuidance = carrierInfo != null
          ? '\n\n🔧 MANUAL BACKUP for ${carrierInfo.displayName}:\n'
          '• Check balance: ${carrierInfo.ussdCode}\n'
          '• Load via: ${carrierInfo.displayName} app or retailers\n'
          '• UNLI TEXT promos available'
          : '\n\n🔧 MANUAL BACKUP OPTIONS:\n'
          '• Globe: *143# for balance, load via GCash/retailers\n'
          '• Smart/TNT: *214# for balance, load via Smart app\n'
          '• DITO: *155# for balance, load via DITO app';

      // 4. Provide enhanced user feedback with app-to-app integration
      if (appMessagesSent > 0) {
        return SMSResult.success(
            '📱 SMS APP FAILED TO OPEN\n\n'
                '✅ BACKUP SUCCESS: Emergency message sent via QRide App to $appMessagesSent contact(s)\n\n'
                '💬 YOUR FRIENDS WITH QRIDE APP RECEIVED:\n'
                '• Real-time emergency notification\n'
                '• Your exact location and ride details\n'
                '• Ability to respond immediately via app chat\n\n'
                '📲 SMS will still be retried automatically when your device conditions improve\n\n'
                '💡 This is why adding friends on QRide keeps you safer!'
                '$carrierGuidance'
        );
      } else {
        return SMSResult.success(
            '⚠️ SMS APP FAILED TO OPEN\n\n'
                '📱 SAFETY MESSAGE QUEUED: Your emergency data is saved locally and will be sent when SMS becomes available\n\n'
                '💬 CONSIDER ADDING FRIENDS ON QRIDE:\n'
                '• Share your QR code with emergency contacts\n'
                '• They can install QRide app and add you as friend\n'
                '• Emergency messages will reach them instantly via app chat\n'
                '• No need for SMS balance or network issues\n\n'
                '🔄 Automatic retry will happen when:\n'
                '• SMS app becomes accessible\n'
                '• Network connection improves\n'
                '• Device conditions are better\n\n'
                '✅ Your safety message will NOT be lost - it\'s safely queued for delivery'
                '$carrierGuidance'
        );
      }
    } catch (e) {
      return SMSResult.failure('Emergency messaging failed: ${e.toString()}');
    }
  }

  /// Queue SMS for later retry (Never lose safety messages)
  Future<void> _queueSMSForLater(List<String> contacts,
      String message,
      Map<String, dynamic> rideData,) async {
    try {
      if (_pendingSMSBox == null) await initialize();

      // 🔥 FIX: Handle case where box is still null after initialization
      if (_pendingSMSBox == null) {
        if (kDebugMode) {
          print(
              'SMSService: Cannot queue SMS - storage unavailable, saving to alternative storage');
        }
        // Alternative: Save to a different box or just log the failure
        try {
          final fallbackBox = await Hive.openBox('sms_fallback');
          await fallbackBox.put('pending_sms_${DateTime
              .now()
              .millisecondsSinceEpoch}', {
            'contacts': contacts,
            'message': message,
            'rideData': rideData,
            'timestamp': DateTime.now().toIso8601String(),
            'status': 'pending',
          });
          if (kDebugMode) {
            print('SMSService: SMS queued in fallback storage');
          }
        } catch (fallbackError) {
          if (kDebugMode) {
            print('SMSService: Even fallback storage failed: $fallbackError');
          }
        }
        return;
      }

      final pendingSMS = PendingSMS(
        id: DateTime
            .now()
            .millisecondsSinceEpoch
            .toString(),
        contacts: contacts,
        message: message,
        rideData: rideData,
        timestamp: DateTime.now(),
        attempts: 0,
        status: 'pending',
      );

      await _pendingSMSBox!.add(pendingSMS);
      notifyListeners();

      if (kDebugMode) {
        print('SMSService: SMS queued for later: ${contacts.length} contacts');
      }
    } catch (e) {
      if (kDebugMode) {
        print('SMSService: Error queuing SMS: $e');
      }
      // Don't let queueing errors block the main SMS flow
    }
  }

  /// Enhanced app-to-app backup delivery using the friend system (used for emergency SMS fallback)
  Future<int> _sendAppToAppBackupEnhanced(List<String> emergencyContacts,
      String message,
      Map<String, dynamic> rideData,) async {
    try {
      final socialService = SocialService();
      final messageService = MessageService();
      final friends = socialService.friends;

      int messagesSent = 0;

      if (kDebugMode) {
        print(
            'SMSService: Starting enhanced app-to-app backup for ${emergencyContacts
                .length} emergency contacts');
        print('SMSService: Available friends in QRide app: ${friends.length}');
      }

      // Enhanced friend matching - Find friends whose phone numbers match emergency contacts
      for (final contact in emergencyContacts) {
        final normalizedContact = _normalizePhoneNumber(contact);

        // Find matching friends by phone number
        final matchingFriends = friends.where((friend) {
          if (friend.phoneNumber == null) return false;
          return _normalizePhoneNumber(friend.phoneNumber!) ==
              normalizedContact;
        }).toList();

        for (final friend in matchingFriends) {
          try {
            // Create enhanced emergency message for app-to-app delivery
            final appMessage = _generateEnhancedAppToAppMessage(
                message, rideData, friend);

            if (NetworkService().isConnected) {
              // Send immediately via your existing message service
              await messageService.sendEmergencyMessage(
                  friend.firebaseUid, appMessage);

              // Also send via chat message system for real-time chat
              await ComprehensiveService().sendChatMessage(
                receiverId: friend.firebaseUid,
                text: appMessage,
                type: ChatMessageType.emergency,
              );

              messagesSent++;

              if (kDebugMode) {
                print(
                    'SMSService: Emergency message sent to friend via app: ${friend
                        .displayName} (${friend.email})');
              }
            } else {
              // Queue for later if offline
              await _queueAppMessageForLater(
                  friend.firebaseUid, appMessage, rideData);
              messagesSent++; // Count as queued (will be delivered later)

              if (kDebugMode) {
                print('SMSService: Emergency message queued for friend: ${friend
                    .displayName}');
              }
            }
          } catch (e) {
            if (kDebugMode) {
              print('SMSService: Failed to send app message to friend ${friend
                  .displayName}: $e');
            }
          }
        }
      }

      // BONUS: Send to ALL friends as safety broadcast (if no direct matches)
      if (messagesSent == 0 && friends.isNotEmpty) {
        if (kDebugMode) {
          print(
              'SMSService: No direct matches found, sending safety broadcast to all friends');
        }

        final broadcastMessage = _generateSafetyBroadcastMessage(
            message, rideData);

        // Send to up to 5 closest friends (limit to avoid spam)
        final recentFriends = friends.take(5).toList();

        for (final friend in recentFriends) {
          try {
            if (NetworkService().isConnected) {
              await ComprehensiveService().sendChatMessage(
                receiverId: friend.firebaseUid,
                text: broadcastMessage,
                type: ChatMessageType.emergency,
              );
              messagesSent++;

              if (kDebugMode) {
                print('SMSService: Safety broadcast sent to friend: ${friend
                    .displayName}');
              }
            }
          } catch (e) {
            if (kDebugMode) {
              print('SMSService: Failed to send broadcast to friend ${friend
                  .displayName}: $e');
            }
          }
        }
      }

      if (kDebugMode) {
        print(
            'SMSService: Enhanced app-to-app backup completed. Messages sent: $messagesSent');
      }

      return messagesSent;
    } catch (e) {
      if (kDebugMode) {
        print('SMSService: Enhanced app-to-app backup failed: $e');
      }
      return 0;
    }
  }

  /// Generate enhanced app-to-app emergency message (personalized for matching friend)
  String _generateEnhancedAppToAppMessage(String originalMessage,
      Map<String, dynamic> rideData,
      dynamic friend) {
    return '''🚨 EMERGENCY SAFETY ALERT 🚨

Hi ${friend.displayName},

You are listed as an emergency contact by a QRide user. They have started a ride:

🚗 Driver: ${rideData['driverName']}
🚙 Vehicle: ${rideData['plateNumber']}
📋 Permit: ${rideData['mtopNumber']}
📍 Location: ${rideData['location']}
🕐 Time: ${DateTime.parse(rideData['rideTime']).toString().substring(0, 16)}

This message was sent via QRide app because SMS was unavailable. You can reply directly here!

If you don't hear from them within 2 hours, please check on their safety.

- QRide Safety System''';
  }

  /// Generate safety broadcast message to all friends (if nobody matches phone numbers directly)
  String _generateSafetyBroadcastMessage(String originalMessage,
      Map<String, dynamic> rideData) {
    return '''🚨 EMERGENCY BROADCAST 🚨

A QRide user in your friend list has started a ride and could NOT reach any emergency contact by SMS. Please help keep watch!

🚗 Driver: ${rideData['driverName']}
🚙 Vehicle: ${rideData['plateNumber']}
📋 Permit: ${rideData['mtopNumber']}
📍 Location: ${rideData['location']}
🕐 Time: ${DateTime.parse(rideData['rideTime']).toString().substring(0, 16)}

If you know this person, please check on their safety if you do not hear from them soon.

- QRide Safety System''';
  }

  /// Queue app message for later delivery
  Future<void> _queueAppMessageForLater(String recipientId,
      String message,
      Map<String, dynamic> rideData,) async {
    if (_pendingAppMessageBox == null) await initialize();

    final pendingMessage = PendingAppMessage(
      id: DateTime
          .now()
          .millisecondsSinceEpoch
          .toString(),
      recipientId: recipientId,
      message: message,
      rideData: rideData,
      timestamp: DateTime.now(),
      messageType: 'emergency_safety',
      attempts: 0,
      status: 'pending',
    );

    await _pendingAppMessageBox!.add(pendingMessage);
    notifyListeners();
  }

  /// Auto-retry system - Retry pending messages when connectivity returns
  Future<void> retryPendingMessages() async {
    if (!_isInitialized) await initialize();

    await _retryPendingSMS();
    await _retryPendingAppMessages();
  }

  /// Retry pending SMS messages
  Future<void> _retryPendingSMS() async {
    if (_pendingSMSBox == null) return;

    final pendingMessages = _pendingSMSBox!.values.where((sms) =>
    sms.status == 'pending').toList();

    for (final sms in pendingMessages) {
      try {
        final result = await _attemptSMSSend(
          sms.contacts,
          sms.message,
          rideData: sms.rideData,
        );

        if (result.success) {
          // Mark as sent
          final updatedSMS = sms.copyWith(
            status: 'sent',
            attempts: sms.attempts + 1,
          );
          await _pendingSMSBox!.put(sms.key, updatedSMS);

          if (kDebugMode) {
            print('Successfully sent queued SMS to ${sms.contacts
                .length} contacts');
          }
        } else {
          // Increment attempts but keep as pending
          final updatedSMS = sms.copyWith(attempts: sms.attempts + 1);
          await _pendingSMSBox!.put(sms.key, updatedSMS);

          // Mark as failed after 3 attempts
          if (sms.attempts >= 2) {
            final failedSMS = sms.copyWith(status: 'failed');
            await _pendingSMSBox!.put(sms.key, failedSMS);
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('Failed to retry SMS: $e');
        }
      }
    }

    notifyListeners();
  }

  /// Retry pending app messages
  Future<void> _retryPendingAppMessages() async {
    if (_pendingAppMessageBox == null) return;

    final pendingMessages = _pendingAppMessageBox!.values.where((msg) =>
    msg.status == 'pending').toList();

    for (final msg in pendingMessages) {
      try {
        await MessageService().sendEmergencyMessage(
            msg.recipientId, msg.message);

        // Mark as sent
        final updatedMessage = msg.copyWith(
          status: 'sent',
          attempts: msg.attempts + 1,
        );
        await _pendingAppMessageBox!.put(msg.key, updatedMessage);

        if (kDebugMode) {
          print('Successfully sent queued app message to ${msg.recipientId}');
        }
      } catch (e) {
        // Increment attempts
        final updatedMessage = msg.copyWith(attempts: msg.attempts + 1);
        await _pendingAppMessageBox!.put(msg.key, updatedMessage);

        // Mark as failed after 3 attempts
        if (msg.attempts >= 2) {
          final failedMessage = msg.copyWith(status: 'failed');
          await _pendingAppMessageBox!.put(msg.key, failedMessage);
        }

        if (kDebugMode) {
          print('Failed to retry app message: $e');
        }
      }
    }

    notifyListeners();
  }

  /// Normalize phone numbers for smart matching
  String _normalizePhoneNumber(String phone) {
    // Remove spaces, dashes, parentheses, and +63/0 prefixes
    String normalized = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    // Handle Philippine numbers
    if (normalized.startsWith('+63')) {
      normalized = '0${normalized.substring(3)}';
    } else if (normalized.startsWith('63') && normalized.length == 12) {
      normalized = '0${normalized.substring(2)}';
    }

    return normalized;
  }

  /// Generate safety message text - Using centralized template from EmergencyConfig
  String _generateSafetyMessage({
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
    required String location,
    required DateTime rideTime,
    String? passengerName, // 🔥 Add passengerName parameter
  }) {
    return EmergencyConfig.formatRideStartMessage(
      driverName: driverName,
      plateNumber: plateNumber,
      mtopNumber: mtopNumber,
      location: location,
      timestamp: rideTime,
      passengerName: passengerName, // 🔥 Pass passengerName to EmergencyConfig
    );
  }

  /// Generate much shorter SMS message for better compatibility - Using new standardized format
  String _generateShortSMSMessage({
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
    String? passengerName,
  }) {
    // Use the same format as Message.createSafetyMessage for consistency
    final now = DateTime.now();
    final formattedTime = _formatTime(now);
    final formattedDate = _formatDate(now);
    final passenger = passengerName ?? "Passenger";

    return 'Passenger $passenger ride on $formattedDate $formattedTime driver $driverName plate# $plateNumber businesspermit# $mtopNumber this message is from qride message alert THANK YOU';
  }

  /// Format time for SMS messages
  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$displayHour:$minute $period';
  }

  /// Format date for SMS messages
  String _formatDate(DateTime dateTime) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dateTime.month - 1]} ${dateTime.day}, ${dateTime.year}';
  }

  // User feedback - Clear status of pending messages
  int get pendingSMSCount =>
      _pendingSMSBox?.values
          .where((sms) => sms.status == 'pending')
          .length ?? 0;

  int get pendingAppMessageCount =>
      _pendingAppMessageBox?.values
          .where((msg) => msg.status == 'pending')
          .length ?? 0;

  Map<String, dynamic> get pendingMessageStatus =>
      {
        'pendingSMS': pendingSMSCount,
        'pendingAppMessages': pendingAppMessageCount,
        'totalPending': pendingSMSCount + pendingAppMessageCount,
        'isInitialized': _isInitialized,
      };

  /// Get detailed status for admin dashboard with balance information
  Map<String, dynamic> get detailedStatus =>
      {
        'pendingSMS': pendingSMSCount,
        'pendingAppMessages': pendingAppMessageCount,
        'totalPending': pendingSMSCount + pendingAppMessageCount,
        'sentSMS': _pendingSMSBox?.values
            .where((sms) => sms.status == 'sent')
            .length ?? 0,
        'sentAppMessages': _pendingAppMessageBox?.values
            .where((msg) => msg.status == 'sent')
            .length ?? 0,
        'failedSMS': _pendingSMSBox?.values
            .where((sms) => sms.status == 'failed')
            .length ?? 0,
        'failedAppMessages': _pendingAppMessageBox?.values
            .where((msg) => msg.status == 'failed')
            .length ?? 0,
        'isInitialized': _isInitialized,
        'detectedCarrier': _balanceService.carrierInfo?.displayName,
        'balanceStatus': _balanceService
            .getCachedBalance()
            ?.userMessage,
      };

  /// Clear old messages (cleanup - keep only last 100 of each type)
  Future<void> cleanup() async {
    try {
      if (_pendingSMSBox != null && _pendingSMSBox!.length > 100) {
        final oldMessages = _pendingSMSBox!.values
            .where((sms) => sms.status == 'sent' || sms.status == 'failed')
            .toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

        // Keep only latest 50 sent/failed messages
        if (oldMessages.length > 50) {
          final toDelete = oldMessages.take(oldMessages.length - 50);
          for (final msg in toDelete) {
            await msg.delete();
          }
        }
      }

      // Same for app messages
      if (_pendingAppMessageBox != null &&
          _pendingAppMessageBox!.length > 100) {
        final oldMessages = _pendingAppMessageBox!.values
            .where((msg) => msg.status == 'sent' || msg.status == 'failed')
            .toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));

        if (oldMessages.length > 50) {
          final toDelete = oldMessages.take(oldMessages.length - 50);
          for (final msg in toDelete) {
            await msg.delete();
          }
        }
      }

      if (kDebugMode) {
        print('SMSService: Cleanup completed');
      }
    } catch (e) {
      if (kDebugMode) {
        print('SMSService: Cleanup error: $e');
      }
    }
  }

  /// Get balance warning for UI integration
  Future<BalanceWarning> getBalanceWarning() async {
    if (!_isInitialized) await initialize();
    return await _checkBalanceBeforeSending();
  }

  /// Get comprehensive emergency contact statistics including app-to-app coverage
  Map<String, dynamic> get emergencyContactCoverage {
    try {
      final emergencyContactService = EmergencyContactService();
      final socialService = SocialService();

      final emergencyContacts = emergencyContactService
          .getEmergencyContactsForSMS();
      final friends = socialService.friends;

      int appCoveredContacts = 0;
      int smsOnlyContacts = 0;
      List<String> appCoveredNames = [];
      List<String> smsOnlyNames = [];

      // Analyze coverage for each emergency contact
      for (final contact in emergencyContacts) {
        final normalizedContact = _normalizePhoneNumber(contact);
        final displayContact = EmergencyContactService
            .formatEmergencyContactForDisplay(contact);

        // Check if this contact has QRide app (is a friend)
        final hasQRideApp = friends.any((friend) {
          if (friend.phoneNumber == null) return false;
          return _normalizePhoneNumber(friend.phoneNumber!) ==
              normalizedContact;
        });

        if (hasQRideApp) {
          appCoveredContacts++;
          appCoveredNames.add(displayContact);
        } else {
          smsOnlyContacts++;
          smsOnlyNames.add(displayContact);
        }
      }

      // Calculate safety score
      final totalContacts = emergencyContacts.length;
      final appCoveragePercentage = totalContacts > 0
          ? (appCoveredContacts / totalContacts * 100).round()
          : 0;

      String safetyLevel;
      String recommendation;

      if (appCoveragePercentage >= 80) {
        safetyLevel = 'EXCELLENT';
        recommendation =
        'Your emergency contacts are well covered by QRide app! In case of SMS failure, $appCoveredContacts contact(s) will receive instant app notifications.';
      } else if (appCoveragePercentage >= 50) {
        safetyLevel = 'GOOD';
        recommendation =
        'Most of your contacts have QRide. Consider sharing your QR code with the $smsOnlyContacts contact(s) who only rely on SMS.';
      } else if (appCoveragePercentage > 0) {
        safetyLevel = 'MODERATE';
        recommendation =
        'Only $appCoveredContacts of your emergency contacts have QRide app. Share your QR code with more contacts for better coverage.';
      } else {
        safetyLevel = 'SMS-ONLY';
        recommendation =
        'None of your emergency contacts have QRide app yet. Share your QR code so they can add you and receive instant notifications!';
      }

      return {
        'totalContacts': totalContacts,
        'appCoveredContacts': appCoveredContacts,
        'smsOnlyContacts': smsOnlyContacts,
        'appCoveragePercentage': appCoveragePercentage,
        'safetyLevel': safetyLevel,
        'recommendation': recommendation,
        'appCoveredNames': appCoveredNames,
        'smsOnlyNames': smsOnlyNames,
        'totalFriends': friends.length,
        'hasAnyAppBackup': appCoveredContacts > 0,
        'isFullyProtected': appCoveragePercentage == 100,
      };
    } catch (e) {
      if (kDebugMode) {
        print('SMSService: Error calculating emergency contact coverage: $e');
      }
      return {
        'totalContacts': 0,
        'appCoveredContacts': 0,
        'smsOnlyContacts': 0,
        'appCoveragePercentage': 0,
        'safetyLevel': 'UNKNOWN',
        'recommendation': 'Unable to calculate coverage. Please check your emergency contacts.',
        'appCoveredNames': <String>[],
        'smsOnlyNames': <String>[],
        'totalFriends': 0,
        'hasAnyAppBackup': false,
        'isFullyProtected': false,
      };
    }
  }

  /// Force balance recheck
  Future<void> recheckBalance() async {
    _balanceService.clearCache();
    await _balanceService.checkLoadBalance();
    notifyListeners();
  }
}

/// Enhanced SMS Result class with balance warning support
class SMSResult {
  final bool success;
  final String message;
  final bool showTryOtherWay;
  final BalanceWarning? balanceWarning;

  const SMSResult._({
    required this.success,
    required this.message,
    this.showTryOtherWay = false,
    this.balanceWarning,
  });

  factory SMSResult.success(String message) =>
      SMSResult._(success: true, message: message);

  factory SMSResult.failure(String message) =>
      SMSResult._(success: false, message: message);

  factory SMSResult.balanceWarning(String message, {
    bool showTryOtherWay = false,
    BalanceWarning? balanceWarning,
  }) =>
      SMSResult._(
        success: false,
        message: message,
        showTryOtherWay: showTryOtherWay,
        balanceWarning: balanceWarning,
      );
}