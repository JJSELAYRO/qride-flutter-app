import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'dart:convert';

import '../../api/social_service.dart';
import '../../api/auth_service.dart';
import '../../api/emergency_contact_service.dart';
import '../../api/scan_history_service.dart';
import '../../services/comprehensive_service.dart';
import '../../models/profile.dart';
import '../../models/trip_alert.dart';
import '../../theme/qride_theme.dart';
import '../../widgets/trip_alert_choice_dialog.dart';

class QRScanScreen extends StatefulWidget {
  final String? scanMode; // 'friend' for friend scanning, 'driver' for driver scanning, null for auto-detect

  const QRScanScreen({super.key, this.scanMode});

  @override
  State<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends State<QRScanScreen> {
  final MobileScannerController cameraController = MobileScannerController();
  bool _isProcessing = false;

  // 🔥 NEW: Track processed QR codes to prevent duplicates
  final Set<String> _processedQRCodes = <String>{};
  DateTime? _lastScanTime;
  static const Duration _scanCooldown = Duration(
      seconds: 3); // Prevent rapid duplicate scans

  /// Helper method to safely show snackbar messages after async operations
  void _showMessage(String message,
      {bool isError = false, BuildContext? contextRef}) {
    if (!mounted) return;
    final targetContext = contextRef ?? context;
    ScaffoldMessenger.of(targetContext).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error : Icons.check_circle,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? QRideColors.error : QRideColors.success,
      ),
    );
  }

  /// Helper method to safely navigate after async operations  
  void _safeNavigatorPop({BuildContext? contextRef}) {
    if (!mounted) return;
    final targetContext = contextRef ?? context;
    if (Navigator.of(targetContext).canPop()) {
      Navigator.of(targetContext).pop();
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getScreenTitle()),
        backgroundColor: QRideColors.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () => cameraController.toggleTorch(),
            icon: const Icon(Icons.flash_on),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: cameraController,
            onDetect: _onDetect,
          ),
          _buildOverlay(context),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      color: QRideColors.white,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Processing QR Code...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _getScreenTitle() {
    switch (widget.scanMode) {
      case 'friend':
        return 'Scan Friend QR Code';
      case 'driver':
        return 'Scan Driver QR Code';
      default:
        return 'QRide Scanner';
    }
  }

  Widget _buildOverlay(BuildContext context) {
    return Container(
      decoration: ShapeDecoration(
        shape: QrScannerOverlayShape(
          borderColor: QRideColors.primaryBlue,
          borderRadius: 10,
          borderLength: 30,
          borderWidth: 10,
          cutOutSize: 250,
        ),
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _getOverlayText(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  String _getOverlayText() {
    switch (widget.scanMode) {
      case 'friend':
        return 'Point camera at friend\'s QR code to send friend request';
      case 'driver':
        return 'Point camera at driver\'s QR code to start trip and send safety alerts';
      default:
        return 'Point camera at QR code\n• Driver QR = Trip Alert\n• Friend QR = Friend Request';
    }
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final barcode = barcodes.first;
    final qrData = barcode.rawValue;
    if (qrData == null) return;

    // 🔥 NEW: Prevent duplicate scans using cooldown and seen set
    final now = DateTime.now();

    if (_processedQRCodes.contains(qrData)) {
      debugPrint('⏳ QRScanScreen: Duplicate QR code scan ignored.');
      return;
    }

    if (_lastScanTime != null &&
        now.difference(_lastScanTime!) < _scanCooldown) {
      debugPrint('⏳ QRScanScreen: Scan rejected due to cooldown (${now
          .difference(_lastScanTime!)
          .inSeconds}s)');
      return;
    }

    _processedQRCodes.add(qrData);
    _lastScanTime = now;

    if (!mounted) return;

    setState(() {
      _isProcessing = true;
    });

    await _handleQRCode(qrData);
  }

  Future<void> _handleQRCode(String qrData) async {
    try {
      // Capture context reference before any async operations
      final contextRef = context;

      // Auto-detect QR type with enhanced detection
      final qrType = _detectQRType(qrData);
      debugPrint('🔧 QRScanScreen: QR type detected as: $qrType');
      debugPrint('🔧 QRScanScreen: Scan mode: ${widget.scanMode}');

      // Handle based on scan mode or auto-detection
      if (widget.scanMode == 'friend') {
        // Force friend processing when explicitly in friend mode
        debugPrint(
            '🔧 QRScanScreen: Force processing as friend QR (explicit mode)');
        await _handleFriendQR(qrData, contextRef);
      } else if (widget.scanMode == 'driver') {
        // Force driver processing when explicitly in driver mode
        debugPrint(
            '🔧 QRScanScreen: Force processing as driver QR (explicit mode)');
           await _handleDriverQR(qrData, contextRef);
      } else {
        // Auto-detect mode - prioritize driver detection
        if (qrType == 'friend') {
          debugPrint(
              '🔧 QRScanScreen: Auto-detected as friend QR, processing as friend');
          await _handleFriendQR(qrData, contextRef);
        } else {
          // Default to driver processing (covers 'driver' and 'unknown' cases)
          debugPrint(
              '🔧 QRScanScreen: Auto-detected as driver QR or unknown, processing as driver QR');
          await _handleDriverQR(qrData, contextRef);
        }
      }
    } catch (e) {
      debugPrint('❌ QRScanScreen: Error in _handleQRCode: $e');

      // Record failed scan in history
      try {
        if (mounted) {
          final scanHistoryService = Provider.of<ScanHistoryService>(
              context, listen: false);
          await scanHistoryService.recordFailedScan(
            qrData: qrData,
            errorMessage: 'Error processing QR code: $e',
          );
          debugPrint('✅ QRScanScreen: Failed scan recorded (general error)');
        }
      } catch (scanHistoryError) {
        debugPrint(
            '⚠️ QRScanScreen: Failed to record failed scan: $scanHistoryError');
      }

      if (mounted) {
        _showMessage('Error processing QR code: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  String _detectQRType(String qrData) {
    try {
      debugPrint('🔍 QRScanScreen: Detecting QR type for: ${qrData.substring(
          0, qrData.length > 100 ? 100 : qrData.length)}...');

      // PRIORITY 1: Check for QRide profile QR codes (friend QR codes)
      final profileData = Profile.parseQRData(qrData);
      if (profileData != null) {
        // Valid QRide profile QR detected
        debugPrint('✅ QRScanScreen: Detected QRide PROFILE QR code (friend)');
        debugPrint('   - Type: ${profileData['type']}');
        debugPrint('   - Name: ${profileData['name']}');
        debugPrint('   - UID: ${profileData['uid']}');
        return 'friend';
      }

      // PRIORITY 2: Try to parse as JSON for structured data
      try {
        final data = json.decode(qrData);
        if (data is Map<String, dynamic>) {
          debugPrint('🔍 QRScanScreen: JSON detected, checking fields...');

          // Check for friend/profile indicators first
          final friendIndicators = [
            'qride_profile', 'profile', 'user', 'friend',
            'firebaseUid', 'socialProfile', 'userProfile',
            'displayName', 'username'
          ];

          for (final indicator in friendIndicators) {
            if (data.containsKey(indicator) || data['type'] == indicator) {
              debugPrint(
                  '✅ QRScanScreen: Detected as FRIEND QR code (indicator: $indicator)');
              return 'friend';
            }
          }

          // Check for driver indicators
          final driverIndicators = [
            'driver', 'driverName', 'driver_name', 'driverInfo',
            'plate', 'plateNumber', 'plate_number', 'vehiclePlate',
            'permit', 'businessPermitNumber', 'permitNumber', 'business_permit',
            'mtop', 'mtopNumber', 'mtop_number', 'MTOP', 'franchise',
            'tricycle', 'vehicle', 'vehicleInfo', 'transport',
            'operator', 'operatorName', 'toda', 'association'
          ];

          for (final indicator in driverIndicators) {
            if (data.containsKey(indicator)) {
              debugPrint(
                  '✅ QRScanScreen: Detected as DRIVER QR code (indicator: $indicator)');
              return 'driver';
            }
          }

          // Check for email pattern (strong friend indicator)
          for (final value in data.values) {
            if (value is String && value.contains('@') && value.contains('.')) {
              debugPrint(
                  '✅ QRScanScreen: Detected as FRIEND QR code (email pattern)');
              return 'friend';
            }
          }
        }
      } catch (jsonError) {
        debugPrint('🔍 QRScanScreen: Not JSON format, trying text detection...');
      }

      // PRIORITY 3: Text-based detection
      final lowerQrData = qrData.toLowerCase();

      // Strong friend indicators
      final strongFriendKeywords = [
        '@gmail.com', '@yahoo.com', '@hotmail.com', '@outlook.com',
        'qride profile', 'profile:', 'friend:', 'user:', 'firebase',
        'social profile'
      ];

      for (final keyword in strongFriendKeywords) {
        if (lowerQrData.contains(keyword)) {
          debugPrint(
              '✅ QRScanScreen: Detected as FRIEND QR code (keyword: $keyword)');
          return 'friend';
        }
      }

      // Driver indicators
      final driverKeywords = [
        'driver', 'plate', 'permit', 'mtop', 'tricycle', 'vehicle',
        'business permit', 'franchise', 'operator', 'toda'
      ];

      for (final keyword in driverKeywords) {
        if (lowerQrData.contains(keyword)) {
          debugPrint(
              '✅ QRScanScreen: Detected as DRIVER QR code (keyword: $keyword)');
          return 'driver';
        }
      }

      // Pattern-based detection for Philippine plate numbers
      final platePatterns = [
        RegExp(r'[A-Z]{2,3}\s*-?\s*\d{3,4}', caseSensitive: false),
        RegExp(r'\d{3,4}\s*-?\s*[A-Z]{2,3}', caseSensitive: false),
      ];

      for (final pattern in platePatterns) {
        if (pattern.hasMatch(qrData)) {
          debugPrint(
              '✅ QRScanScreen: Detected as DRIVER QR code (plate pattern)');
          return 'driver';
        }
      }

      // Email pattern check
      final emailPattern = RegExp(
          r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b');
      if (emailPattern.hasMatch(qrData)) {
        debugPrint(
            '✅ QRScanScreen: Detected as FRIEND QR code (email pattern)');
        return 'friend';
      }

      // Default to driver if can't determine
      debugPrint(
          '⚠️ QRScanScreen: Could not determine QR type, defaulting to DRIVER');
      return 'driver';
    } catch (e) {
      debugPrint('❌ QRScanScreen: Error in QR detection: $e');
      return 'driver';
    }
  }


  ///  ENHANCED: Handle Friend QR Code with comprehensive friend system
  Future<void> _handleFriendQR(String qrData, BuildContext contextRef) async {
    if (!mounted) return;

    // Get providers before any async operations
    final socialService = Provider.of<SocialService>(contextRef, listen: false);
    final scanHistoryService = Provider.of<ScanHistoryService>(
          contextRef, listen: false);
    final authService = Provider.of<AuthService>(contextRef, listen: false);
    final currentUser = authService.currentUser;

    try {
      debugPrint('🔧 QRScanScreen: Processing friend QR code...');
      debugPrint('🔧 QRScanScreen: QR Data: ${qrData.substring(
          0, qrData.length > 100 ? 100 : qrData.length)}...');

      // Parse the QR data using Profile.parseQRData
      final parsedData = Profile.parseQRData(qrData);

      if (parsedData == null) {
        debugPrint('❌ QRScanScreen: Failed to parse friend QR data');

        // Record failed scan in history
        try {
          await scanHistoryService.recordFailedScan(
            qrData: qrData,
            errorMessage: 'Invalid QR code. Please make sure this is a QRide friend QR code.',
          );
          debugPrint('✅ QRScanScreen: Failed friend scan recorded in history');
        } catch (scanHistoryError) {
          debugPrint(
              '⚠️ QRScanScreen: Failed to record failed scan: $scanHistoryError');
        }

        _showMessage(
            'Invalid QR code. Please make sure this is a QRide friend QR code.',
            isError: true, contextRef: contextRef);
        return;
      }

      debugPrint('✅ QRScanScreen: Successfully parsed friend QR data');
      debugPrint('   - Type: ${parsedData['type']}');
      debugPrint('   - UID: ${parsedData['uid']}');
      debugPrint('   - Name: ${parsedData['name']}');
      debugPrint('   - Email: ${parsedData['email']}');

      // Validate required fields
      final targetUid = parsedData['uid'] as String?;
      final targetName = parsedData['name'] as String?;
      final targetEmail = parsedData['email'] as String?;

      if (targetUid == null || targetUid.isEmpty ||
          targetName == null || targetName.isEmpty) {
        debugPrint('❌ QRScanScreen: Missing required friend data');

        // Record failed scan in history
        try {
          await scanHistoryService.recordFailedScan(
            qrData: qrData,
            errorMessage: 'Invalid friend QR code. Missing required information.',
          );
          debugPrint(
              '✅ QRScanScreen: Failed friend scan recorded (missing data)');
        } catch (scanHistoryError) {
          debugPrint(
              '⚠️ QRScanScreen: Failed to record failed scan: $scanHistoryError');
        }

        _showMessage('Invalid friend QR code. Missing required information.',
            isError: true, contextRef: contextRef);
        return;
      }

      // Check if trying to add yourself
      if (currentUser?.firebaseUid == targetUid) {
        debugPrint('❌ QRScanScreen: User trying to add themselves');

        // Record failed scan in history
        try {
          await scanHistoryService.recordFailedScan(
            qrData: qrData,
            errorMessage: 'You cannot add yourself as a friend!',
          );
          debugPrint(
              '✅ QRScanScreen: Failed friend scan recorded (self-add attempt)');
        } catch (scanHistoryError) {
          debugPrint(
              '⚠️ QRScanScreen: Failed to record failed scan: $scanHistoryError');
        }

        _showMessage('You cannot add yourself as a friend!', isError: true,
            contextRef: contextRef);
        return;
      }

      // --- NEW: Record scan history for friend QR type ---
      try {
        await scanHistoryService.recordFriendScan(
          qrData: qrData,
          friendInfo: {
            'uid': targetUid,
            'name': targetName,
            'email': targetEmail ?? '',
            'displayName': targetName,
          },
          notes: 'Friend QR scanned via mobile scanner',
        );
        debugPrint(
            '✅ QRScanScreen: Friend scan recorded in ScanHistoryService');
      } catch (scanHistoryError) {
        debugPrint(
            '⚠️ QRScanScreen: Failed to record scan history for friend qr: $scanHistoryError');
      }
      // --- END NEW ---

      // Show confirmation dialog
      if (!mounted) return;
      bool confirmed = false;
      // BuildContext reference (already captured as contextRef)
      // Show confirmation dialog and manage async gap correctly
      confirmed = await _showFriendRequestConfirmation(
        contextRef: contextRef,
        targetName: targetName,
        targetEmail: targetEmail ?? '',
        targetUid: targetUid,
      );

      // After awaiting the dialog, re-check mounted before continuing
      if (!mounted || !confirmed) return;

      debugPrint('QRScanScreen: Friend request confirmed, sending...');

      // Send friend request using centralized method (manage gap again)
      final sendResult = await socialService.sendFriendRequestToCentralized(
        targetUserUid: targetUid,
        targetDisplayName: targetName,
        targetEmail: targetEmail ?? '',
        message: 'Hi $targetName! I scanned your QR code. Let\'s connect on QRide for safety!',
      );

      // After async, check mounted before acting on UI
      if (!mounted) return;
      if (sendResult.success) {
        // 🔥 NEW: Allow re-scanning after successful friend request
        _allowRescan(qrData);
        // Close scanner dialog if possible
        _safeNavigatorPop(contextRef: contextRef);
        // Show friend request success dialog (after another await, check mounted again)
        if (mounted) {
          await _showFriendRequestSuccessDialog(contextRef, sendResult.message);
        }
      } else {
        // 🔥 NEW: Allow re-scanning after failed friend request
        _allowRescan(qrData);
        _showMessage(sendResult.message, isError: true, contextRef: contextRef);
      }
    } catch (e) {
      debugPrint('❌ QRScanScreen: Friend QR handling error: $e');

      // Record failed scan in history
      try {
        await scanHistoryService.recordFailedScan(
          qrData: qrData,
          errorMessage: 'Failed to process friend QR code: ${e.toString()}',
        );
        debugPrint(
            '✅ QRScanScreen: Failed friend scan recorded (processing error)');
      } catch (scanHistoryError) {
        debugPrint(
            '⚠️ QRScanScreen: Failed to record failed scan: $scanHistoryError');
      }

      _showMessage(
          'Failed to process friend QR code: ${e.toString()}', isError: true,
          contextRef: contextRef);
    }
  }

  /// Show friend request confirmation dialog
  Future<bool> _showFriendRequestConfirmation({
    required BuildContext contextRef,
    required String targetName,
    required String targetEmail,
    required String targetUid,
  }) async {
    if (!mounted) return false;

    final result = await showDialog<bool>(
      context: contextRef,
      barrierDismissible: false,
      builder: (dialogContext) =>
          Dialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            elevation: 8,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header with icon and title
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: QRideColors.primaryGradient),
                      borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(
                  Icons.person_add_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'Add Friend',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: QRideColors.darkGray,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                'Do you want to send a friend request to:',
                style: TextStyle(
                  fontSize: 16,
                  color: QRideColors.mediumGray,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Friend profile card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: QRideColors.lightGray,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: QRideColors.primaryBlue.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                QRideColors.primaryBlue,
                                QRideColors.lightBlue,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              targetName
                                  .split(' ')
                                  .map((word) => word.isNotEmpty ? word[0] : '')
                                  .take(2)
                                  .join()
                                  .toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                targetName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: QRideColors.darkGray,
                                ),
                              ),
                              if (targetEmail.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  targetEmail,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: QRideColors.mediumGray,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Benefits card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: QRideColors.success.withOpacity(0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: QRideColors.success.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.security_rounded,
                                  color: QRideColors.success,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Safety Benefits',
                                style: TextStyle(
                                  color: QRideColors.success,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ...[
                            'Send real-time safety messages',
                            'Share trip alerts automatically',
                            'Chat securely within QRide',
                            'Build your safety network together'
                          ].map((benefit) =>
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 4,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: QRideColors.success,
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        benefit,
                                    style: TextStyle(
                                      color: QRideColors.success.withOpacity(
                                          0.8),
                                      fontSize: 14,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: QRideColors.mediumGray),
                        foregroundColor: QRideColors.mediumGray,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 2,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                            colors: QRideColors.primaryGradient),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: QRideColors.primaryBlue.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Send Request',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted) return false;
    return result ?? false;
  }

  /// 🔥 COMPREHENSIVE: Handle Driver QR Code with the new smart trip alert system
  Future<void> _handleDriverQR(String qrData, BuildContext contextRef) async {
    if (!mounted) return;

    // Store context references before any async operations
    final scaffoldMessengerRef = ScaffoldMessenger.of(contextRef);

    // Preload necessary providers synchronously
    final scanHistoryService = Provider.of<ScanHistoryService>(
        contextRef, listen: false);
    final comprehensiveService = Provider.of<ComprehensiveService>(
        contextRef, listen: false);
    final emergencyContactService = Provider.of<EmergencyContactService>(
        contextRef, listen: false);

    // 🔥 ULTRA-OPTIMIZED: Completely non-blocking emergency contact loading
    debugPrint(
        '🔧 QRScanScreen: Starting ultra-optimized non-blocking loading...');

    // Start background operations immediately but don't wait
    final backgroundOperations = <Future<void>>[];

    // Background operation 1: Emergency contact refresh
    backgroundOperations.add(
        emergencyContactService.refreshEmergencyContacts()
            .timeout(const Duration(seconds: 1))
            .catchError((e) {
          debugPrint('⏰ QRScanScreen: Emergency contact refresh failed: $e');
        })
    );

    // Background operation 2: Comprehensive service refresh  
    backgroundOperations.add(
        comprehensiveService.forceRefreshAllData()
            .timeout(const Duration(seconds: 1))
            .catchError((e) {
          debugPrint(
              '⏰ QRScanScreen: Comprehensive service refresh failed: $e');
        })
    );

    // Don't await - let them run in background completely
    Future.wait(backgroundOperations, eagerError: false).then((_) {
      debugPrint('✅ QRScanScreen: Background operations completed');
    }).catchError((e) {
      debugPrint('⚠️ QRScanScreen: Some background operations failed: $e');
    });

    debugPrint(
        '🔧 QRScanScreen: Starting driver QR processing with Smart Trip Alert System...');

    // Parse driver information from QR code (keep this fast and synchronous)
    String driverName = 'Unknown Driver';
    String plateNumber = 'Unknown';
    String mtopNumber = 'Unknown';
    String company = '';

    // Parse as JSON or fallback to text parsing
    try {
      final data = json.decode(qrData);
      if (data is Map<String, dynamic>) {
        debugPrint('🔧 QRScanScreen: Parsing JSON driver data...');

        if (data.containsKey('driver')) {
          final driver = data['driver'] as Map<String, dynamic>;
          driverName = driver['name'] ?? driver['fullName'] ?? 'Unknown Driver';
          plateNumber = driver['plate'] ?? driver['plateNumber'] ?? 'Unknown';
          mtopNumber =
              driver['permit'] ?? driver['businessPermitNumber'] ?? 'Unknown';
        } else {
          driverName =
              data['name'] ?? data['fullName'] ?? data['driver_name'] ??
                  'Unknown Driver';
          plateNumber =
              data['plate'] ?? data['plateNumber'] ?? data['plate_number'] ??
                  'Unknown';
          mtopNumber = data['permit'] ?? data['businessPermitNumber'] ??
              data['mtop_number'] ?? 'Unknown';
        }

        if (data.containsKey('meta')) {
          final meta = data['meta'] as Map<String, dynamic>;
          company = meta['company'] ?? '';
        }

        debugPrint(
            '🔧 QRScanScreen: Parsed driver info - Name: $driverName, Plate: $plateNumber, MTOP: $mtopNumber');
      }
    } catch (e) {
      debugPrint('🔧 QRScanScreen: JSON parsing failed, trying text parsing...');
      final lines = qrData.split('\n');
      for (String line in lines) {
        if (line.toLowerCase().contains('driver:') ||
            line.toLowerCase().contains('name:')) {
          driverName = line
              .split(':')
              .last
              .trim();
        } else if (line.toLowerCase().contains('plate')) {
          plateNumber = line
              .split(':')
              .last
              .trim();
        } else if (line.toLowerCase().contains('permit') ||
            line.toLowerCase().contains('mtop')) {
          mtopNumber = line
              .split(':')
              .last
              .trim();
        }
      }
      debugPrint(
          '🔧 QRScanScreen: Text parsing completed - Name: $driverName, Plate: $plateNumber, MTOP: $mtopNumber');
    }

    // 🔥 ULTRA-FAST: Record scan asynchronously without blocking
    final driverInfo = {
      'name': driverName,
      'driver_name': driverName,
      'plateNumber': plateNumber,
      'plate_number': plateNumber,
      'mtopNumber': mtopNumber,
      'mtop_number': mtopNumber,
      'permit': mtopNumber,
      'company': company,
      'scanTime': DateTime.now().toIso8601String(),
      'scanSource': 'mobile_qr_scanner',
      'qrData': qrData.length > 500
          ? '${qrData.substring(0, 500)}...'
          : qrData,
    };

    // 🔥 CRITICAL FIX: Only use ComprehensiveService.recordQRScanActivity()
    // It already calls scanHistoryService.recordDriverScan() internally
    // Calling both creates DUPLICATES!
    debugPrint(
        '🔧 QRScanScreen: Recording scan via ComprehensiveService only (prevents duplicates)');

    comprehensiveService.recordQRScanActivity(
      driverName: driverName,
      plateNumber: plateNumber,
      mtopNumber: mtopNumber,
      company: company,
      additionalDriverInfo: driverInfo,
    ).then((_) {
      debugPrint(
          '✅ QRScanScreen: Driver scan recorded via ComprehensiveService (includes ScanHistoryService)');
    }).catchError((recordError) {
      debugPrint(
          '⚠️ QRScanScreen: Failed to record comprehensive scan: $recordError');

      // 🔥 FALLBACK: If ComprehensiveService fails, try ScanHistoryService as backup
      scanHistoryService.recordDriverScan(
        qrData: qrData,
        driverInfo: driverInfo,
        notes: 'Driver QR scanned via mobile scanner (fallback recording)',
      ).then((_) {
        debugPrint(
            '✅ QRScanScreen: Driver scan recorded via fallback ScanHistoryService');
      }).catchError((fallbackError) {
        debugPrint(
            '❌ QRScanScreen: Both recording methods failed: ComprehensiveService: $recordError, ScanHistoryService: $fallbackError');
      });
    });

    // 🔥 INSTANT: Show dialog immediately without waiting for contact loading
    debugPrint('🔧 QRScanScreen: Showing dialog instantly without waiting...');

    // Check current emergency contact status (use what's available now)
    final currentEmergencyContactCount = emergencyContactService
        .emergencyContacts.length;
    final currentComprehensiveContactCount = comprehensiveService
        .emergencyContacts.length;

    debugPrint('🔧 QRScanScreen: Current contact status:');
    debugPrint(
        '   EmergencyContactService contacts: $currentEmergencyContactCount');
    debugPrint(
        '   ComprehensiveService contacts: $currentComprehensiveContactCount');

    // Show dialog immediately
    ComprehensiveResult? result;
    try {
      // Check mounted before showDialog
      if (!mounted) return;

      debugPrint(
          '🔧 QRScanScreen: About to show TripAlertChoiceDialog instantly...');

      // Use contextRef for showDialog as dialog context, to avoid BuildContext async gap issues
      result = await showDialog<ComprehensiveResult>(
        context: contextRef,
        barrierDismissible: false,
        builder: (dialogContext) {
          debugPrint('🔧 QRScanScreen: TripAlertChoiceDialog builder called');
          return TripAlertChoiceDialog(
            tripDetails: 'From ${company.isNotEmpty
                ? company
                : 'QR Location'} with $driverName',
            driverName: driverName,
            plateNumber: plateNumber,
            mtopNumber: mtopNumber,
          );
        },
      );

      debugPrint(
          '🔧 QRScanScreen: TripAlertChoiceDialog completed, result: ${result
              ?.success ?? false}');
    } catch (dialogError) {
      debugPrint(
          '❌ QRScanScreen: Error showing trip alert dialog: $dialogError');

      // 🔥 FALLBACK: If dialog fails, show a simple confirmation dialog
      if (mounted) {
        debugPrint('🔧 QRScanScreen: Attempting fallback dialog...');
        try {
          final fallbackResult = await showDialog<bool>(
            context: contextRef,
            builder: (context) =>
                AlertDialog(
                  title: const Text('Send Trip Alert?'),
                  content: Text(
                      'Send safety alert for trip with $driverName (Plate: $plateNumber)?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Send Alert'),
                    ),
                  ],
                ),
          );

          if (fallbackResult == true && mounted) {
            // Send basic trip alert
            final comprehensiveService = Provider.of<ComprehensiveService>(
                contextRef, listen: false);
            result = await comprehensiveService.sendTripAlertWithChoice(
              tripDetails: 'Trip with $driverName',
              driverName: driverName,
              plateNumber: plateNumber,
              mtopNumber: mtopNumber,
              method: TripAlertMethod.manualSms, // Default to manual SMS
            );
            debugPrint(
                '🔧 QRScanScreen: Fallback alert sent: ${result.success}');
          }
        } catch (fallbackError) {
          debugPrint(
              '❌ QRScanScreen: Fallback dialog also failed: $fallbackError');
        }
      }

      // Check mounted before showing error and popping
      if (mounted) {
        try {
          scaffoldMessengerRef.showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                        'Trip alert dialog error. ${(result?.success ?? false) ? "Alert sent via fallback." : "Please try again."}'),
                  ),
                ],
              ),
              backgroundColor: (result?.success ?? false)
                  ? QRideColors.success
                  : QRideColors.error,
            ),
          );
        } catch (_) {
          // Ignore any errors due to build context
        }
      }
      // Close the scanner after error if mounted
      if (mounted) {
        try {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        } catch (_) {
          // Ignore any errors due to build context
        }
      }
      return;
    }

    // Handle the dialog result
    if (!mounted) return;
    if (result != null) {
      debugPrint('🔧 QRScanScreen: Trip alert result: ${result.success ? "SUCCESS" : "FAILURE"}');
      debugPrint('🔧 QRScanScreen: Message: ${result.message}');

      // 🔥 NEW: Allow re-scanning after successful processing
      if (result.success) {
        _allowRescan(qrData);
      }

      // Show comprehensive result dialog and check mounted before and after
      if (mounted) {
        await _showSmartAlertResultDialog(
          contextRef: contextRef,
          result: result,
          driverName: driverName,
          plateNumber: plateNumber,
          mtopNumber: mtopNumber,
        );
      }
      // Check mounted before closing scanner after showing dialog
      if (mounted && Navigator.of(contextRef).canPop()) {
        Navigator.of(contextRef).pop();
      }
    } else {
      debugPrint('🔧 QRScanScreen: Trip alert was cancelled by user');
      // 🔥 NEW: Allow re-scanning after cancellation
      _allowRescan(qrData);
      // Close scanner if result is null (cancelled)
      if (mounted && Navigator.of(contextRef).canPop()) {
        Navigator.of(contextRef).pop();
      }
    }
  }



  /// 🔥 NEW: Show comprehensive smart alert result dialog
  Future<void> _showSmartAlertResultDialog({
    required BuildContext contextRef,
    required ComprehensiveResult result,
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
  }) async {
    if (!mounted) return;

    await showDialog(
      context: contextRef,
      barrierDismissible: true,
      builder: (dialogContext) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(
                  result.success ? Icons.check_circle_rounded : Icons
                      .error_rounded,
                  color: result.success ? QRideColors.success : QRideColors
                      .error,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    result.success ? 'Trip Alert Sent!' : 'Alert Issue',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Trip Summary
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Trip with $driverName',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Plate: $plateNumber • MTOP: $mtopNumber',
                          style: const TextStyle(
                              fontSize: 14, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Result Message with proper formatting
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: result.success
                          ? QRideColors.success.withOpacity(0.1)
                          : QRideColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: result.success
                            ? QRideColors.success
                            : QRideColors.error,
                      ),
                    ),
                    child: Text(
                      result.message,
                      style: TextStyle(
                        fontSize: 14,
                        color: result.success
                            ? QRideColors.success
                            : QRideColors.error,
                        height: 1.4,
                      ),
                    ),
                  ),

                  // Additional safety info for successful alerts
                  if (result.success) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: QRideColors.primaryBlue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.security,
                                  color: QRideColors.primaryBlue, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                'Safety Features Active',
                                style: TextStyle(
                                  color: QRideColors.primaryBlue,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '• Your contacts have been notified\n'
                                '• Trip monitoring is now active\n'
                                '• Emergency system is standing by\n'
                                '• Stay safe and communicate with your contacts',
                            style: TextStyle(
                              color: QRideColors.primaryBlue,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              if (!result.success)
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    // Optionally retry or go to settings
                  },
                  child: const Text('Try Again'),
                ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: QRideColors.primaryGradient),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 8),
                  ),
                  child: Text(result.success ? 'Got it!' : 'OK'),
                ),
              ),
            ],
          ),
    );
  }



  /// ENHANCED: Show friend request success dialog that displays friend name
  Future<void> _showFriendRequestSuccessDialog(BuildContext contextRef,
      String message) async {
    if (!mounted) return;

    await showDialog(
      context: contextRef,
      barrierDismissible: true,
      builder: (dialogContext) =>
          Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(
                24)),
            elevation: 8,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Success icon with animation container
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          QRideColors.success,
                          QRideColors.success.withOpacity(0.8),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: QRideColors.success.withOpacity(0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
              ),
              const SizedBox(height: 24),

              // Title
              Text(
                'Friend Request Sent!',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: QRideColors.darkGray,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Message
              Text(
                message,
                style: TextStyle(
                  fontSize: 16,
                  color: QRideColors.mediumGray,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),

              // What happens next section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      QRideColors.info.withOpacity(0.1),
                      QRideColors.info.withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: QRideColors.info.withOpacity(0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: QRideColors.info.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.timeline_rounded,
                            color: QRideColors.info,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'What happens next?',
                          style: TextStyle(
                            color: QRideColors.info,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    ...[
                      'Your friend will receive a notification',
                      'Once they accept, you can chat directly',
                      'Share trip alerts and safety messages',
                      'Build your safety network together'
                    ].map((step) =>
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                margin: const EdgeInsets.only(top: 6),
                                decoration: BoxDecoration(
                                  color: QRideColors.info,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  step,
                                  style: TextStyle(
                                    color: QRideColors.info.withOpacity(0.9),
                                    fontSize: 15,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                      ),
                    )),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Action button
              SizedBox(
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: QRideColors.primaryGradient),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: QRideColors.primaryBlue.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Great!',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  @override
  void dispose() {
    cameraController.dispose();
    _processedQRCodes.clear(); // 🔥 NEW: Clear processed QR codes on dispose
    super.dispose();
  }


  /// 🔥 NEW: Allow re-scanning the same QR code after successful processing
  void _allowRescan(String qrData) {
    _processedQRCodes.remove(qrData);
    debugPrint('🔄 QRScanScreen: Re-scan allowed for this QR code');
  }
}

// Custom overlay shape for QR scanner
class QrScannerOverlayShape extends ShapeBorder {
  const QrScannerOverlayShape({
    this.borderColor = Colors.red,
    this.borderWidth = 3.0,
    this.overlayColor = const Color.fromRGBO(0, 0, 0, 80),
    this.borderRadius = 0,
    this.borderLength = 40,
    double? cutOutSize,
  }) : cutOutSize = cutOutSize ?? 250;

  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;

  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(10);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(getOuterPath(rect), Offset.zero);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    Path getLeftTopPath(Rect rect) {
      return Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, rect.top + borderRadius)
        ..quadraticBezierTo(
            rect.left, rect.top, rect.left + borderRadius, rect.top)
        ..lineTo(rect.right, rect.top);
    }

    return getLeftTopPath(rect)
      ..lineTo(rect.right, rect.bottom)..lineTo(rect.left, rect.bottom)..lineTo(
          rect.left, rect.top);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final width = rect.width;
    final height = rect.height;
    final borderOffset = borderWidth / 2;
    final cutOutSizeCalculated = cutOutSize < width && cutOutSize < height
        ? cutOutSize
        : width * 0.85;
    final borderLengthCalculated = borderLength >
        cutOutSizeCalculated / 2 + borderOffset * 2
        ? (cutOutSizeCalculated / 2) + borderOffset * 2
        : borderLength;
    final cutOutBottomRightY = height / 2 + cutOutSizeCalculated / 2;
    final cutOutBottomRightX = width / 2 + cutOutSizeCalculated / 2;
    final cutOutTopLeftY = height / 2 - cutOutSizeCalculated / 2;
    final cutOutTopLeftX = width / 2 - cutOutSizeCalculated / 2;

    final cutOutRect = Rect.fromLTRB(
      cutOutTopLeftX,
      cutOutTopLeftY,
      cutOutBottomRightX,
      cutOutBottomRightY,
    );

    final overlayPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final path = Path.combine(
      PathOperation.difference,
      Path()
        ..addRect(rect),
      Path()
        ..addRRect(
            RRect.fromRectAndRadius(cutOutRect, Radius.circular(borderRadius)))
        ..close(),
    );

    canvas.clipPath(path);
    canvas.drawRect(rect, overlayPaint);

    // Draw border
    canvas.clipRect(rect);
    // Draw top left corner
    canvas.drawPath(
        Path()
          ..moveTo(
              cutOutTopLeftX - borderOffset,
              cutOutTopLeftY + borderLengthCalculated)
          ..lineTo(
              cutOutTopLeftX - borderOffset, cutOutTopLeftY + borderRadius)
          ..quadraticBezierTo(
              cutOutTopLeftX - borderOffset, cutOutTopLeftY - borderOffset,
              cutOutTopLeftX + borderRadius, cutOutTopLeftY - borderOffset)
          ..lineTo(
              cutOutTopLeftX + borderLengthCalculated,
              cutOutTopLeftY - borderOffset),
        borderPaint);

    // Draw top right corner
    canvas.drawPath(
        Path()
          ..moveTo(cutOutBottomRightX - borderLengthCalculated,
              cutOutTopLeftY - borderOffset)
          ..lineTo(cutOutBottomRightX - borderRadius,
              cutOutTopLeftY - borderOffset)
          ..quadraticBezierTo(cutOutBottomRightX + borderOffset,
              cutOutTopLeftY - borderOffset,
              cutOutBottomRightX + borderOffset,
              cutOutTopLeftY + borderRadius)
          ..lineTo(cutOutBottomRightX + borderOffset,
              cutOutTopLeftY + borderLengthCalculated),
        borderPaint);

    // Draw bottom right corner
    canvas.drawPath(
        Path()
          ..moveTo(cutOutBottomRightX + borderOffset,
              cutOutBottomRightY - borderLengthCalculated)
          ..lineTo(cutOutBottomRightX + borderOffset,
              cutOutBottomRightY - borderRadius)
          ..quadraticBezierTo(cutOutBottomRightX + borderOffset,
              cutOutBottomRightY + borderOffset,
              cutOutBottomRightX - borderRadius,
              cutOutBottomRightY + borderOffset)
          ..lineTo(cutOutBottomRightX - borderLengthCalculated,
              cutOutBottomRightY + borderOffset),
        borderPaint);

    // Draw bottom left corner
    canvas.drawPath(
        Path()
          ..moveTo(cutOutTopLeftX + borderLengthCalculated,
              cutOutBottomRightY + borderOffset)
          ..lineTo(cutOutTopLeftX + borderRadius,
              cutOutBottomRightY + borderOffset)
          ..quadraticBezierTo(cutOutTopLeftX - borderOffset,
              cutOutBottomRightY + borderOffset,
              cutOutTopLeftX - borderOffset,
              cutOutBottomRightY - borderRadius)
          ..lineTo(cutOutTopLeftX - borderOffset,
              cutOutBottomRightY - borderLengthCalculated),
        borderPaint);
  }

  @override
  ShapeBorder scale(double t) {
    return QrScannerOverlayShape(
      borderColor: borderColor,
      borderWidth: borderWidth,
      overlayColor: overlayColor,
    );
  }
}