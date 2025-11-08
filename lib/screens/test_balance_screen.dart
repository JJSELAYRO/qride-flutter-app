import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api/balance_detection_service.dart';
import '../api/sms_service.dart';
import '../api/social_service.dart'; // Add SocialService import
import '../config/emergency_config.dart';
import '../widgets/balance_warning_dialog.dart';

/// Test Balance Detection Screen
/// 
/// Demonstrates balance detection functionality for all supported carriers
/// Shows balance warnings and "Try Other Way" functionality
class TestBalanceScreen extends StatefulWidget {
  const TestBalanceScreen({super.key});

  @override
  State<TestBalanceScreen> createState() => _TestBalanceScreenState();
}

class _TestBalanceScreenState extends State<TestBalanceScreen> {
  String? _detectedCarrier;
  BalanceStatus? _lastBalanceCheck;
  bool _isChecking = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Balance Detection Test'),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: _clearCache,
            tooltip: 'Clear Cache',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            _buildCarrierDetectionSection(),
            const SizedBox(height: 16),
            _buildBalanceCheckSection(),
            const SizedBox(height: 16),
            _buildSupportedCarriersSection(),
            const SizedBox(height: 16),
            _buildTestSMSWarningSection(),
            const SizedBox(height: 16),
            _buildTestNewMessageFormatSection(),
            const SizedBox(height: 16),
            _buildTestActionsSection(),
            const SizedBox(height: 16),
            _buildSocialServiceDebugSection(),
            const SizedBox(height: 16),
            _buildTripAlertFriendSelectionSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade400, Colors.blue.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cell_tower, color: Colors.white, size: 28),
              SizedBox(width: 12),
              Text(
                'Balance Detection Test',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Test balance detection for Philippine carriers:\nGlobe, Smart, TNT, DITO, Sun Cellular',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          if (_detectedCarrier != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Detected: $_detectedCarrier',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCarrierDetectionSection() {
    return Consumer<BalanceDetectionService>(
      builder: (context, balanceService, _) {
        final carrierInfo = balanceService.carrierInfo;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.network_cell, color: Colors.blue),
                    SizedBox(width: 8),
                    Text(
                      'Carrier Detection',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (carrierInfo != null) ...[
                  _buildCarrierInfoCard(carrierInfo),
                ] else
                  ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.withOpacity(
                            0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.warning, color: Colors.orange),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No carrier detected. This is normal on newer Android versions due to security restrictions.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _detectCarrier,
                  icon: const Icon(Icons.search),
                  label: const Text('Detect Carrier'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCarrierInfoCard(CarrierInfo carrierInfo) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green),
              const SizedBox(width: 8),
              Text(
                carrierInfo.displayName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildCarrierDetail(
                  'USSD Balance',
                  carrierInfo.ussdCode,
                  Icons.phone,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildCarrierDetail(
                  'SMS Balance',
                  '${carrierInfo.smsKeyword} to ${carrierInfo.smsNumber}',
                  Icons.sms,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCarrierDetail(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.grey.shade600, size: 20),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCheckSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.account_balance_wallet, color: Colors.green),
                SizedBox(width: 8),
                Text(
                  'Balance Check',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (_lastBalanceCheck != null) ...[
              _buildBalanceResult(_lastBalanceCheck!),
              const SizedBox(height: 16),
            ],

            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isChecking ? null : _checkBalance,
                    icon: _isChecking
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.refresh),
                    label: Text(_isChecking ? 'Checking...' : 'Check Balance'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _testWarning,
                    icon: const Icon(Icons.warning),
                    label: const Text('Test Warning'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceResult(BalanceStatus balanceStatus) {
    Color color;
    IconData icon;

    if (balanceStatus.isValid && balanceStatus.canSendSMS) {
      color = Colors.green;
      icon = Icons.check_circle;
    } else if (balanceStatus.isValid) {
      color = Colors.orange;
      icon = Icons.warning;
    } else {
      color = Colors.red;
      icon = Icons.error;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(
                'Balance Check Result',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(balanceStatus.userMessage),
          if (balanceStatus.amount != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.account_balance_wallet, size: 16),
                const SizedBox(width: 4),
                Text(
                  'Amount: ₱${balanceStatus.amount!.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSupportedCarriersSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.support, color: Colors.purple),
                SizedBox(width: 8),
                Text(
                  'Supported Carriers',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Consumer<BalanceDetectionService>(
              builder: (context, balanceService, _) {
                return Column(
                  children: balanceService.supportedCarriers
                      .map((carrier) => _buildSupportedCarrierTile(carrier))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupportedCarrierTile(CarrierInfo carrier) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.cell_tower, color: Colors.blue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  carrier.displayName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Balance: ${carrier.ussdCode} • SMS: ${carrier
                      .smsKeyword} to ${carrier.smsNumber}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestSMSWarningSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.sms, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  'SMS Warning Test',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Test the balance warning system that appears before sending SMS alerts.',
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _testSMSWarning,
              icon: const Icon(Icons.warning),
              label: const Text('Test SMS Warning'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestNewMessageFormatSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.sms, color: Colors.teal),
                SizedBox(width: 8),
                Text(
                  'Test New SMS Message Format',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Send a sample SMS using the new shortened safety message format. This does NOT actually send a real SMS, but shows the message for verification.',
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _testNewMessageFormat,
              icon: const Icon(Icons.send),
              label: const Text('Show New SMS Format'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestActionsSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.science, color: Colors.red),
                SizedBox(width: 8),
                Text(
                  'Test Actions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _testLowBalance,
                  icon: const Icon(Icons.battery_1_bar),
                  label: const Text('Test Low Balance'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _testUnliText,
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Test UNLI TEXT'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _testTryOtherWay,
                  icon: const Icon(Icons.alt_route),
                  label: const Text('Try Other Way'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _detectCarrier() async {
    final balanceService = Provider.of<BalanceDetectionService>(
        context, listen: false);
    final carrier = await balanceService.detectCarrier();

    if (mounted) {
      setState(() {
        _detectedCarrier = carrier;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            carrier != null
                ? 'Detected carrier: $carrier'
                : 'No carrier detected (normal on newer Android)',
          ),
          backgroundColor: carrier != null ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  Future<void> _checkBalance() async {
    setState(() {
      _isChecking = true;
    });

    final result = await _loadBalance();

    if (!mounted) return; // Check mounted after async operation

    setState(() {
      _isChecking = false;
    });

    if (result) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Balance loaded successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to load balance'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _testWarning() async {
    final smsService = Provider.of<SMSService>(context, listen: false);
    final warning = await smsService.getBalanceWarning();

    if (!mounted) return; // Check mounted after async operation

    showDialog(
      context: context,
      builder: (context) =>
          BalanceWarningDialog(
            warning: warning,
            onTryOtherWay: () => _testTryOtherWay(),
            onProceedAnyway: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Would proceed with SMS sending'),
                  backgroundColor: Colors.green,
                ),
              );
            },
          ),
    );
  }

  Future<void> _testSMSWarning() async {
    final testContacts = EmergencyConfig.getTestEmergencyContacts();
    final testRideData = {
      'driverName': 'Juan Dela Cruz',
      'plateNumber': 'ABC-1234',
      'mtopNumber': 'MTOP-001',
      'location': 'Cebu City',
      'rideTime': DateTime.now().toIso8601String(),
    };

    final smsService = Provider.of<SMSService>(context, listen: false);
    final result = await smsService.sendSafetyMessage(
      emergencyContacts: testContacts,
      driverName: testRideData['driverName']!,
      plateNumber: testRideData['plateNumber']!,
      mtopNumber: testRideData['mtopNumber']!,
      location: testRideData['location']!,
      rideTime: DateTime.parse(testRideData['rideTime']!),
      passengerName: 'Test User', // Add passenger name for test
    );

    if (!mounted) return; // Check mounted after async operation

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.success ? Colors.green : Colors.red,
      ),
    );
  }

  void _testLowBalance() {
    final warning = BalanceWarning(
      level: WarningLevel.critical,
      message: '❌ LOW LOAD BALANCE WARNING!\n\n'
          '💰 Current balance: ₱2.50\n'
          '⚠️ You need at least ₱5 for reliable SMS delivery\n\n'
          '📱 SMS may FAIL to send!\n'
          'Carrier: Globe Telecom',
      showBalanceCheck: true,
      canProceed: false,
    );

    showDialog(
      context: context,
      builder: (context) =>
          BalanceWarningDialog(
            warning: warning,
            onTryOtherWay: _testTryOtherWay,
          ),
    );
  }

  void _testUnliText() {
    final warning = BalanceWarning(
      level: WarningLevel.good,
      message: '✅ UNLI TEXT promo active!\n\n'
          '📱 Your SMS alerts are FREE\n'
          'Carrier: Smart Communications',
      showBalanceCheck: false,
      canProceed: true,
    );

    showDialog(
      context: context,
      builder: (context) =>
          BalanceWarningDialog(
            warning: warning,
            onProceedAnyway: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('SMS sent successfully with UNLI TEXT!'),
                  backgroundColor: Colors.green,
                ),
              );
            },
          ),
    );
  }

  void _testTryOtherWay() {
    final testContacts = EmergencyConfig.getTestEmergencyContacts();
    final testRideData = {
      'driverName': 'Juan Dela Cruz',
      'plateNumber': 'ABC-1234',
      'mtopNumber': 'MTOP-001',
      'location': 'Cebu City',
      'rideTime': DateTime.now().toIso8601String(),
    };

    showDialog(
      context: context,
      builder: (context) =>
          TryOtherWayDialog(
            emergencyContacts: testContacts,
            rideData: testRideData,
          ),
    );
  }

  void _testNewMessageFormat() async {
    try {
      final smsService = Provider.of<SMSService>(context, listen: false);

      await smsService.initialize();

      final shortMessage = _generateTestShortSMSMessage(
        driverName: 'Juan Dela Cruz',
        plateNumber: 'ABC-1234',
        mtopNumber: 'MTOP-001',
        passengerName: 'Maria Santos',
      );

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) =>
            AlertDialog(
              title: const Text('New QRide SMS Format'),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'This is the new shortened SMS format that will be sent:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: SelectableText(
                        shortMessage,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Message length: ${shortMessage.length} characters',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                  children: [
                    Icon(
                      shortMessage.length <= 160
                          ? Icons.check_circle
                          : Icons.warning,
                      color: shortMessage.length <= 160
                          ? Colors.green
                          : Colors.orange,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      shortMessage.length <= 160
                          ? 'Single SMS (under 160 chars)'
                          : 'Long SMS (${((shortMessage.length / 160)
                          .ceil())} parts)',
                      style: TextStyle(
                        color: shortMessage.length <= 160
                            ? Colors.green
                            : Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Test Real SMS Send'),
              onPressed: () {
                if (mounted) {
                  Navigator.of(context).pop();
                }
                _testRealSMSSend();
              },
            ),
            TextButton(
              child: const Text('Close'),
              onPressed: () {
                if (mounted) Navigator.of(context).pop();
              },
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error testing message format: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Generate test message using the same format as the SMS service
  String _generateTestShortSMSMessage({
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
    String? passengerName,
  }) {
    final formattedTime = _formatTime(DateTime.now());
    final formattedDate = _formatDate(DateTime.now());
    final passenger = passengerName ?? "Passenger";

    return 'Passenger $passenger ride on $formattedDate $formattedTime driver $driverName plate# $plateNumber businesspermit# $mtopNumber this message is from qride message alert THANK YOU';
  }

  /// Format time for test messages (same as SMS service)
  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$displayHour:$minute $period';
  }

  /// Format date for test messages (same as SMS service)
  String _formatDate(DateTime dateTime) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dateTime.month - 1]} ${dateTime.day}, ${dateTime.year}';
  }

  void _testRealSMSSend() async {
    // Capture context-dependent variables before the async gap
    final dialogContext = context; // Store context before async operation
    final smsService = Provider.of<SMSService>(dialogContext, listen: false);

    final result = await smsService.sendSafetyMessage(
      emergencyContacts: ['09123456789'],
      // Test number - replace with real if needed
      driverName: 'Juan Dela Cruz',
      plateNumber: 'ABC-1234',
      mtopNumber: 'MTOP-001',
      location: 'Cebu City',
      rideTime: DateTime.now(),
      passengerName: 'Test User', // Add passenger name for test
    );

    if (!mounted) return; // Check mounted after async operation

    if (mounted) {
      showDialog(
        context: context,
        builder: (alertContext) =>
            AlertDialog(
              title: Text(
                  result.success ? 'SMS Test Result' : 'SMS Test Failed'),
              content: SingleChildScrollView(
                child: Text(result.message),
              ),
              actions: [
                TextButton(
                  child: const Text('OK'),
                  onPressed: () => Navigator.of(alertContext).pop(),
                ),
              ],
            ),
      );
    }
  }

  void _clearCache() {
    final balanceService = Provider.of<BalanceDetectionService>(
        context, listen: false);
    balanceService.clearCache();

    setState(() {
      _lastBalanceCheck = null;
      _detectedCarrier = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cache cleared. Carrier detection reset.'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  Future<bool> _loadBalance() async {
    try {
      final balanceService = Provider.of<BalanceDetectionService>(
          context, listen: false);
      final balanceStatus = await balanceService.checkLoadBalance();
      if (mounted) {
        setState(() {
          _lastBalanceCheck = balanceStatus;
        });
      }
      return balanceStatus.isValid;
    } catch (e) {
      return false;
    }
  }

  /// Social Service Debug Section with comprehensive friend request refresh
  Widget _buildSocialServiceDebugSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.sync, color: Colors.indigo),
                SizedBox(width: 8),
                Text(
                  'Social Service Debug',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Manually trigger a comprehensive friend request refresh to debug sync issues between users.',
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.sync_problem),
              label: const Text('Force Complete Friend Request Refresh'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
              ),
              onPressed: _triggerComprehensiveFriendRequestRefresh,
            ),
          ],
        ),
      ),
    );
  }

  /// Handler for Social Service debug button
  Future<void> _triggerComprehensiveFriendRequestRefresh() async {
    try {
      // Show loading indicator
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                ),
                SizedBox(width: 12),
                Text('Refreshing friend requests...'),
              ],
            ),
            backgroundColor: Colors.indigo,
            duration: Duration(seconds: 2),
          ),
        );
      }

      final socialService = Provider.of<SocialService>(
        context,
        listen: false,
      );

      await socialService.forceCompleteRefresh();

      if (!mounted) return;

      // Show success message with details
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('✅ Friend request refresh completed!'),
              const SizedBox(height: 4),
              Text('Friends: ${socialService.friends.length}'),
              Text('Requests: ${socialService.friendRequests.length}'),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error refreshing: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  /// Trip Alert Friend Selection Test Section
  Widget _buildTripAlertFriendSelectionSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.person_pin_circle, color: Colors.deepPurple),
                SizedBox(width: 8),
                Text(
                  'Trip Alert Friend Selection (Demo)',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Demo: Pick ONE friend from your friends list to receive emergency trip alerts. This shows how users can choose specific friends instead of spamming all contacts.',
            ),
            const SizedBox(height: 16),
            Consumer<SocialService>(
              builder: (context, socialService, _) {
                if (socialService.friends.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.withOpacity(0.3)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.person_off, color: Colors.orange),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                              'You have no friends added yet. Add some friends first to test this feature!'),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.deepPurple.withOpacity(
                            0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('✅ Found ${socialService.friends
                              .length} friends:',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          ...socialService.friends.map((friend) =>
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 2),
                                child: Row(
                                  children: [
                                    const Icon(Icons.person, size: 16),
                                    const SizedBox(width: 8),
                                    Text(friend.displayName.isNotEmpty
                                        ? friend.displayName
                                        : friend.email.isNotEmpty
                                        ? friend.email
                                        : 'Friend'),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.send_to_mobile),
                      label: const Text(
                          'Send Trip Alert to First Friend (Demo)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        final friend = socialService.friends.first;
                        final smsService = Provider.of<SMSService>(
                            context, listen: false);

                        final testRideData = {
                          'driverName': 'Juan Dela Cruz',
                          'plateNumber': 'ABC-1234',
                          'mtopNumber': 'MTOP-001',
                          'location': 'Cebu City',
                          'rideTime': DateTime.now().toIso8601String(),
                        };

                        // Use friend's emergency contact or a demo number
                        final emergencyNumber = friend.emergencyContact
                            ?.isNotEmpty == true
                            ? friend.emergencyContact!
                            : '09123456789'; // Demo number

                        final result = await smsService.sendSafetyMessage(
                          emergencyContacts: [emergencyNumber],
                          driverName: testRideData['driverName']!,
                          plateNumber: testRideData['plateNumber']!,
                          mtopNumber: testRideData['mtopNumber']!,
                          location: testRideData['location']!,
                          rideTime: DateTime.parse(testRideData['rideTime']!),
                          passengerName: 'Test User',
                        );

                        if (!mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              result.success
                                  ? '🎉 Trip alert sent to ${friend.displayName
                                  .isNotEmpty
                                  ? friend.displayName
                                  : 'friend'} ($emergencyNumber)'
                                  : '❌ Failed: ${result.message}',
                            ),
                            backgroundColor: result.success
                                ? Colors.green
                                : Colors.red,
                            duration: const Duration(seconds: 4),
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}