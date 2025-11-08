import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:hive/hive.dart';
import 'dart:async';
import '../config/emergency_config.dart';

/// Enhanced Balance Detection Service for Philippine Carriers
/// 
/// Detects load balance and promo status for major PH carriers:
/// Globe, Smart, TNT, DITO, Sun Cellular with smart warnings
/// and graceful failure handling
class BalanceDetectionService extends ChangeNotifier {
  static final BalanceDetectionService _instance = BalanceDetectionService
      ._internal();
  factory BalanceDetectionService() => _instance;
  BalanceDetectionService._internal();

  // Platform channel for native Android calls
  static const MethodChannel _channel = MethodChannel(
      'qride/balance_detection');

  // Philippine carrier database with enhanced detection - Updated to use EmergencyConfig
  static final Map<String, CarrierInfo> _carrierDatabase = {
    'Globe': CarrierInfo(
      name: 'Globe',
      displayName: 'Globe Telecom',
      ussdCode: '*143#',
      smsNumber: EmergencyConfig.getSMSServiceNumber('globe', 'balance'),
      smsKeyword: 'BAL',
      balancePatterns: [
        r'(?:Balance|Bal|Available):\s*(?:PHP\s*|₱|P)?(\d+(?:\.\d{2})?)',
        r'(?:Load|Amount|Credits):\s*(?:PHP\s*|₱|P)?(\d+(?:\.\d{2})?)',
        r'₱(\d+(?:\.\d{2})?)',
        r'PHP\s*(\d+(?:\.\d{2})?)',
      ],
      promoPatterns: [
        r'UNLI.*TEXT',
        r'UNLIMITED.*SMS',
        r'ALL.*TEXT.*\d+',
        r'SUPERSURF.*\d+',
        r'GoSURF.*\d+',
      ],
      lowBalanceThreshold: 5.0,
      networkIdentifiers: ['Globe', 'GLOBE', '51503', '51502', '51501'],
    ),
    'Smart': CarrierInfo(
      name: 'Smart',
      displayName: 'Smart Communications',
      ussdCode: '*214#',
      smsNumber: EmergencyConfig.getSMSServiceNumber('smart', 'balance'),
      smsKeyword: 'BALANCE',
      balancePatterns: [
        r'(?:Balance|Bal|Available):\s*(?:PHP\s*|₱|P)?(\d+(?:\.\d{2})?)',
        r'(?:Load|Amount|Credits):\s*(?:PHP\s*|₱|P)?(\d+(?:\.\d{2})?)',
        r'P(\d+(?:\.\d{2})?)',
        r'PHP\s*(\d+(?:\.\d{2})?)',
      ],
      promoPatterns: [
        r'UNLI.*TEXT',
        r'ALL.*TEXT.*\d+',
        r'BIG.*TEXT',
        r'GIGA.*\d+',
        r'SURF.*\d+',
      ],
      lowBalanceThreshold: 5.0,
      networkIdentifiers: ['Smart', 'SMART', '51510', '51511', '51503'],
    ),
    'TNT': CarrierInfo(
      name: 'TNT',
      displayName: 'Talk \'N Text',
      ussdCode: '*214#',
      smsNumber: EmergencyConfig.getSMSServiceNumber('tnt', 'balance'),
      smsKeyword: 'BALANCE',
      balancePatterns: [
        r'(?:Balance|Bal|Available):\s*(?:PHP\s*|₱|P)?(\d+(?:\.\d{2})?)',
        r'P(\d+(?:\.\d{2})?)',
        r'PHP\s*(\d+(?:\.\d{2})?)',
      ],
      promoPatterns: [
        r'UNLI.*TEXT',
        r'SURF.*\d+',
        r'GIGA.*\d+',
        r'TROPA.*\d+',
      ],
      lowBalanceThreshold: 5.0,
      networkIdentifiers: ['TNT', 'Talk N Text', '51510', '51511'],
    ),
    'DITO': CarrierInfo(
      name: 'DITO',
      displayName: 'DITO Telecommunity',
      ussdCode: '*155#',
      smsNumber: EmergencyConfig.getSMSServiceNumber('dito', 'balance'),
      smsKeyword: 'BAL',
      balancePatterns: [
        r'(?:Balance|Bal|Available):\s*(?:PHP\s*|₱|P)?(\d+(?:\.\d{2})?)',
        r'₱(\d+(?:\.\d{2})?)',
        r'PHP\s*(\d+(?:\.\d{2})?)',
      ],
      promoPatterns: [
        r'UNLI.*TEXT',
        r'UNLIMITED.*SMS',
        r'DITO.*\d+',
      ],
      lowBalanceThreshold: 5.0,
      networkIdentifiers: ['DITO', 'Dito', '51518'],
    ),
    'Sun': CarrierInfo(
      name: 'Sun',
      displayName: 'Sun Cellular',
      ussdCode: '*123#',
      smsNumber: EmergencyConfig.getSMSServiceNumber('sun', 'balance'),
      smsKeyword: 'BAL',
      balancePatterns: [
        r'(?:Balance|Bal|Available):\s*(?:PHP\s*|₱|P)?(\d+(?:\.\d{2})?)',
        r'P(\d+(?:\.\d{2})?)',
        r'PHP\s*(\d+(?:\.\d{2})?)',
      ],
      promoPatterns: [
        r'UNLI.*TEXT',
        r'ALL.*TEXT',
        r'SUN.*\d+',
      ],
      lowBalanceThreshold: 5.0,
      networkIdentifiers: ['Sun', 'SUN', '51518'],
    ),
  };

  String? _detectedCarrier;
  BalanceStatus? _lastBalance;
  DateTime? _lastCheck;
  Box? _cacheBox;

  /// Initialize the service with Hive cache
  Future<void> initialize() async {
    try {
      if (!Hive.isBoxOpen('balance_cache')) {
        _cacheBox = await Hive.openBox('balance_cache');
      } else {
        _cacheBox = Hive.box('balance_cache');
      }

      // Load cached carrier if available
      _detectedCarrier = _cacheBox?.get('last_carrier');

      if (kDebugMode) {
        print(
            'BalanceDetectionService: Initialized with cached carrier: $_detectedCarrier');
      }
    } catch (e) {
      if (kDebugMode) {
        print('BalanceDetectionService: Initialization error: $e');
      }
    }
  }

  /// Enhanced carrier detection with multiple methods
  Future<String?> detectCarrier() async {
    try {
      // Return cached carrier if recent
      if (_detectedCarrier != null && _cacheBox != null) {
        final cacheTime = _cacheBox!.get(
            'carrier_cache_time', defaultValue: 0) as int;
        if (DateTime
            .now()
            .millisecondsSinceEpoch - cacheTime < 3600000) { // 1 hour cache
          if (kDebugMode) {
            print(
                'BalanceDetectionService: Using cached carrier: $_detectedCarrier');
          }
          return _detectedCarrier;
        }
      }

      // Request permissions first
      final phonePermission = await Permission.phone.status;
      if (!phonePermission.isGranted) {
        final result = await Permission.phone.request();
        if (!result.isGranted) {
          if (kDebugMode) {
            print('BalanceDetectionService: Phone permission denied');
          }
          return null;
        }
      }

      // Try platform channel method
      try {
        final carrierName = await _channel.invokeMethod<String>(
            'getCarrierName');
        if (carrierName != null && carrierName.isNotEmpty) {
          final detectedCarrier = _mapCarrierName(carrierName);
          if (detectedCarrier != null) {
            _detectedCarrier = detectedCarrier;

            // Cache the result
            if (_cacheBox != null) {
              await _cacheBox!.put('last_carrier', detectedCarrier);
              await _cacheBox!.put('carrier_cache_time', DateTime
                  .now()
                  .millisecondsSinceEpoch);
            }

            if (kDebugMode) {
              print(
                  'BalanceDetectionService: Detected carrier: $detectedCarrier (from $carrierName)');
            }
            return detectedCarrier;
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('BalanceDetectionService: Platform channel error: $e');
        }
      }

      if (kDebugMode) {
        print(
            'BalanceDetectionService: Could not detect carrier automatically');
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('BalanceDetectionService: Error in detectCarrier: $e');
      }
      return null;
    }
  }

  /// Map carrier name to standardized carrier
  String? _mapCarrierName(String carrierName) {
    final normalized = carrierName.toLowerCase();

    for (final entry in _carrierDatabase.entries) {
      final carrierInfo = entry.value;
      for (final identifier in carrierInfo.networkIdentifiers) {
        if (normalized.contains(identifier.toLowerCase())) {
          return entry.key;
        }
      }
    }

    return null;
  }

  /// Smart balance check with graceful failure handling
  Future<BalanceStatus> checkLoadBalance() async {
    try {
      await initialize();

      // Detect carrier first
      final carrier = await detectCarrier();
      if (carrier == null) {
        return BalanceStatus.unknown(
          message: 'Cannot detect your mobile carrier automatically.\nThis is common on newer Android versions.',
          carrierHelp: _getManualCheckInstructions(),
          showTryOtherWay: true,
        );
      }

      final carrierInfo = _carrierDatabase[carrier];
      if (carrierInfo == null) {
        return BalanceStatus.unknown(
          message: 'Carrier $carrier not fully supported yet.',
          carrierHelp: 'Please check balance manually using your carrier\'s USSD code',
          showTryOtherWay: true,
        );
      }

      if (kDebugMode) {
        print('BalanceDetectionService: Checking balance for ${carrierInfo
            .displayName}');
      }

      // Try multiple methods in order of reliability
      final results = await Future.wait([
        _tryUSSDBalance(carrierInfo),
        _trySMSBalance(carrierInfo),
      ]);

      // Use the first successful result
      for (final result in results) {
        if (result.isValid) {
          _lastBalance = result;
          _lastCheck = DateTime.now();
          return result;
        }
      }

      // All methods failed - provide helpful guidance
      return BalanceStatus.unknown(
        message: 'Cannot check balance automatically on this device.\n'
            'This is normal due to Android security restrictions.',
        carrierHelp: _getManualCheckInstructions(carrierInfo),
        showTryOtherWay: true,
      );
    } catch (e) {
      if (kDebugMode) {
        print('BalanceDetectionService: Error in checkLoadBalance: $e');
      }
      return BalanceStatus.error(
        'Balance check failed: ${e.toString()}',
        showTryOtherWay: true,
      );
    }
  }

  /// Try USSD balance check (likely to fail on modern Android)
  Future<BalanceStatus> _tryUSSDBalance(CarrierInfo carrier) async {
    try {
      if (kDebugMode) {
        print('BalanceDetectionService: Attempting USSD ${carrier.ussdCode}');
      }

      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
          'checkLoadBalance');

      if (result != null && result['isValid'] == true) {
        final hasBalance = result['hasBalance'] as bool? ?? false;
        final amount = result['amount'] as double?;
        final message = result['message'] as String? ??
            'Balance check completed';

        return BalanceStatus.success(
          hasBalance: hasBalance,
          amount: amount,
          message: message,
          carrier: carrier.displayName,
          hasUnliText: message.toLowerCase().contains('unli'),
        );
      }

      return BalanceStatus.unknown(
        message: 'USSD method not available on this device',
        carrierHelp: 'Try manual check: ${carrier.ussdCode}',
      );
    } catch (e) {
      if (kDebugMode) {
        print('BalanceDetectionService: USSD failed: $e');
      }
      return BalanceStatus.unknown(
        message: 'USSD not supported',
        carrierHelp: 'Manual check: ${carrier.ussdCode}',
      );
    }
  }

  /// Try SMS balance check
  Future<BalanceStatus> _trySMSBalance(CarrierInfo carrier) async {
    try {
      if (kDebugMode) {
        print('BalanceDetectionService: Attempting SMS balance check');
      }

      // This would require SMS permissions and handling responses
      // For now, return guidance for manual SMS check
      return BalanceStatus.unknown(
        message: 'SMS balance check not fully implemented yet',
        carrierHelp: 'Manual SMS: Send "${carrier.smsKeyword}" to ${carrier
            .smsNumber}',
      );
    } catch (e) {
      if (kDebugMode) {
        print('BalanceDetectionService: SMS balance check failed: $e');
      }
      return BalanceStatus.unknown(
        message: 'SMS balance check failed',
        carrierHelp: 'Manual SMS: Send "${carrier.smsKeyword}" to ${carrier
            .smsNumber}',
      );
    }
  }

  /// Get manual check instructions
  String _getManualCheckInstructions([CarrierInfo? carrier]) {
    if (carrier != null) {
      return 'Manual Balance Check:\n'
          '• USSD: Dial ${carrier.ussdCode}\n'
          '• SMS: Send "${carrier.smsKeyword}" to ${carrier.smsNumber}\n'
          '• App: Check ${carrier.displayName} official app';
    }

    return 'Manual Balance Check Options:\n'
        '• Globe: Dial *143# or send "BAL" to 8080\n'
        '• Smart/TNT: Dial *214# or send "BALANCE" to 214\n'
        '• DITO: Dial *155# or send "BAL" to 155\n'
        '• Sun: Dial *123# or send "BAL" to 123';
  }

  /// Get balance warning for SMS service integration
  BalanceWarning getBalanceWarning() {
    final cached = getCachedBalance();

    if (cached == null) {
      return BalanceWarning(
        level: WarningLevel.unknown,
        message: '⚠️ Cannot verify load balance automatically.\n\n'
            '💡 Please ensure you have:\n'
            '• Sufficient load balance (at least ₱5)\n'
            '• Active UNLI TEXT promo, OR\n'
            '• Strong network signal\n\n'
            '❌ SMS will FAIL if you have no load or weak signal',
        showBalanceCheck: true,
        canProceed: true,
      );
    }

    if (!cached.isValid) {
      return BalanceWarning(
        level: WarningLevel.unknown,
        message: '⚠️ Could not check your load balance.\n\n'
            '${cached.message}\n\n'
            'SMS may fail if you have insufficient load.',
        showBalanceCheck: true,
        canProceed: true,
      );
    }

    if (cached.hasUnliText) {
      return BalanceWarning(
        level: WarningLevel.good,
        message: '✅ UNLI TEXT promo active!\n\n'
            '📱 Your SMS alerts are FREE\n'
            'Carrier: ${cached.carrier ?? 'Unknown'}',
        showBalanceCheck: false,
        canProceed: true,
      );
    }

    if (cached.hasBalance && (cached.amount ?? 0) >= 5.0) {
      return BalanceWarning(
        level: WarningLevel.good,
        message: '✅ Sufficient load balance detected\n\n'
            '💰 Balance: ₱${cached.amount?.toStringAsFixed(2) ?? 'Unknown'}\n'
            '📱 SMS will cost ₱1.00 per message\n'
            'Carrier: ${cached.carrier ?? 'Unknown'}',
        showBalanceCheck: false,
        canProceed: true,
      );
    }

    if (cached.hasBalance && (cached.amount ?? 0) < 5.0) {
      return BalanceWarning(
        level: WarningLevel.critical,
        message: '❌ LOW LOAD BALANCE WARNING!\n\n'
            '💰 Current balance: ₱${cached.amount?.toStringAsFixed(2) ??
            'Low'}\n'
            '⚠️ You need at least ₱5 for reliable SMS delivery\n\n'
            '📱 SMS may FAIL to send!\n'
            'Carrier: ${cached.carrier ?? 'Unknown'}',
        showBalanceCheck: true,
        canProceed: false,
      );
    }

    return BalanceWarning(
      level: WarningLevel.critical,
      message: '❌ NO LOAD BALANCE DETECTED!\n\n'
          '💰 Your account appears to have no load\n'
          '📱 SMS will DEFINITELY FAIL!\n\n'
          '💡 Please load your account or activate UNLI TEXT promo\n'
          'Carrier: ${cached.carrier ?? 'Unknown'}',
      showBalanceCheck: true,
      canProceed: false,
    );
  }

  /// Get cached balance if recent
  BalanceStatus? getCachedBalance() {
    if (_lastBalance != null && _lastCheck != null) {
      final age = DateTime.now().difference(_lastCheck!);
      if (age.inMinutes < 10) { // Cache for 10 minutes
        return _lastBalance;
      }
    }
    return null;
  }

  /// Clear cache and force re-detection
  void clearCache() {
    _lastBalance = null;
    _lastCheck = null;
    _detectedCarrier = null;
    _cacheBox?.clear();
    notifyListeners();
  }

  /// Get detected carrier info
  CarrierInfo? get carrierInfo {
    if (_detectedCarrier != null) {
      return _carrierDatabase[_detectedCarrier];
    }
    return null;
  }

  /// Get all supported carriers
  List<CarrierInfo> get supportedCarriers => _carrierDatabase.values.toList();
}

/// Enhanced carrier information
class CarrierInfo {
  final String name;
  final String displayName;
  final String ussdCode;
  final String smsNumber;
  final String smsKeyword;
  final List<String> balancePatterns;
  final List<String> promoPatterns;
  final double lowBalanceThreshold;
  final List<String> networkIdentifiers;

  const CarrierInfo({
    required this.name,
    required this.displayName,
    required this.ussdCode,
    required this.smsNumber,
    required this.smsKeyword,
    required this.balancePatterns,
    required this.promoPatterns,
    required this.lowBalanceThreshold,
    required this.networkIdentifiers,
  });
}

/// Enhanced balance status with better user feedback
class BalanceStatus {
  final bool hasBalance;
  final double? amount;
  final String message;
  final bool isValid;
  final String? carrier;
  final bool hasUnliText;
  final String? carrierHelp;
  final bool showTryOtherWay;

  const BalanceStatus._({
    required this.hasBalance,
    this.amount,
    required this.message,
    required this.isValid,
    this.carrier,
    this.hasUnliText = false,
    this.carrierHelp,
    this.showTryOtherWay = false,
  });

  factory BalanceStatus.success({
    required bool hasBalance,
    double? amount,
    required String message,
    String? carrier,
    bool hasUnliText = false,
  }) {
    return BalanceStatus._(
      hasBalance: hasBalance,
      amount: amount,
      message: message,
      isValid: true,
      carrier: carrier,
      hasUnliText: hasUnliText,
    );
  }

  factory BalanceStatus.unknown({
    required String message,
    String? carrierHelp,
    bool showTryOtherWay = false,
  }) {
    return BalanceStatus._(
      hasBalance: false,
      message: message,
      isValid: false,
      carrierHelp: carrierHelp,
      showTryOtherWay: showTryOtherWay,
    );
  }

  factory BalanceStatus.error(String message, {bool showTryOtherWay = false}) {
    return BalanceStatus._(
      hasBalance: false,
      message: message,
      isValid: false,
      showTryOtherWay: showTryOtherWay,
    );
  }

  bool get canSendSMS => hasBalance || hasUnliText;

  String get userMessage {
    if (!isValid) {
      final help = carrierHelp != null ? '\n\n💡 $carrierHelp' : '';
      return message + help;
    }

    if (hasUnliText) {
      return '✅ UNLI TEXT promo active!\n📱 SMS alerts are FREE';
    } else if (hasBalance && (amount ?? 0) >= 5.0) {
      return '✅ Load balance: ₱${amount?.toStringAsFixed(
          2)}\n📱 SMS will cost ₱1.00';
    } else {
      return '❌ Insufficient load balance\n💰 Need at least ₱5.00 for SMS';
    }
  }
}

/// Balance warning for SMS integration
class BalanceWarning {
  final WarningLevel level;
  final String message;
  final bool showBalanceCheck;
  final bool canProceed;

  const BalanceWarning({
    required this.level,
    required this.message,
    required this.showBalanceCheck,
    required this.canProceed,
  });
}

enum WarningLevel {
  good, // Green - sufficient balance or UNLI TEXT
  unknown, // Yellow - cannot verify balance
  critical, // Red - no balance or very low balance
}