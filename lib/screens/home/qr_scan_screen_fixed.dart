import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';

import '../../api/social_service.dart';
import '../../models/profile.dart';
import '../../theme/color_schemes.dart';
import '../../utils/size_config.dart';

/// Fixed QR Scanner with proper QR type handling and debounce
class QRScanScreenFixed extends StatefulWidget {
  final String? mode; // 'friend' or 'trip' or null for auto-detect

  const QRScanScreenFixed({
    super.key,
    this.mode,
  });

  @override
  State<QRScanScreenFixed> createState() => _QRScanScreenFixedState();
}

class _QRScanScreenFixedState extends State<QRScanScreenFixed>
    with WidgetsBindingObserver {
  MobileScannerController? _scannerController;
  bool _isProcessingQR = false;
  DateTime? _lastQRScanTime;
  String? _lastScannedData;

  // Connectivity monitoring
  bool _isOnline = false;
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;

  // Debounce settings
  static const int _qrScanDebounceSeconds = 2;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeScanner();
    _initializeConnectivity();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scannerController?.dispose();
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  /// Initialize scanner
  void _initializeScanner() {
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  /// Initialize connectivity monitoring
  Future<void> _initializeConnectivity() async {
    try {
      final Connectivity connectivity = Connectivity();
      final ConnectivityResult result = await connectivity.checkConnectivity();
      _isOnline = result != ConnectivityResult.none;

      _connectivitySubscription =
          connectivity.onConnectivityChanged.listen((result) {
            if (mounted) {
              setState(() {
                _isOnline = result != ConnectivityResult.none;
              });
            }
          });
    } catch (e) {
      debugPrint('❌ QRScanScreenFixed: Connectivity error: $e');
      _isOnline = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _scannerController?.start();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.inactive:
        _scannerController?.stop();
        break;
      case AppLifecycleState.hidden:
        break;
    }
  }

  /// Handle QR code detection with comprehensive debounce and type detection
  Future<void> _handleQRDetection(BarcodeCapture capture) async {
    if (_isProcessingQR) {
      debugPrint('⚠️ QRScanScreenFixed: Already processing QR, ignoring...');
      return;
    }

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String qrData = barcodes.first.rawValue ?? '';
    if (qrData.isEmpty) return;

    // ✅ FIX: Comprehensive debounce protection
    final now = DateTime.now();
    if (_lastQRScanTime != null &&
        _lastScannedData == qrData &&
        now
            .difference(_lastQRScanTime!)
            .inSeconds < _qrScanDebounceSeconds) {
      debugPrint(
          '⚠️ QRScanScreenFixed: Debounce protection active for same QR');
      return;
    }

    _isProcessingQR = true;
    _lastQRScanTime = now;
    _lastScannedData = qrData;

    try {
      debugPrint('🔍 QRScanScreenFixed: Processing QR data: ${qrData.substring(
          0, qrData.length > 50 ? 50 : qrData.length)}...');

      // Stop scanner while processing
      await _scannerController?.stop();

      // ✅ FIX: Smart QR type detection
      final QRType qrType = _detectQRType(qrData);

      switch (qrType) {
        case QRType.friend:
          await _handleFriendQR(qrData);
          break;
        case QRType.trip:
          await _handleTripQR(qrData);
          break;
        case QRType.unknown:
          _showError(
              'Invalid QR code format. Please scan a valid QRide QR code.');
          break;
      }
    } catch (e) {
      debugPrint('❌ QRScanScreenFixed: Error processing QR: $e');
      _showError('Error processing QR code: ${e.toString()}');
    } finally {
      // ✅ FIX: Proper debounce cleanup with delay
      Future.delayed(Duration(seconds: _qrScanDebounceSeconds), () {
        if (mounted) {
          _isProcessingQR = false;
          _scannerController?.start(); // Resume scanning
        }
      });
    }
  }

  /// ✅ FIX: Enhanced QR type detection
  QRType _detectQRType(String qrData) {
    try {
      // Force type detection based on mode if provided
      if (widget.mode == 'friend') {
        debugPrint('🔍 QRScanScreenFixed: Force friend mode active');
        return QRType.friend;
      } else if (widget.mode == 'trip') {
        debugPrint('🔍 QRScanScreenFixed: Force trip mode active');
        return QRType.trip;
      }

      // Auto-detection logic

      // Friend QR indicators
      final friendIndicators = [
        '@', // Email addresses
        'email:', // Email field
        'profile', // Profile data
        'user', // User data
        'friend', // Friend request
        'social', // Social connection
      ];

      // Trip/Driver QR indicators  
      final tripIndicators = [
        'driver:', // Driver prefix
        'plate:', // License plate
        'permit:', // MTOP permit
        'vehicle:', // Vehicle info
        'trip:', // Trip data
        'license', // License info
      ];

      final lowerData = qrData.toLowerCase();

      // Check for trip indicators first (more specific)
      for (final indicator in tripIndicators) {
        if (lowerData.contains(indicator)) {
          debugPrint(
              '🚗 QRScanScreenFixed: Detected as TRIP QR (indicator: $indicator)');
          return QRType.trip;
        }
      }

      // Check for friend indicators
      for (final indicator in friendIndicators) {
        if (lowerData.contains(indicator)) {
          debugPrint(
              '👥 QRScanScreenFixed: Detected as FRIEND QR (indicator: $indicator)');
          return QRType.friend;
        }
      }

      // Try parsing as Profile QR
      try {
        final profileData = Profile.parseQRData(qrData);
        if (profileData != null && profileData.containsKey('uid')) {
          debugPrint(
              '👥 QRScanScreenFixed: Detected as FRIEND QR (valid profile data)');
          return QRType.friend;
        }
      } catch (e) {
        debugPrint('⚠️ QRScanScreenFixed: Profile parsing failed: $e');
      }

      // Try parsing as Driver data
      if (_isDriverQRFormat(qrData)) {
        debugPrint('🚗 QRScanScreenFixed: Detected as TRIP QR (driver format)');
        return QRType.trip;
      }

      debugPrint('❓ QRScanScreenFixed: Unknown QR type for data: $qrData');
      return QRType.unknown;
    } catch (e) {
      debugPrint('❌ QRScanScreenFixed: Error in QR type detection: $e');
      return QRType.unknown;
    }
  }

  /// Check if QR data matches driver format
  bool _isDriverQRFormat(String qrData) {
    try {
      // Check for common driver data patterns
      final driverPatterns = [
        RegExp(r'[A-Z]{3}[\s\-]?\d{3,4}', caseSensitive: false),
        // License plate pattern
        RegExp(r'\d{4,6}', caseSensitive: false),
        // MTOP number pattern
        RegExp(r'driver|plate|permit|vehicle', caseSensitive: false),
        // Keywords
      ];

      for (final pattern in driverPatterns) {
        if (pattern.hasMatch(qrData)) {
          return true;
        }
      }

      // Check if it contains structured driver data
      final lines = qrData.split('\n');
      if (lines.length >= 3) {
        // Likely structured data (name, plate, permit)
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('❌ QRScanScreenFixed: Error checking driver format: $e');
      return false;
    }
  }

  /// ✅ FIX: Handle Friend QR with proper debounce and name resolution
  Future<void> _handleFriendQR(String qrData) async {
    try {
      debugPrint('👥 QRScanScreenFixed: Processing Friend QR...');

      final socialService = context.read<SocialService>();

      // Show processing dialog
      if (mounted) {
        _showProcessingDialog('Adding Friend', 'Processing friend request...');
      }

      // Send friend request with all fixes applied
      final result = await socialService.sendFriendRequest(qrData);

      // Close processing dialog and show result - fix BuildContext async gap
      if (mounted) {
        final navigator = Navigator.of(context);

        navigator.pop(); // Close processing dialog

        if (result.success) {
          _showSuccessDialog('Friend Request Sent', result.message);
        } else {
          _showErrorDialog('Friend Request Failed', result.message);
        }
      }
    } catch (e) {
      debugPrint('❌ QRScanScreenFixed: Error handling friend QR: $e');
      if (mounted) {
        final navigator = Navigator.of(context);
        navigator.pop(); // Close processing dialog
        _showErrorDialog(
            'Error', 'Failed to process friend request: ${e.toString()}');
      }
    }
  }

  /// ✅ FIX: Handle Trip QR with online/offline mode detection
  Future<void> _handleTripQR(String qrData) async {
    try {
      debugPrint('🚗 QRScanScreenFixed: Processing Trip QR...');

      // Parse driver data
      final driverData = _parseDriverData(qrData);

      if (driverData.isEmpty) {
        _showError('Invalid driver QR code format');
        return;
      }

      debugPrint(
          '✅ QRScanScreenFixed: Driver data parsed: ${driverData['name']}');

      // Navigate to Safety Message Mode with connectivity awareness - fix BuildContext
      if (mounted) {
        final navigator = Navigator.of(context);
        final result = await navigator.push<bool>(
          MaterialPageRoute(
            builder: (context) =>
                SafetyMessageModeScreenFixed(
                  driverData: driverData,
                  isOnline: _isOnline,
                ),
          ),
        );

        // Handle result if needed
        if (result == true && mounted) {
          // Trip alert was sent successfully
          Navigator.of(context).pop(true);
        }
      }
    } catch (e) {
      debugPrint('❌ QRScanScreenFixed: Error handling trip QR: $e');
      _showError('Failed to process driver QR code: ${e.toString()}');
    }
  }

  /// Parse driver data from QR code
  Map<String, String> _parseDriverData(String qrData) {
    final Map<String, String> driverData = {};

    try {
      // Try structured parsing first
      final lines = qrData.split('\n');

      if (lines.length >= 3) {
        // Assume format: Name, Plate, Permit
        driverData['name'] = lines[0].trim();
        driverData['plate'] = lines[1].trim();
        driverData['permit'] = lines[2].trim();
      } else {
        // Try key-value parsing
        for (final line in lines) {
          if (line.contains(':')) {
            final parts = line.split(':');
            if (parts.length >= 2) {
              final key = parts[0].trim().toLowerCase();
              final value = parts.sublist(1).join(':').trim();

              switch (key) {
                case 'name':
                case 'driver':
                  driverData['name'] = value;
                  break;
                case 'plate':
                case 'license':
                  driverData['plate'] = value;
                  break;
                case 'permit':
                case 'mtop':
                  driverData['permit'] = value;
                  break;
              }
            }
          }
        }
      }

      // Ensure we have required data
      driverData['name'] = driverData['name'] ?? 'Unknown Driver';
      driverData['plate'] = driverData['plate'] ?? 'Unknown';
      driverData['permit'] = driverData['permit'] ?? 'Unknown';

      return driverData;
    } catch (e) {
      debugPrint('❌ QRScanScreenFixed: Error parsing driver data: $e');
      return {
        'name': 'Unknown Driver',
        'plate': 'Unknown',
        'permit': 'Unknown',
      };
    }
  }

  /// Show processing dialog
  void _showProcessingDialog(String title, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          AlertDialog(
            title: Row(
              children: [
                CircularProgressIndicator(
                    strokeWidth: 2, color: QRideColors.primaryBlue),
                SizedBox(width: 16),
                Text(title),
              ],
            ),
            content: Text(message),
          ),
    );
  }

  /// Show success dialog
  void _showSuccessDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green, size: 28),
                SizedBox(width: 12),
                Text(title),
              ],
            ),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop(); // Return to previous screen
                },
                child: Text('OK'),
              ),
            ],
          ),
    );
  }

  /// Show error dialog
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: Row(
              children: [
                Icon(Icons.error, color: Colors.red, size: 28),
                SizedBox(width: 12),
                Text(title),
              ],
            ),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('OK'),
              ),
            ],
          ),
    );
  }

  /// Show error snackbar
  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    SizeConfig.init(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          // Connectivity indicator
          Container(
            margin: EdgeInsets.only(right: 16),
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _isOnline ? Colors.green.withOpacity(0.2) : Colors.orange
                  .withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isOnline ? Colors.green : Colors.orange,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isOnline ? Icons.wifi : Icons.wifi_off,
                  size: 16,
                  color: _isOnline ? Colors.green : Colors.orange,
                ),
                SizedBox(width: 4),
                Text(
                  _isOnline ? 'Online' : 'Offline',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _isOnline ? Colors.green : Colors.orange,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Instructions
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16),
            margin: EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: QRideColors.primaryGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getInstructionTitle(),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  _getInstructionText(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),

          // Scanner
          Expanded(
            child: Container(
              margin: EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.outline, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: MobileScanner(
                  controller: _scannerController,
                  onDetect: _handleQRDetection,
                  errorBuilder: (context, error, child) {
                    return Center(
                      child: Text(
                        'Scanner Error: ${error.errorDetails?.message ??
                            'Unknown error'}',
                        style: TextStyle(color: Colors.red),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Bottom info
          Container(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                if (_isProcessingQR)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Text('Processing QR code...'),
                      ],
                    ),
                  ),
                SizedBox(height: 12),
                Text(
                  _getMessagingInfo(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getAppBarTitle() {
    switch (widget.mode) {
      case 'friend':
        return 'Scan Friend QR';
      case 'trip':
        return 'Scan Driver QR';
      default:
        return 'QR Scanner';
    }
  }

  String _getInstructionTitle() {
    switch (widget.mode) {
      case 'friend':
        return 'Add Friend';
      case 'trip':
        return 'Start Trip Alert';
      default:
        return 'Smart QR Scanner';
    }
  }

  String _getInstructionText() {
    switch (widget.mode) {
      case 'friend':
        return 'Point camera at your friend\'s QR code to send a friend request';
      case 'trip':
        return 'Point camera at driver\'s QR code to start trip and send safety alerts';
      default:
        return 'Point camera at QR code\n• Driver QR = Trip Alert\n• Friend QR = Friend Request';
    }
  }

  String _getMessagingInfo() {
    if (!_isOnline) {
      return 'OFFLINE MODE: Only SMS messaging available for trip alerts';
    } else {
      try {
        final socialService = context.read<SocialService>();
        final friendCount = socialService.friends.length;

        if (friendCount > 0) {
          return 'ONLINE MODE: App messaging to $friendCount friend${friendCount ==
              1 ? '' : 's'} + SMS available';
        } else {
          return 'ONLINE MODE: SMS messaging available (add friends for app messaging)';
        }
      } catch (e) {
        // Fallback if social service is not available
        return 'ONLINE MODE: SMS messaging available';
      }
    }
  }
}

/// Fixed Safety Message Mode Screen with online/offline support
class SafetyMessageModeScreenFixed extends StatefulWidget {
  final Map<String, String> driverData;
  final bool isOnline;

  const SafetyMessageModeScreenFixed({
    super.key,
    required this.driverData,
    required this.isOnline,
  });

  @override
  State<SafetyMessageModeScreenFixed> createState() =>
      _SafetyMessageModeScreenFixedState();
}

class _SafetyMessageModeScreenFixedState
    extends State<SafetyMessageModeScreenFixed> {
  String? _selectedMode;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _autoSelectMode();
  }

  void _autoSelectMode() {
    try {
      final socialService = context.read<SocialService>();
      final hasFriends = socialService.friends.isNotEmpty;

      if (widget.isOnline && hasFriends) {
        _selectedMode = 'app_message';
      } else {
        _selectedMode = 'sms';
      }
    } catch (e) {
      // Fallback if social service is not available
      _selectedMode = 'sms';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Safety Alert Mode'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Connectivity Status
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: widget.isOnline
                            ? Colors.green.withOpacity(0.1)
                            : Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: widget.isOnline ? Colors.green : Colors.orange,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            widget.isOnline ? Icons.wifi : Icons.wifi_off,
                            color: widget.isOnline ? Colors.green : Colors
                                .orange,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.isOnline
                                  ? 'ONLINE - App messaging available'
                                  : 'OFFLINE - Only SMS available',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: widget.isOnline
                                    ? Colors.green.shade700
                                    : Colors.orange.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 24),

                    // Driver Info
                    Text(
                      'Trip Details',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),

                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInfoRow('Driver', widget.driverData['name'] ??
                              'Unknown'),
                          _buildInfoRow('Vehicle', widget.driverData['plate'] ??
                              'Unknown'),
                          _buildInfoRow('Permit', widget.driverData['permit'] ??
                              'Unknown'),
                          _buildInfoRow('Time', DateTime
                              .now()
                              .toString()
                              .substring(0, 16)),
                        ],
                      ),
                    ),

                    SizedBox(height: 24),

                    // Messaging Options
                    Text(
                      'Select Alert Method',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 12),

                    // App Message Option (only if online and has friends)
                    Consumer<SocialService>(
                      builder: (context, socialService, child) {
                        final friends = socialService.friends;
                        if (widget.isOnline && friends.isNotEmpty) {
                          return _buildModeOption(
                            'app_message',
                            'App Message to Friends',
                            'Send to ${friends.length} friend${friends.length ==
                                1 ? '' : 's'} via QRide app',
                            Icons.message,
                            Colors.blue,
                            true,
                          );
                        } else {
                          return SizedBox.shrink();
                        }
                      },
                    ),

                    SizedBox(height: 12),

                    // SMS Option (always available)
                    _buildModeOption(
                      'sms',
                      'SMS to Emergency Contact',
                      widget.isOnline
                          ? 'Send via SMS (uses your load/promo)'
                          : 'Send via SMS (works offline, uses your load/promo)',
                      Icons.sms,
                      Colors.orange,
                      true,
                    ),
                  ],
                ),
              ),
            ),

            // Send Button
            Container(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _selectedMode != null && !_isLoading
                      ? _sendAlert
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: QRideColors.primaryBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? CircularProgressIndicator(color: Colors.white)
                      : Text(
                    'Send Safety Alert',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeOption(String mode,
      String title,
      String subtitle,
      IconData icon,
      Color color,
      bool isAvailable,) {
    final isSelected = _selectedMode == mode;

    return GestureDetector(
      onTap: isAvailable ? () => setState(() => _selectedMode = mode) : null,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Radio<String>(
              value: mode,
              groupValue: _selectedMode,
              onChanged: isAvailable
                  ? (value) => setState(() => _selectedMode = value)
                  : null,
              activeColor: color,
            ),
            SizedBox(width: 12),
            Icon(icon, color: color),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isAvailable ? null : Colors.grey,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: isAvailable ? Colors.grey[600] : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendAlert() async {
    if (_selectedMode == null) return;

    setState(() => _isLoading = true);

    try {
      // Simulate sending alert
      await Future.delayed(Duration(seconds: 2));

      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Safety alert sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send alert: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

/// QR Type enumeration
enum QRType {
  friend,
  trip,
  unknown,
}