import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/comprehensive_service.dart';
import '../models/trip_alert.dart';

/// 🔥 Trip Alert Choice Widget - Integrated with Smart Recommendations
class TripAlertChoiceWidget extends StatefulWidget {
  final String tripDetails;
  final String driverName;
  final String plateNumber;
  final String mtopNumber;
  final Function(String)? onResult;

  const TripAlertChoiceWidget({
    super.key,
    required this.tripDetails,
    required this.driverName,
    required this.plateNumber,
    required this.mtopNumber,
    this.onResult,
  });

  @override
  State<TripAlertChoiceWidget> createState() => _TripAlertChoiceWidgetState();
}

class _TripAlertChoiceWidgetState extends State<TripAlertChoiceWidget> {
  TripAlertMethod? _selectedMethod;
  TripAlertRecommendation? _recommendation;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadRecommendation();
  }

  Future<void> _loadRecommendation() async {
    try {
      final comprehensiveService = Provider.of<ComprehensiveService>(
        context,
        listen: false,
      );

      final recommendation = await comprehensiveService
          .getTripAlertRecommendation();

      if (mounted) {
        setState(() {
          _recommendation = recommendation;
          _selectedMethod = recommendation.recommendedMethod; // Set as default
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Card(
        margin: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Getting smart recommendations...'),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(Icons.notification_important, color: Colors.orange,
                    size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Trip Alert Method',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Choose how to notify your contacts',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Smart Recommendation
            if (_recommendation != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _getConfidenceColor(_recommendation!.confidence)
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _getConfidenceColor(_recommendation!.confidence),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          color: _getConfidenceColor(_recommendation!
                              .confidence),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Smart Recommendation',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _getConfidenceColor(
                                _recommendation!.confidence),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getConfidenceColor(
                                _recommendation!.confidence),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_recommendation!.confidence} Confidence',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _recommendation!.reason,
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildCoverageChip(
                          'QRide Friends',
                          _recommendation!.coverageDetails['qride_friends'] ??
                              0,
                          Icons.people,
                          Colors.blue,
                        ),
                        const SizedBox(width: 8),
                        _buildCoverageChip(
                          'Emergency Contacts',
                          _recommendation!
                              .coverageDetails['emergency_contacts'] ?? 0,
                          Icons.contact_emergency,
                          Colors.red,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Method Selection
            const Text(
              'Select Alert Method:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // App-to-App Option
            _buildMethodOption(
              method: TripAlertMethod.appToApp,
              title: 'QRide Friends Chat',
              subtitle: 'Send instant messages to your QRide friends',
              icon: Icons.chat_bubble,
              color: Colors.blue,
              isRecommended: _recommendation?.recommendedMethod ==
                  TripAlertMethod.appToApp,
            ),
            const SizedBox(height: 12),

            // Manual SMS Option (replaces SMS Emergency Contacts option)
            _buildMethodOption(
              method: TripAlertMethod.manualSms,
              title: 'Manual SMS (via Phone App)',
              subtitle: 'Open SMS app to manually send to your emergency contacts',
              icon: Icons.sms,
              color: Colors.deepPurple,
              isRecommended: _recommendation?.recommendedMethod ==
                  TripAlertMethod.manualSms,
            ),
            const SizedBox(height: 24),

            // Send Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _selectedMethod != null && !_sending
                    ? _sendAlert
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _sending
                    ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text('Sending Alert...'),
                  ],
                )
                    : const Text('Send Trip Alert'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodOption({
    required TripAlertMethod method,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isRecommended,
  }) {
    final isSelected = _selectedMethod == method;

    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = method),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: 2,
          ),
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
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? color : Colors.black87,
                        ),
                      ),
                      if (isRecommended) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'RECOMMENDED',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Radio<TripAlertMethod>(
              value: method,
              groupValue: _selectedMethod,
              onChanged: (value) => setState(() => _selectedMethod = value),
              activeColor: color,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverageChip(String label, int count, IconData icon,
      Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Color _getConfidenceColor(String confidence) {
    switch (confidence.toLowerCase()) {
      case 'high':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> _sendAlert() async {
    if (_selectedMethod == null || _sending) return;

    setState(() => _sending = true);

    try {
      final comprehensiveService = Provider.of<ComprehensiveService>(
        context,
        listen: false,
      );

      final result = await comprehensiveService.sendTripAlertWithChoice(
        tripDetails: widget.tripDetails,
        driverName: widget.driverName,
        plateNumber: widget.plateNumber,
        mtopNumber: widget.mtopNumber,
        method: _selectedMethod!,
      );

      if (mounted) {
        // Show result
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: result.success ? Colors.green : Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );

        // Call callback if provided
        if (result.success && widget.onResult != null) {
          widget.onResult!(result.message);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending alert: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }
}