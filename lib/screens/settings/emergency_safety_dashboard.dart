import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/comprehensive_service.dart';
import '../../theme/color_schemes.dart';

/// 🔥 Emergency Safety Dashboard - Shows comprehensive emergency coverage
/// Features: SMS + App-to-App integration status, safety recommendations
class EmergencySafetyDashboard extends StatefulWidget {
  const EmergencySafetyDashboard({super.key});

  @override
  State<EmergencySafetyDashboard> createState() =>
      _EmergencySafetyDashboardState();
}

class _EmergencySafetyDashboardState extends State<EmergencySafetyDashboard> {
  bool _isLoading = true;
  Map<String, dynamic> _coverageData = {};
  Map<String, int> _pendingCounts = {};

  @override
  void initState() {
    super.initState();
    _loadCoverageData();
  }

  Future<void> _loadCoverageData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final comprehensiveService = Provider.of<ComprehensiveService>(
          context, listen: false);

      _coverageData = {
        'total_contacts': comprehensiveService.emergencyContacts.length,
        'coverage_score': comprehensiveService.emergencyContacts.length * 25,
      };
      _pendingCounts = comprehensiveService.getPendingMessageCounts();
    } catch (e) {
      debugPrint('Error loading coverage data: $e');
    }

    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        elevation: 0,
        title: ShaderMask(
          shaderCallback: (bounds) =>
              LinearGradient(
                colors: QRideColors.primaryGradient,
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ).createShader(bounds),
          child: Text(
            'Emergency Safety Dashboard',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        actions: [
          IconButton(
            onPressed: _loadCoverageData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Coverage',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Safety Score Card
            _buildSafetyScoreCard(theme, colorScheme),

            const SizedBox(height: 20),

            // Coverage Breakdown
            _buildCoverageBreakdown(theme, colorScheme),

            const SizedBox(height: 20),

            // App-to-App Status
            _buildAppToAppStatus(theme, colorScheme),

            const SizedBox(height: 20),

            // SMS Status
            _buildSMSStatus(theme, colorScheme),

            const SizedBox(height: 20),

            // Pending Messages Link
            _buildPendingMessagesLink(theme, colorScheme),

            const SizedBox(height: 20),

            // Smart Trip Alert System Status
            _buildSmartTripAlertStatus(theme, colorScheme),

            const SizedBox(height: 20),

            // Recommendations
            _buildRecommendations(theme, colorScheme),

            const SizedBox(height: 20),

            // Action Buttons
            _buildActionButtons(theme, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyScoreCard(ThemeData theme, ColorScheme colorScheme) {
    final safetyLevel = _coverageData['safetyLevel'] ?? 'UNKNOWN';
    final percentage = _coverageData['appCoveragePercentage'] ?? 0;

    Color cardColor;
    Color textColor = Colors.white;
    IconData icon;

    switch (safetyLevel) {
      case 'EXCELLENT':
        cardColor = Colors.green;
        icon = Icons.verified_user;
        break;
      case 'GOOD':
        cardColor = Colors.blue;
        icon = Icons.security;
        break;
      case 'MODERATE':
        cardColor = Colors.orange;
        icon = Icons.warning;
        break;
      default:
        cardColor = Colors.red;
        icon = Icons.error;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cardColor, cardColor.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: cardColor.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 48,
            color: textColor,
          ),
          const SizedBox(height: 12),
          Text(
            'Safety Level: $safetyLevel',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$percentage% App Coverage',
            style: theme.textTheme.titleLarge?.copyWith(
              color: textColor.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${_coverageData['appCoveredContacts'] ??
                0} of ${_coverageData['totalContacts'] ??
                0} emergency contacts have QRide app',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: textColor.withOpacity(0.8),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildCoverageBreakdown(ThemeData theme, ColorScheme colorScheme) {
    final appCovered = _coverageData['appCoveredNames'] as List<String>? ?? [];
    final smsOnly = _coverageData['smsOnlyNames'] as List<String>? ?? [];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics, color: colorScheme.primary),
                const SizedBox(width: 12),
                Text(
                  'Coverage Breakdown',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // App Covered Contacts
            if (appCovered.isNotEmpty) ...[
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'QRide App Protected (${appCovered.length})',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...appCovered.map((name) =>
                  Padding(
                    padding: const EdgeInsets.only(left: 20, bottom: 4),
                    child: Row(
                      children: [
                        const Icon(
                            Icons.check_circle, size: 16, color: Colors.green),
                        const SizedBox(width: 8),
                        Text(name),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'INSTANT',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
              const SizedBox(height: 16),
            ],

            // SMS Only Contacts
            if (smsOnly.isNotEmpty) ...[
              Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Colors.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'SMS Only (${smsOnly.length})',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...smsOnly.map((name) =>
                  Padding(
                    padding: const EdgeInsets.only(left: 20, bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.sms, size: 16, color: Colors.orange),
                        const SizedBox(width: 8),
                        Text(name),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'NEEDS LOAD',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.orange,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAppToAppStatus(ThemeData theme, ColorScheme colorScheme) {
    final totalFriends = _coverageData['totalFriends'] ?? 0;
    final hasAppBackup = _coverageData['hasAnyAppBackup'] ?? false;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.chat, color: colorScheme.primary),
                const SizedBox(width: 12),
                Text(
                  'App-to-App Messaging',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildStatusRow(
              'Total QRide Friends',
              '$totalFriends',
              totalFriends > 0 ? Icons.check_circle : Icons.error,
              totalFriends > 0 ? Colors.green : Colors.red,
              theme,
            ),

            _buildStatusRow(
              'Emergency Backup Available',
              hasAppBackup ? 'YES' : 'NO',
              hasAppBackup ? Icons.check_circle : Icons.error,
              hasAppBackup ? Colors.green : Colors.red,
              theme,
            ),

            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How App-to-App Works:',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• When SMS fails, messages are sent via QRide app\n'
                        '• Friends receive instant notifications\n'
                        '• They can respond immediately via app chat\n'
                        '• Works even without mobile load balance\n'
                        '• Requires internet connection',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.blue.shade700,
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

  Widget _buildSMSStatus(ThemeData theme, ColorScheme colorScheme) {
    final status = <String, dynamic>{
      'pendingSMS': 0,
      'sentSMS': 0,
      'failedSMS': 0,
      'detectedCarrier': null,
    };
    final pendingSMS = status['pendingSMS'] ?? 0;
    final sentSMS = status['sentSMS'] ?? 0;
    final failedSMS = status['failedSMS'] ?? 0;

    return Card(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.sms, color: colorScheme.primary),
                const SizedBox(width: 12),
                Text(
                  'SMS System Status',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildStatusRow('Pending SMS', '$pendingSMS',
                pendingSMS > 0 ? Icons.schedule : Icons.check_circle,
                pendingSMS > 0 ? Colors.orange : Colors.green, theme),

            _buildStatusRow(
                'Sent SMS', '$sentSMS', Icons.done_all, Colors.green,
                theme),

            _buildStatusRow('Failed SMS', '$failedSMS',
                failedSMS > 0 ? Icons.error : Icons.check_circle,
                failedSMS > 0 ? Colors.red : Colors.green, theme),

            if (status['detectedCarrier'] != null) ...[
              const SizedBox(height: 8),
              _buildStatusRow('Carrier Detected', status['detectedCarrier'],
                  Icons.network_cell, Colors.blue, theme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendations(ThemeData theme, ColorScheme colorScheme) {
    final recommendation = _coverageData['recommendation'] ??
        'No recommendations available';
    final isFullyProtected = _coverageData['isFullyProtected'] ?? false;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isFullyProtected ? Icons.verified : Icons.lightbulb,
                  color: isFullyProtected ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 12),
                Text(
                  isFullyProtected ? 'Fully Protected!' : 'Recommendations',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isFullyProtected ? Colors.green : Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              recommendation,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Pending Messages Link Widget
  Widget _buildPendingMessagesLink(ThemeData theme, ColorScheme colorScheme) {
    final pendingTrips = _pendingCounts['trip'] ?? 0;
    final pendingEmergencies = _pendingCounts['emergency'] ?? 0;
    final pendingCountTotal = pendingTrips + pendingEmergencies;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: colorScheme.surfaceVariant,
      child: ListTile(
        leading: Icon(Icons.timer, color: Colors.deepPurple),
        title: Text(
          'Pending Messages',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.deepPurple,
          ),
        ),
        subtitle: Text(
          'You have $pendingCountTotal pending message${pendingCountTotal != 1
              ? 's'
              : ''} '
              '($pendingTrips Trip, $pendingEmergencies Emergency)',
        ),
        trailing: Icon(
            Icons.arrow_forward_ios, size: 18, color: Colors.deepPurple),
        onTap: () {
          Navigator.pushNamed(context, '/pending_messages');
        },
      ),
    );
  }

  // Smart Trip Alert System Status Widget
  Widget _buildSmartTripAlertStatus(ThemeData theme, ColorScheme colorScheme) {
    final comprehensiveService = Provider.of<ComprehensiveService>(
        context, listen: false);
    final tripAlertStatus = comprehensiveService.getTripAlertSystemStatus();
    final isEnabled = tripAlertStatus['enabled'] ?? false;
    final lastRun = tripAlertStatus['lastRun'] ?? 'Never';
    final alertsSent = tripAlertStatus['alertsSent'] ?? 0;
    final errorMsg = tripAlertStatus['error'] as String?;

    Color tileColor = isEnabled ? Colors.green : Colors.orange;
    IconData mainIcon = isEnabled ? Icons.check_circle : Icons.warning;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: colorScheme.surfaceVariant,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(mainIcon, color: tileColor, size: 24),
                const SizedBox(width: 12),
                Text(
                  'Smart Trip Alert System',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: tileColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.timer, size: 18, color: Colors.deepPurple),
                const SizedBox(width: 6),
                Text(
                  'Last run: $lastRun',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
            Row(
              children: [
                const Icon(Icons.send, size: 18, color: Colors.blue),
                const SizedBox(width: 6),
                Text(
                  'Alerts sent: $alertsSent',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
            if (errorMsg != null && errorMsg.isNotEmpty)
              Row(
                children: [
                  const Icon(Icons.error_outline, size: 18, color: Colors.red),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      errorMsg,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.red,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/social_dashboard'),
            icon: const Icon(Icons.qr_code),
            label: const Text('Share My QR Code'),
            style: ElevatedButton.styleFrom(
              backgroundColor: QRideColors.primaryBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () =>
                Navigator.pushNamed(context, '/emergency_contacts'),
            icon: const Icon(Icons.contacts),
            label: const Text('Manage Emergency Contacts'),
            style: OutlinedButton.styleFrom(
              foregroundColor: QRideColors.primaryBlue,
              side: BorderSide(color: QRideColors.primaryBlue),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusRow(String label, String value, IconData icon, Color color,
      ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}