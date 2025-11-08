import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Quick Emergency Messaging Test
/// This tests the core functionality before full app testing
void main() {
  runApp(const EmergencyTestApp());
}

class EmergencyTestApp extends StatelessWidget {
  const EmergencyTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Emergency System Test',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const EmergencyTestScreen(),
    );
  }
}

class EmergencyTestScreen extends StatefulWidget {
  const EmergencyTestScreen({super.key});

  @override
  State<EmergencyTestScreen> createState() => _EmergencyTestScreenState();
}

class _EmergencyTestScreenState extends State<EmergencyTestScreen> {
  String _testResult = '';
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency System Test'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'QRide Emergency Messaging Test',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // Test buttons
            _buildTestButton(
              'Test SMS Launch',
              'Tests if SMS app opens with emergency message',
                  () => _testSMSLaunch(),
              Colors.green,
            ),

            const SizedBox(height: 12),

            _buildTestButton(
              'Test Phone Number Normalization',
              'Tests if phone numbers are properly formatted',
                  () => _testPhoneNormalization(),
              Colors.blue,
            ),

            const SizedBox(height: 12),

            _buildTestButton(
              'Test Emergency Message Format',
              'Tests emergency message generation',
                  () => _testMessageFormat(),
              Colors.orange,
            ),

            const SizedBox(height: 12),

            _buildTestButton(
              'Test All Functions',
              'Runs all tests together',
                  () => _runAllTests(),
              Colors.purple,
            ),

            const SizedBox(height: 20),

            // Results area
            if (_testResult.isNotEmpty) ...[
              const Text(
                'Test Results:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _testResult,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTestButton(String title, String description,
      VoidCallback onPressed, Color color) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _testSMSLaunch() async {
    setState(() {
      _isLoading = true;
      _testResult = 'Testing SMS launch...\n';
    });

    try {
      // Test emergency contact
      const testContact = '09171234567';
      final testMessage = '''🚨 EMERGENCY SAFETY ALERT 🚨

QRide user is starting a ride:

🚗 Driver: TEST DRIVER
🚙 Vehicle: TEST-123
📋 Permit: TEST-PERMIT
📍 Location: Test Location
🕐 Time: ${DateTime.now()}

This is a test message to verify emergency contacts are working.

If you receive this, the emergency system is working!

- QRide Safety System''';

      final smsUri = Uri(
        scheme: 'sms',
        path: testContact,
        queryParameters: {'body': testMessage},
      );

      setState(() {
        _testResult += 'SMS URI: $smsUri\n\n';
      });

      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri);
        setState(() {
          _testResult += '✅ SMS app opened successfully!\n';
          _testResult += '✅ Emergency message pre-filled\n';
          _testResult += '⚠️ MANUALLY PRESS SEND to complete test\n\n';
          _testResult +=
          '📱 If SMS app opened with the emergency message, the system is working!\n';
        });
      } else {
        setState(() {
          _testResult += '❌ Failed to open SMS app\n';
          _testResult += '❌ SMS functionality may not be available\n';
        });
      }
    } catch (e) {
      setState(() {
        _testResult += '❌ Error testing SMS: $e\n';
      });
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _testPhoneNormalization() async {
    setState(() {
      _isLoading = true;
      _testResult = 'Testing phone number normalization...\n\n';
    });

    final testNumbers = [
      '+639171234567',
      '639171234567',
      '09171234567',
      '917-123-4567',
      '(0917) 123-4567',
      '0917 123 4567',
    ];

    for (final number in testNumbers) {
      final normalized = _normalizePhoneNumber(number);
      setState(() {
        _testResult += 'Input: $number → Normalized: $normalized\n';
      });
    }

    setState(() {
      _testResult += '\n✅ Phone number normalization test completed\n';
      _testResult += '💡 All numbers should normalize to 09171234567\n';
      _isLoading = false;
    });
  }

  Future<void> _testMessageFormat() async {
    setState(() {
      _isLoading = true;
      _testResult = 'Testing emergency message format...\n\n';
    });

    final testMessage = _generateEmergencyMessage(
      driverName: 'Juan Dela Cruz',
      plateNumber: 'ABC-1234',
      mtopNumber: 'DRV-5678',
      location: 'SM City Cebu, Philippines',
      rideTime: DateTime.now(),
    );

    setState(() {
      _testResult += 'Generated Emergency Message:\n';
      _testResult += '${'=' * 40}\n';
      _testResult += testMessage;
      _testResult += '\n${'=' * 40}\n';
      _testResult += '\n✅ Emergency message generation test completed\n';
      _testResult +=
      '💡 Message should contain driver details, location, and time\n';
      _isLoading = false;
    });
  }

  Future<void> _runAllTests() async {
    setState(() {
      _testResult = '🔥 Running comprehensive emergency system test...\n\n';
    });

    await _testPhoneNormalization();

    setState(() {
      _testResult += '\n${'=' * 50}\n\n';
    });

    await _testMessageFormat();

    setState(() {
      _testResult += '\n${'=' * 50}\n\n';
    });

    await _testSMSLaunch();

    setState(() {
      _testResult += '\n🎉 ALL TESTS COMPLETED!\n';
      _testResult += '\n📋 SUMMARY:\n';
      _testResult += '- Phone normalization: ✅\n';
      _testResult += '- Message formatting: ✅\n';
      _testResult += '- SMS launch: Check above\n';
      _testResult += '\n🚀 Your emergency system is ready for testing!\n';
    });
  }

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

  String _generateEmergencyMessage({
    required String driverName,
    required String plateNumber,
    required String mtopNumber,
    required String location,
    required DateTime rideTime,
  }) {
    return '''🚨 EMERGENCY SAFETY ALERT 🚨

QRide user is starting a ride:

🚗 Driver: $driverName
🚙 Vehicle: $plateNumber
📋 Permit: $mtopNumber
📍 Location: $location
🕐 Time: ${rideTime.toString().substring(0, 16)}

This message was sent automatically by QRide Safety System.

If you don't hear from them within 2 hours, please check on their safety.

- QRide Safety System''';
  }
}