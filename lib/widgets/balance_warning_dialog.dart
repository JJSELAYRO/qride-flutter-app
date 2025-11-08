import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api/balance_detection_service.dart';
import '../api/sms_service.dart';

/// Balance Warning Dialog Widget
/// 
/// Shows carrier-specific balance warnings before sending SMS
/// Provides "Try Other Way" functionality and balance check options
class BalanceWarningDialog extends StatefulWidget {
  final BalanceWarning warning;
  final VoidCallback? onTryOtherWay;
  final VoidCallback? onProceedAnyway;
  final VoidCallback? onCheckBalance;

  const BalanceWarningDialog({
    super.key,
    required this.warning,
    this.onTryOtherWay,
    this.onProceedAnyway,
    this.onCheckBalance,
  });

  @override
  State<BalanceWarningDialog> createState() => _BalanceWarningDialogState();
}

class _BalanceWarningDialogState extends State<BalanceWarningDialog> {
  bool _isCheckingBalance = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Row(
        children: [
          _getWarningIcon(),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _getWarningTitle(),
              style: Theme
                  .of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(
                fontWeight: FontWeight.bold,
                color: _getWarningColor(),
              ),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Warning message
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _getWarningColor().withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _getWarningColor().withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Text(
                widget.warning.message,
                style: Theme
                    .of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(
                  height: 1.4,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Balance check section (if available)
            if (widget.warning.showBalanceCheck) ...[
              _buildBalanceCheckSection(),
              const SizedBox(height: 16),
            ],

            // Carrier info section
            Consumer<BalanceDetectionService>(
              builder: (context, balanceService, _) {
                final carrierInfo = balanceService.carrierInfo;
                if (carrierInfo != null) {
                  return _buildCarrierInfoSection(carrierInfo);
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
      actions: [
        // Cancel button
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),

        // Check Balance button (if available)
        if (widget.warning.showBalanceCheck)
          OutlinedButton.icon(
            onPressed: _isCheckingBalance ? null : _onCheckBalance,
            icon: _isCheckingBalance
                ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.refresh),
            label: Text(_isCheckingBalance ? 'Checking...' : 'Check Balance'),
          ),

        // Try Other Way button
        if (widget.onTryOtherWay != null)
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop(false);
              widget.onTryOtherWay!();
            },
            icon: const Icon(Icons.alt_route),
            label: const Text('Try Other Way'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
          ),

        // Proceed Anyway button (only if allowed)
        if (widget.warning.canProceed)
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop(true);
              widget.onProceedAnyway?.call();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.warning.level == WarningLevel.critical
                  ? Colors.red
                  : Theme
                  .of(context)
                  .primaryColor,
            ),
            child: Text(
              widget.warning.level == WarningLevel.critical
                  ? 'Send Anyway'
                  : 'Continue',
            ),
          ),
      ],
    );
  }

  Widget _getWarningIcon() {
    switch (widget.warning.level) {
      case WarningLevel.good:
        return const Icon(Icons.check_circle, color: Colors.green, size: 28);
      case WarningLevel.unknown:
        return const Icon(Icons.warning, color: Colors.orange, size: 28);
      case WarningLevel.critical:
        return const Icon(Icons.error, color: Colors.red, size: 28);
    }
  }

  String _getWarningTitle() {
    switch (widget.warning.level) {
      case WarningLevel.good:
        return 'Balance OK';
      case WarningLevel.unknown:
        return 'Balance Unknown';
      case WarningLevel.critical:
        return 'Balance Warning';
    }
  }

  Color _getWarningColor() {
    switch (widget.warning.level) {
      case WarningLevel.good:
        return Colors.green;
      case WarningLevel.unknown:
        return Colors.orange;
      case WarningLevel.critical:
        return Colors.red;
    }
  }

  Widget _buildBalanceCheckSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.blue, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Tap "Check Balance" to verify your load balance automatically',
              style: Theme
                  .of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(
                color: Colors.blue.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarrierInfoSection(CarrierInfo carrierInfo) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.cell_tower, size: 20),
              const SizedBox(width: 8),
              Text(
                'Detected Carrier',
                style: Theme
                    .of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            carrierInfo.displayName,
            style: Theme
                .of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildCarrierAction(
                  'USSD Balance',
                  carrierInfo.ussdCode,
                  Icons.phone,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCarrierAction(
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

  Widget _buildCarrierAction(String title, String action, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade600),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme
                .of(context)
                .textTheme
                .bodySmall
                ?.copyWith(
              fontWeight: FontWeight.w500,
              fontSize: 10,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            action,
            style: Theme
                .of(context)
                .textTheme
                .bodySmall
                ?.copyWith(
              fontSize: 9,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _onCheckBalance() async {
    setState(() {
      _isCheckingBalance = true;
    });

    try {
      final balanceService = Provider.of<BalanceDetectionService>(
          context, listen: false);
      final balanceStatus = await balanceService.checkLoadBalance();

      if (mounted) {
        setState(() {
          _isCheckingBalance = false;
        });

        // Show balance result
        _showBalanceResult(balanceStatus);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCheckingBalance = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to check balance: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showBalanceResult(BalanceStatus balanceStatus) {
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: Row(
              children: [
                Icon(
                  balanceStatus.isValid && balanceStatus.canSendSMS
                      ? Icons.check_circle
                      : Icons.warning,
                  color: balanceStatus.isValid && balanceStatus.canSendSMS
                      ? Colors.green
                      : Colors.orange,
                ),
                const SizedBox(width: 8),
                const Text('Balance Check Result'),
              ],
            ),
            content: Text(balanceStatus.userMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
              if (balanceStatus.isValid && balanceStatus.canSendSMS)
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop(); // Close balance result
                    Navigator.of(context).pop(
                        true); // Close warning dialog and proceed
                    widget.onProceedAnyway?.call();
                  },
                  child: const Text('Continue with SMS'),
                ),
            ],
          ),
    );
  }
}

/// Try Other Way Options Dialog
class TryOtherWayDialog extends StatelessWidget {
  final List<String> emergencyContacts;
  final Map<String, dynamic> rideData;

  const TryOtherWayDialog({
    super.key,
    required this.emergencyContacts,
    required this.rideData,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.alt_route, color: Colors.orange),
          const SizedBox(width: 12),
          const Text('Try Other Ways'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Your SMS may fail due to insufficient balance. Try these alternatives:',
            style: Theme
                .of(context)
                .textTheme
                .bodyMedium,
          ),
          const SizedBox(height: 16),

          // Option 1: Load balance
          _buildOption(
            context,
            Icons.add_circle,
            'Load Balance',
            'Add load to your account and retry SMS',
            Colors.green,
            () => _loadBalance(context),
          ),

          const SizedBox(height: 12),

          // Option 2: App messaging only
          _buildOption(
            context,
            Icons.message,
            'App Messages Only',
            'Send alerts to friends using QRide app',
            Colors.blue,
            () => _sendAppMessagesOnly(context),
          ),

          const SizedBox(height: 12),

          // Option 3: Manual notification
          _buildOption(
            context,
            Icons.person_pin_circle,
            'Manual Contact',
            'Save ride info and contact manually',
            Colors.purple,
            () => _saveForManualContact(context),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _buildOption(BuildContext context,
      IconData icon,
      String title,
      String description,
      Color color,
      VoidCallback onTap,) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: color.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(12),
          color: color.withOpacity(0.1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme
                        .of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: Theme
                        .of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 16),
          ],
        ),
      ),
    );
  }

  void _loadBalance(BuildContext context) {
    Navigator.of(context).pop();

    // Show loading instructions
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.add_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('Load Your Account'),
              ],
            ),
            content: const Text(
              'Load at least ₱5 to your account using:\n\n'
                  '• GCash (Globe users)\n'
                  '• Smart Padala (Smart/TNT users)\n'
                  '• DITO app (DITO users)\n'
                  '• Load retailers\n'
                  '• Convenience stores\n\n'
                  'Then come back and try sending SMS again.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  void _sendAppMessagesOnly(BuildContext context) {
    Navigator.of(context).pop();

    // Send via app messages only
    final smsService = Provider.of<SMSService>(context, listen: false);

    // Use SMS service but skip balance check
    smsService.sendSafetyMessage(
      emergencyContacts: emergencyContacts,
      driverName: rideData['driverName'] ?? '',
      plateNumber: rideData['plateNumber'] ?? '',
      mtopNumber: rideData['mtopNumber'] ?? '',
      location: rideData['location'] ?? '',
      rideTime: DateTime.tryParse(rideData['rideTime'] ?? '') ?? DateTime.now(),
      skipBalanceCheck: true,
      passengerName: rideData['passengerName'] as String? ??
          'Passenger', // Add passenger name parameter
    );
  }

  void _saveForManualContact(BuildContext context) {
    Navigator.of(context).pop();

    // Show manual contact info
    showDialog(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.person_pin_circle, color: Colors.purple),
                SizedBox(width: 8),
                Text('Manual Contact Info'),
              ],
            ),
            content: SingleChildScrollView(
              child: Text(
                'Ride Details Saved:\n\n'
                    '🚗 Driver: ${rideData['driverName']}\n'
                    '🚙 Vehicle: ${rideData['plateNumber']}\n'
                    '📋 Permit: ${rideData['mtopNumber']}\n'
                    '📍 Location: ${rideData['location']}\n'
                    '🕐 Time: ${rideData['rideTime']}\n\n'
                    'Please manually contact your emergency contacts:\n'
                    '${emergencyContacts.join(', ')}\n\n'
                    'This information is also saved in your ride history.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }
}