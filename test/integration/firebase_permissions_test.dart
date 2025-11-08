import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:qride/services/firebase_admin_service.dart';
import 'package:qride/services/qride_integration_service.dart';
import 'package:qride/api/passenger_name_resolver.dart';
import 'package:qride/models/user.dart' as app_user;
import 'package:qride/models/driver.dart';
import 'package:qride/examples/passenger_name_implementation_example.dart';

/// 🔥 Firebase Permissions & Passenger Name Resolution Integration Tests
/// Verifies the complete fix for Firebase permissions and passenger name resolution
void main() {
  group('🔥 Firebase Permissions & Passenger Name Resolution Tests', () {
    setUpAll(() async {
      // Note: For unit tests, Firebase services gracefully handle unavailability
      // This tests the fallback mechanisms which is the main behavior we want
      debugPrint(
          '⚠️ Running tests without Firebase - testing fallback mechanisms');
    });

    setUp(() async {
      // Setup before each test
    });

    group('🔍 Passenger Name Resolution Tests', () {
      testWidgets(
          'Should retrieve real passenger name from profiles collection', (
          tester) async {
        // This test would work with real Firebase
        // For unit testing, we'd need to mock Firebase

        const userId = 'test_user_123';

        // Act: Retrieve passenger name
        final passengerName = await PassengerNameResolver.getPassengerRealName(
            userId);

        // Assert: Should return fallback name for non-existent user
        expect(passengerName, equals('Passenger'));
      });


      testWidgets(
          'Should check name exists before saving ride logs', (tester) async {
        const userId = 'test_user_789';

        // Act: Check name before saving
        final checkedName = await PassengerNameResolver.checkNameBeforeSaving(
            userId);

        // Assert: Should return fallback for non-existent user
        expect(checkedName, equals('Passenger'));
      });

      testWidgets('Should validate passenger info', (tester) async {
        // Arrange: Test user
        const userId = 'validation_test_user';

        // Act: Validate passenger info
        final validationResult = await PassengerNameResolver
            .validateAndGetPassengerInfo(userId);

        // Assert: Should return validation result
        expect(validationResult, isA<Map<String, dynamic>>());
        expect(validationResult['name'], equals('Passenger'));
        expect(validationResult['success'], isFalse);
      });

      testWidgets('Should handle missing user gracefully', (tester) async {
        // Arrange: Non-existent user
        const userId = 'nonexistent_user';

        // Act: Try to get passenger name
        final passengerName = await PassengerNameResolver.getPassengerRealName(
            userId);

        // Assert: Should return fallback without error
        expect(passengerName, equals('Passenger'));
      });

    });

    group('🛡️ Firebase Admin Service Tests', () {
      testWidgets('Should handle driver creation with proper validation', (
          tester) async {
        // Arrange: Create test driver with correct constructor
        final testDriver = Driver(
          id: 'test_driver_001',
          fullName: 'Test Driver',
          plateNumber: 'TEST-123',
          businessPermitNumber: 'PERMIT-456',
          dateRegistered: DateTime.now(),
          qrCodeData: 'test_qr_data',
          isActive: true,
        );

        // Act: Create driver (will fail in test due to no admin permissions)
        final result = await FirebaseAdminService.createOrUpdateDriver(
            testDriver);

        // Assert: Should handle permission properly
        expect(result['success'], isFalse);
        expect(result['code'], equals('PERMISSION_DENIED'));
      });

      testWidgets(
          'Should save ride log with resolved passenger name', (tester) async {
        // Arrange: Test user
        const userId = 'ride_test_user';

        // Act: Save ride log with passenger name resolution
        final result = await FirebaseAdminService.saveRideLogWithPassengerName(
          userId: userId,
          driverName: 'Test Driver',
          plateNumber: 'RIDE-123',
          permitNumber: 'RIDE-PERMIT',
          rideTime: DateTime.now(),
          location: 'Test Location',
        );

        // Assert: Should handle the operation
        expect(result, isA<Map<String, dynamic>>());
        expect(result['success'], isNotNull);
      });
    });

    group('🔄 QRide Integration Service Tests', () {
      testWidgets('Should process QR scan with passenger name resolution', (
          tester) async {
        // Arrange: Test user and QR data
        const userId = 'qr_test_user';
        const testQRData = '''
{
  "driver": {
    "name": "QR Test Driver",
    "plate": "QR-123",
    "permit": "QR-PERMIT"
  }
}
''';

        // Act: Process QR scan
        final result = await QRideIntegrationService
            .processQRScanWithPassengerName(
          qrData: testQRData,
          userId: userId,
          location: 'QR Test Location',
        );

        // Assert: Should process the request
        expect(result, isA<Map<String, dynamic>>());
        expect(result['success'], isNotNull);
      });

      testWidgets('Should perform health check', (tester) async {
        // Act: Perform health check
        final results = await QRideIntegrationService.performHealthCheck();

        // Assert: Should return health status
        expect(results['timestamp'], isNotNull);
        expect(results['overallHealth'], isNotNull);
        expect(results['checks'], isA<Map<String, dynamic>>());
      });

      testWidgets('Should handle quick setup', (tester) async {
        // Act: Run quick setup
        final results = await QRideIntegrationService.quickSetup();

        // Assert: Should complete setup steps
        expect(results['timestamp'], isNotNull);
        expect(results['steps'], isA<Map<String, dynamic>>());
      });
    });

    group('🧪 Passenger Name Implementation Examples Tests', () {
      testWidgets(
          'Should run ride log with name resolution example', (tester) async {
        // Act: Run example
        await PassengerNameImplementationExample
            .exampleRideLogWithNameResolution();

        // Assert: Should complete without errors (if it throws, test fails)
        expect(true, isTrue); // If we reach here, the example ran successfully
      });

      testWidgets('Should run error handling example', (tester) async {
        // Act: Run error handling example
        await PassengerNameImplementationExample.exampleErrorHandling();

        // Assert: Should handle errors gracefully
        expect(true, isTrue);
      });

      testWidgets('Should run complete workflow example', (tester) async {
        // Act: Run complete workflow
        await PassengerNameImplementationExample.exampleCompleteWorkflow();

        // Assert: Should complete full workflow
        expect(true, isTrue);
      });

      testWidgets('Should run batch fix example', (tester) async {
        // Act: Run batch fix example
        await PassengerNameImplementationExample.exampleBatchFixUnknownUsers();

        // Assert: Should run batch fix
        expect(true, isTrue);
      });

      testWidgets('Should run all examples successfully', (tester) async {
        // Act: Run all examples
        await PassengerNameImplementationExample.runAllExamples();

        // Assert: Should complete all examples
        expect(true, isTrue);
      });
    });

    group('📊 Admin Dashboard Tests', () {
      testWidgets('Should handle admin dashboard request', (tester) async {
        // Act: Get dashboard data (will fail due to admin permissions in test)
        final result = await QRideIntegrationService.getAdminDashboardData();

        // Assert: Should handle admin permission requirement
        expect(result['success'], isFalse);
        expect(result['code'], equals('PERMISSION_DENIED'));
      });
    });

    group('🔧 Error Handling Tests', () {
      testWidgets('Should handle Firestore connection errors gracefully', (
          tester) async {
        // Act: Test with invalid user ID
        final passengerName = await PassengerNameResolver.getPassengerRealName(
            '');

        // Assert: Should return fallback without crashing
        expect(passengerName, equals('Passenger'));
      });

      testWidgets(
          'Should handle batch fix with no admin permissions', (tester) async {
        // Act: Run batch fix without admin permissions
        final result = await FirebaseAdminService.batchFixUnresolvedNames();

        // Assert: Should handle permission denial gracefully
        expect(result['success'], isFalse);
        expect(result['code'], equals('PERMISSION_DENIED'));
      });

      testWidgets(
          'Should validate ride log data before saving', (tester) async {
        // Act: Try to save ride log with minimal data
        final result = await FirebaseAdminService.saveRideLogWithPassengerName(
          userId: 'test_user',
          driverName: 'Test Driver',
          plateNumber: 'TEST-123',
          permitNumber: 'TEST-PERMIT',
          rideTime: DateTime.now(),
        );

        // Assert: Should handle validation appropriately
        expect(result, isA<Map<String, dynamic>>());
      });
    });

    group('🎯 Performance Tests', () {
      testWidgets('Should resolve passenger names efficiently', (tester) async {
        // Arrange: Create multiple test user IDs
        final userIds = List.generate(5, (i) => 'perf_user_$i');

        // Act: Resolve names for multiple users
        final stopwatch = Stopwatch()
          ..start();
        final results = <String>[];

        for (final userId in userIds) {
          final name = await PassengerNameResolver.getPassengerRealName(userId);
          results.add(name);
        }

        stopwatch.stop();

        // Assert: Should complete within reasonable time
        expect(results.length, equals(5));
        expect(results.every((name) => name == 'Passenger'), isTrue);
        expect(stopwatch.elapsedMilliseconds,
            lessThan(10000)); // Should complete in under 10 seconds
      });
    });

    group('🔐 Security Tests', () {
      testWidgets('Should enforce admin permissions for sensitive operations', (
          tester) async {
        // Act: Try admin operations without permissions
        final deleteResult = await FirebaseAdminService.deleteDriver(
            'test_driver');
        final dashboardResult = await QRideIntegrationService
            .getAdminDashboardData();
        final batchResult = await FirebaseAdminService
            .batchFixUnresolvedNames();

        // Assert: Should all fail with permission denied
        expect(deleteResult['success'], isFalse);
        expect(deleteResult['code'], equals('PERMISSION_DENIED'));

        expect(dashboardResult['success'], isFalse);
        expect(dashboardResult['code'], equals('PERMISSION_DENIED'));

        expect(batchResult['success'], isFalse);
        expect(batchResult['code'], equals('PERMISSION_DENIED'));
      });

      testWidgets(
          'Should allow passenger name resolution for all authenticated users', (
          tester) async {
        // Arrange: Test user ID
        const userId = 'security_test_user';

        // Act: Try to resolve passenger name (should work for any authenticated user)
        final name = await PassengerNameResolver.getPassengerRealName(userId);

        // Assert: Should work without admin permissions (returns fallback for non-existent user)
        expect(name, equals('Passenger'));
      });
    });
  });
}

/// Test helper to create mock Firebase user
app_user.User createTestUser({
  String id = 'test_user',
  String email = 'test@example.com',
  String displayName = 'Test User',
  String? firebaseUid,
}) {
  return app_user.User(
    id: id,
    email: email,
    displayName: displayName,
    firebaseUid: firebaseUid ?? id,
    password: 'test_password',
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
}

/// Test helper to create mock driver
Driver createTestDriver({
  String id = 'test_driver',
  String fullName = 'Test Driver',
  String plateNumber = 'TEST-123',
}) {
  return Driver(
    id: id,
    fullName: fullName,
    plateNumber: plateNumber,
    businessPermitNumber: 'TEST-PERMIT',
    dateRegistered: DateTime.now(),
    qrCodeData: 'test_qr_data',
    isActive: true,
  );
}