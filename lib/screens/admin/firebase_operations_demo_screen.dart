import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/qride_integration_service.dart';
import '../../services/firebase_admin_service.dart';
import '../../examples/passenger_name_implementation_example.dart';

/// 🔥 Firebase Operations Demo Screen
/// Demonstrates the fixed Firebase operations and passenger name resolution
class FirebaseOperationsDemoScreen extends StatefulWidget {
  const FirebaseOperationsDemoScreen({super.key});

  @override
  State<FirebaseOperationsDemoScreen> createState() =>
      _FirebaseOperationsDemoScreenState();
}

class _FirebaseOperationsDemoScreenState
    extends State<FirebaseOperationsDemoScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<String> _logs = [];
  bool _isLoading = false;
  Map<String, dynamic>? _healthCheckResults;
  Map<String, dynamic>? _dashboardData;

  @override
  void initState() {
    super.initState();
    _addLog('🔥 Firebase Operations Demo initialized');
  }

  void _addLog(String message) {
    setState(() {
      _logs.add(
          '${DateTime.now().toLocal().toString().substring(11, 19)}: $message');
    });

    // Auto-scroll to bottom
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _clearLogs() {
    setState(() {
      _logs.clear();
    });
  }

  Future<void> _runFullIntegrationTest() async {
    setState(() => _isLoading = true);
    _addLog('🚀 Starting full integration test...');

    try {
      final results = await QRideIntegrationService.initializeAndTest();

      _addLog('✅ Integration test completed');
      _addLog('Status: ${results['status']}');
      _addLog('Errors: ${(results['errors'] as List).length}');
      _addLog('Warnings: ${(results['warnings'] as List).length}');

      if (results['overallSuccess'] == true) {
        _addLog('🎉 ALL SYSTEMS OPERATIONAL!');
      } else {
        _addLog('⚠️ Some issues detected');
        for (final error in results['errors'] as List) {
          _addLog('❌ $error');
        }
      }
    } catch (e) {
      _addLog('❌ Integration test failed: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _testPassengerNameResolution() async {
    setState(() => _isLoading = true);
    _addLog('🔍 Testing passenger name resolution...');

    try {
      await PassengerNameImplementationExample.runAllExamples();
      _addLog('✅ Passenger name resolution examples completed');
    } catch (e) {
      _addLog('❌ Passenger name resolution test failed: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _testQRScanWorkflow() async {
    setState(() => _isLoading = true);
    _addLog('📱 Testing QR scan workflow...');

    try {
      const testQRData = '''
{
  "driver": {
    "name": "Juan Dela Cruz",
    "plate": "ABC-1234",
    "permit": "MTOP-5678",
    "phone": "+639123456789"
  }
}
''';

      final result = await QRideIntegrationService
          .processQRScanWithPassengerName(
        qrData: testQRData,
        userId: 'test_user_demo',
        location: 'Demo Location',
      );

      if (result['success']) {
        _addLog('✅ QR scan processed successfully');
        _addLog('Passenger: ${result['passengerName']}');
        _addLog('Driver: ${result['driverName']}');
        _addLog('Plate: ${result['plateNumber']}');
        _addLog('Name resolved: ${result['nameResolved']}');
      } else {
        _addLog('❌ QR scan failed: ${result['error']}');
      }
    } catch (e) {
      _addLog('❌ QR scan workflow test failed: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _performHealthCheck() async {
    setState(() => _isLoading = true);
    _addLog('🏥 Performing health check...');

    try {
      final results = await QRideIntegrationService.performHealthCheck();
      setState(() => _healthCheckResults = results);

      _addLog('Health Status: ${results['overallHealth']}');

      final checks = results['checks'] as Map<String, dynamic>;
      for (final entry in checks.entries) {
        final check = entry.value as Map<String, dynamic>;
        final status = check['success'] == true ? '✅' : '❌';
        _addLog('$status ${entry.key}');
      }

      final recommendations = results['recommendations'] as List;
      if (recommendations.isNotEmpty) {
        _addLog('📋 Recommendations:');
        for (final rec in recommendations) {
          _addLog('  • $rec');
        }
      }
    } catch (e) {
      _addLog('❌ Health check failed: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _loadAdminDashboard() async {
    setState(() => _isLoading = true);
    _addLog('👔 Loading admin dashboard data...');

    try {
      final data = await QRideIntegrationService.getAdminDashboardData();

      if (data['success']) {
        setState(() => _dashboardData = data['dashboardData']);

        final stats = data['dashboardData']['rideStatistics'];
        _addLog('📊 Dashboard loaded successfully');
        _addLog('Total rides: ${stats['totalRides']}');
        _addLog('Resolved names: ${stats['resolvedNames']}');
        _addLog('Unresolved names: ${stats['unresolvedNames']}');
        _addLog('Resolution rate: ${stats['resolutionRate']}%');
      } else {
        _addLog('❌ Dashboard load failed: ${data['error']}');
      }
    } catch (e) {
      _addLog('❌ Dashboard load failed: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _batchFixUnresolvedNames() async {
    setState(() => _isLoading = true);
    _addLog('🔧 Running batch fix for unresolved names...');

    try {
      final result = await FirebaseAdminService.batchFixUnresolvedNames();

      if (result['success']) {
        _addLog('✅ Batch fix completed');
        _addLog('Fixed: ${result['fixedCount']} records');
        _addLog('Errors: ${result['errorCount']} records');
        _addLog('Processed: ${result['totalProcessed']} records');
      } else {
        _addLog('❌ Batch fix failed: ${result['error']}');
      }
    } catch (e) {
      _addLog('❌ Batch fix failed: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _quickSetup() async {
    setState(() => _isLoading = true);
    _addLog('⚡ Running quick setup...');

    try {
      final result = await QRideIntegrationService.quickSetup();

      if (result['success']) {
        _addLog('✅ Quick setup completed successfully');

        final steps = result['steps'] as Map<String, dynamic>;
        for (final entry in steps.entries) {
          final step = entry.value as Map<String, dynamic>;
          final status = step['success'] == true ? '✅' : '❌';
          _addLog('$status ${entry.key}');
        }
      } else {
        _addLog('❌ Quick setup failed: ${result['error']}');
      }
    } catch (e) {
      _addLog('❌ Quick setup failed: $e');
    }

    setState(() => _isLoading = false);
  }

  void _copyLogsToClipboard() {
    final logsText = _logs.join('\n');
    Clipboard.setData(ClipboardData(text: logsText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logs copied to clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🔥 Firebase Operations Demo'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: _copyLogsToClipboard,
            tooltip: 'Copy logs',
          ),
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: _clearLogs,
            tooltip: 'Clear logs',
          ),
        ],
      ),
      body: Column(
        children: [
          // Status Cards
          if (_healthCheckResults != null || _dashboardData != null)
            Container(
              height: 120,
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  if (_healthCheckResults != null)
                    Expanded(
                      child: _buildHealthCard(),
                    ),
                  if (_dashboardData != null)
                    Expanded(
                      child: _buildDashboardCard(),
                    ),
                ],
              ),
            ),

          // Action Buttons
          Container(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _runFullIntegrationTest,
                  icon: const Icon(Icons.integration_instructions),
                  label: const Text('Full Integration Test'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _testPassengerNameResolution,
                  icon: const Icon(Icons.person_search),
                  label: const Text('Test Name Resolution'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _testQRScanWorkflow,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Test QR Scan'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _performHealthCheck,
                  icon: const Icon(Icons.health_and_safety),
                  label: const Text('Health Check'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _loadAdminDashboard,
                  icon: const Icon(Icons.dashboard),
                  label: const Text('Admin Dashboard'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _batchFixUnresolvedNames,
                  icon: const Icon(Icons.build),
                  label: const Text('Batch Fix'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _quickSetup,
                  icon: const Icon(Icons.flash_on),
                  label: const Text('Quick Setup'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber),
                ),
              ],
            ),
          ),

          // Loading Indicator
          if (_isLoading)
            const LinearProgressIndicator(),

          // Logs Section
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(8),
                        topRight: Radius.circular(8),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.terminal, size: 16),
                        const SizedBox(width: 8),
                        Text('Logs (${_logs.length})'),
                        const Spacer(),
                        Text(
                          'Status: ${_isLoading ? "Running..." : "Ready"}',
                          style: TextStyle(
                            color: _isLoading ? Colors.orange : Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(8),
                      itemCount: _logs.length,
                      itemBuilder: (context, index) {
                        final log = _logs[index];
                        Color? textColor;

                        if (log.contains('✅')) {
                          textColor = Colors.green;
                        } else if (log.contains('❌')) {
                          textColor = Colors.red;
                        } else if (log.contains('⚠️')) {
                          textColor = Colors.orange;
                        } else if (log.contains('🔥') || log.contains('🚀')) {
                          textColor = Colors.blue;
                        }

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 1),
                          child: Text(
                            log,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              color: textColor,
                            ),
                          ),
                        );
                      },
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

  Widget _buildHealthCard() {
    final health = _healthCheckResults!['overallHealth'] as String;
    Color cardColor;
    IconData icon;

    switch (health) {
      case 'excellent':
        cardColor = Colors.green;
        icon = Icons.check_circle;
        break;
      case 'good':
        cardColor = Colors.blue;
        icon = Icons.info;
        break;
      case 'needs_attention':
        cardColor = Colors.orange;
        icon = Icons.warning;
        break;
      default:
        cardColor = Colors.red;
        icon = Icons.error;
    }

    return Card(
      color: cardColor.withOpacity(0.05),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: cardColor, size: 20),
                const SizedBox(width: 8),
                const Text('System Health',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              health.toUpperCase(),
              style: TextStyle(
                color: cardColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${(_healthCheckResults!['checks'] as Map)
                  .length} checks performed',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardCard() {
    final stats = _dashboardData!['rideStatistics'] as Map<String, dynamic>;
    final resolutionRate = stats['resolutionRate'] as int;

    Color rateColor;
    if (resolutionRate >= 90) {
      rateColor = Colors.green;
    } else if (resolutionRate >= 70) {
      rateColor = Colors.orange;
    } else {
      rateColor = Colors.red;
    }

    return Card(
      color: Colors.blue.withOpacity(0.05),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.dashboard, color: Colors.blue, size: 20),
                SizedBox(width: 8),
                Text('Dashboard Stats',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${stats['totalRides']} Total Rides',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  '$resolutionRate% ',
                  style: TextStyle(
                    color: rateColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const Text('Names Resolved', style: TextStyle(fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}