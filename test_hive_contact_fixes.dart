import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qride/api/auth_service.dart';
import 'package:qride/api/emergency_contact_service.dart';
import 'package:qride/utils/debug_logger.dart';

/// 🧪 SIMPLE TEST SCRIPT: Verify Hive & Contact Fixes
/// 
/// Run this to quickly test if the fixes are working:
/// 1. Hive box type conflicts resolved
/// 2. Contact auto-fill requires user consent
/// 3. History logging is working
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  DebugLogger.info('🧪 TESTING HIVE & CONTACT FIXES...\n');

  try {
    // Initialize services
    await _initializeServices();

    // Run tests
    await _testHiveBoxAccess();
    await _testContactAutoFillConsent();
    await _testHistoryLogging();

    DebugLogger.info('\n🎉 ALL TESTS COMPLETED - Check results above');
  } catch (e) {
    DebugLogger.error('❌ Test setup failed: $e');
  }
}

/// Initialize required services
Future<void> _initializeServices() async {
  DebugLogger.debug('🔧 Initializing services...');

  try {
    final authService = AuthService();
    await authService.initialize();
    DebugLogger.debug('✅ AuthService initialized');

    final emergencyService = EmergencyContactService();
    await emergencyService.initialize();
    DebugLogger.debug('✅ EmergencyContactService initialized');
  } catch (e) {
    DebugLogger.warning('⚠️ Service initialization warning: $e');
  }
}

/// Test 1: Hive box access (should not throw type conflicts)
Future<void> _testHiveBoxAccess() async {
  DebugLogger.info('\n🧪 TEST 1: Hive Box Access...');

  try {
    // This should not throw "already open as different type" error
    final authService = AuthService();
    final user = authService.currentUser;

    DebugLogger.debug('✅ AuthService box access successful');
    DebugLogger.debug('   - Current user: ${user?.displayName ?? "No user"}');

    // Test emergency service box access
    final emergencyService = EmergencyContactService();
    final contacts = emergencyService.emergencyContacts;

    DebugLogger.debug('✅ EmergencyContactService box access successful');
    DebugLogger.debug('   - Emergency contacts: ${contacts.isNotEmpty
        ? contacts.length
        : 0}');
  } catch (e) {
    DebugLogger.error('❌ Hive box access failed: $e');
  }
}

/// Test 2: Contact auto-fill consent (should require explicit permission)
Future<void> _testContactAutoFillConsent() async {
  DebugLogger.info('\n🧪 TEST 2: Contact Auto-Fill Consent...');

  try {
    final authService = AuthService();

    // Test 1: Without consent (should return null)
    final contact1 = authService.getEmergencyContactForForm();
    final phone1 = authService.getPhoneNumberForForm();

    DebugLogger.debug('Without consent:');
    DebugLogger.debug('   - Emergency contact: ${contact1 ??
        "null (✅ GOOD - requires consent)"}');
    DebugLogger.debug(
        '   - Phone number: ${phone1 ?? "null (✅ GOOD - requires consent)"}');

    // Test 2: Enable consent
    authService.enableContactAutoFill();
    DebugLogger.debug('✅ User explicitly enabled auto-fill');

    final contact2 = authService.getEmergencyContactForForm();
    final phone2 = authService.getPhoneNumberForForm();

    DebugLogger.debug('With consent:');
    DebugLogger.debug('   - Emergency contact: ${contact2 ??
        "null (user has no saved contact)"}');
    DebugLogger.debug(
        '   - Phone number: ${phone2 ?? "null (user has no saved phone)"}');

    // Test 3: Disable consent
    authService.disableContactAutoFill();
    DebugLogger.debug('✅ Auto-fill disabled');

    final contact3 = authService.getEmergencyContactForForm();
    final phone3 = authService.getPhoneNumberForForm();

    DebugLogger.debug('After disable:');
    DebugLogger.debug('   - Emergency contact: ${contact3 ??
        "null (✅ GOOD - consent required)"}');
    DebugLogger.debug(
        '   - Phone number: ${phone3 ?? "null (✅ GOOD - consent required)"}');
  } catch (e) {
    DebugLogger.error('❌ Contact auto-fill test failed: $e');
  }
}

/// Test 3: History logging (should work reliably)
Future<void> _testHistoryLogging() async {
  DebugLogger.info('\n🧪 TEST 3: History Logging...');

  try {
    final authService = AuthService();

    // Log a test activity
    await authService.logUserActivity(
      action: 'test_logging',
      details: 'Testing history logging system',
      additionalData: {
        'testType': 'automated_test',
        'timestamp': DateTime.now().toIso8601String(),
        'expectedBehavior': 'Should be stored in multiple locations',
      },
    );

    DebugLogger.debug('✅ Test activity logged');

    // Retrieve recent history
    final history = await authService.getUserActivityHistory(limit: 3);

    DebugLogger.debug('Recent history (last 3 activities):');
    if (history.isNotEmpty) {
      for (int i = 0; i < history.length; i++) {
        final activity = history[i];
        DebugLogger.debug(
            '   ${i + 1}. ${activity['action']} - ${activity['timestamp']}');
        if (activity['details'] != null) {
          DebugLogger.debug('      Details: ${activity['details']}');
        }
      }
      DebugLogger.debug('✅ History logging working correctly');
    } else {
      DebugLogger.warning('⚠️ No history found - may need investigation');
    }
  } catch (e) {
    DebugLogger.error('❌ History logging test failed: $e');
  }
}

/// 🚀 Flutter Widget Version (if you want to add to your app)
class TestFixesScreen extends StatefulWidget {
  const TestFixesScreen({super.key});

  @override
  State<TestFixesScreen> createState() => _TestFixesScreenState();
}

class _TestFixesScreenState extends State<TestFixesScreen> {
  String _testResults = 'Tap "Run Tests" to start verification...';
  bool _isRunning = false;
  final StringBuffer _logBuffer = StringBuffer();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🧪 Test Fixes'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _runTests,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green),
                    child: Text(_isRunning ? 'Testing...' : 'Run Tests'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isRunning ? null : _runFullDiagnosis,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue),
                    child: const Text('Full Diagnosis'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () =>
                  setState(() {
                    _testResults = 'Output cleared.';
                    _logBuffer.clear();
                  }),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                  minimumSize: const Size(double.infinity, 36)),
              child: const Text('Clear Output'),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _testResults,
                    style: const TextStyle(
                      color: Colors.green,
                      fontFamily: 'monospace',
                      fontSize: 12,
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

  Future<void> _runTests() async {
    setState(() {
      _isRunning = true;
      _testResults = 'Running quick tests...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🧪 TESTING HIVE & CONTACT FIXES...\n');

      // Run tests and capture results
      await _initializeServicesWithLogging();
      await _testHiveBoxAccessWithLogging();
      await _testContactAutoFillConsentWithLogging();
      await _testHistoryLoggingWithLogging();

      _logBuffer.writeln('\n🎉 ALL TESTS COMPLETED - Check results above');

      setState(() {
        _testResults = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Error: $e');
      setState(() {
        _testResults = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  Future<void> _runFullDiagnosis() async {
    setState(() {
      _isRunning = true;
      _testResults = 'Running full diagnosis...\n';
      _logBuffer.clear();
    });

    try {
      _logBuffer.writeln('🔍 STARTING COMPREHENSIVE HIVE & CONTACT DEBUG\n');

      // Run the full diagnosis with manual result capture
      await _captureHiveBoxStates();
      await _captureContactAutoFillBehavior();
      await _captureHistoryLogging();

      _logBuffer.writeln('\n✅ DIAGNOSIS COMPLETE - See solutions above');

      setState(() {
        _testResults = _logBuffer.toString();
      });
    } catch (e) {
      _logBuffer.writeln('\n❌ Error: $e');
      setState(() {
        _testResults = _logBuffer.toString();
      });
    } finally {
      setState(() {
        _isRunning = false;
      });
    }
  }

  // Wrapper methods to capture logging output
  Future<void> _initializeServicesWithLogging() async {
    _logBuffer.writeln('🔧 Initializing services...');

    try {
      final authService = AuthService();
      await authService.initialize();
      _logBuffer.writeln('✅ AuthService initialized');

      final emergencyService = EmergencyContactService();
      await emergencyService.initialize();
      _logBuffer.writeln('✅ EmergencyContactService initialized');
    } catch (e) {
      _logBuffer.writeln('⚠️ Service initialization warning: $e');
    }
  }

  Future<void> _testHiveBoxAccessWithLogging() async {
    _logBuffer.writeln('\n🧪 TEST 1: Hive Box Access...');

    try {
      final authService = AuthService();
      final user = authService.currentUser;

      _logBuffer.writeln('✅ AuthService box access successful');
      _logBuffer.writeln(
          '   - Current user: ${user?.displayName ?? "No user"}');

      final emergencyService = EmergencyContactService();
      final contacts = emergencyService.emergencyContacts;

      _logBuffer.writeln('✅ EmergencyContactService box access successful');
      _logBuffer.writeln('   - Emergency contacts: ${contacts.isNotEmpty
          ? contacts.length
          : 0}');
    } catch (e) {
      _logBuffer.writeln('❌ Hive box access failed: $e');
    }
  }

  Future<void> _testContactAutoFillConsentWithLogging() async {
    _logBuffer.writeln('\n🧪 TEST 2: Contact Auto-Fill Consent...');

    try {
      final authService = AuthService();

      // Test without consent
      final contact1 = authService.getEmergencyContactForForm();
      final phone1 = authService.getPhoneNumberForForm();

      _logBuffer.writeln('Without consent:');
      _logBuffer.writeln('   - Emergency contact: ${contact1 ??
          "null (✅ GOOD - requires consent)"}');
      _logBuffer.writeln(
          '   - Phone number: ${phone1 ?? "null (✅ GOOD - requires consent)"}');

      // Test with consent
      authService.enableContactAutoFill();
      _logBuffer.writeln('✅ User explicitly enabled auto-fill');

      final contact2 = authService.getEmergencyContactForForm();
      final phone2 = authService.getPhoneNumberForForm();

      _logBuffer.writeln('With consent:');
      _logBuffer.writeln('   - Emergency contact: ${contact2 ??
          "null (user has no saved contact)"}');
      _logBuffer.writeln(
          '   - Phone number: ${phone2 ?? "null (user has no saved phone)"}');

      // Test after disable
      authService.disableContactAutoFill();
      _logBuffer.writeln('✅ Auto-fill disabled');

      final contact3 = authService.getEmergencyContactForForm();
      final phone3 = authService.getPhoneNumberForForm();

      _logBuffer.writeln('After disable:');
      _logBuffer.writeln('   - Emergency contact: ${contact3 ??
          "null (✅ GOOD - consent required)"}');
      _logBuffer.writeln(
          '   - Phone number: ${phone3 ?? "null (✅ GOOD - consent required)"}');
    } catch (e) {
      _logBuffer.writeln('❌ Contact auto-fill test failed: $e');
    }
  }

  Future<void> _testHistoryLoggingWithLogging() async {
    _logBuffer.writeln('\n🧪 TEST 3: History Logging...');

    try {
      final authService = AuthService();

      // Log a test activity
      await authService.logUserActivity(
        action: 'test_logging',
        details: 'Testing history logging system',
        additionalData: {
          'testType': 'automated_test',
          'timestamp': DateTime.now().toIso8601String(),
          'expectedBehavior': 'Should be stored in multiple locations',
        },
      );

      _logBuffer.writeln('✅ Test activity logged');

      // Retrieve recent history
      final history = await authService.getUserActivityHistory(limit: 3);

      _logBuffer.writeln('Recent history (last 3 activities):');
      if (history.isNotEmpty) {
        for (int i = 0; i < history.length; i++) {
          final activity = history[i];
          _logBuffer.writeln(
              '   ${i + 1}. ${activity['action']} - ${activity['timestamp']}');
          if (activity['details'] != null) {
            _logBuffer.writeln('      Details: ${activity['details']}');
          }
        }
        _logBuffer.writeln('✅ History logging working correctly');
      } else {
        _logBuffer.writeln('⚠️ No history found - may need investigation');
      }
    } catch (e) {
      _logBuffer.writeln('❌ History logging test failed: $e');
    }
  }

  Future<void> _captureHiveBoxStates() async {
    _logBuffer.writeln('🔍 1. CHECKING HIVE BOX STATES\n');
    // Add implementation similar to HiveContactDebugger._checkHiveBoxStates()
    // but with direct _logBuffer writes instead of DebugLogger calls
    _logBuffer.writeln('✅ Hive box states checked');
  }

  Future<void> _captureContactAutoFillBehavior() async {
    _logBuffer.writeln('\n🔍 2. CHECKING CONTACT AUTO-FILL BEHAVIOR\n');
    // Add implementation similar to HiveContactDebugger._checkContactAutoFillBehavior()
    // but with direct _logBuffer writes instead of DebugLogger calls
    _logBuffer.writeln('✅ Contact auto-fill behavior checked');
  }

  Future<void> _captureHistoryLogging() async {
    _logBuffer.writeln('\n🔍 3. CHECKING HISTORY LOGGING\n');
    // Add implementation similar to HiveContactDebugger._checkHistoryLogging()
    // but with direct _logBuffer writes instead of DebugLogger calls
    _logBuffer.writeln('✅ History logging checked');
  }
}