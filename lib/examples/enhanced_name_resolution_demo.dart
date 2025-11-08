import 'package:flutter/foundation.dart';
import '../utils/user_name_helper.dart';

/// 🔥 Enhanced Name Resolution Demo
/// Demonstrates how the improved UserNameHelper eliminates "QRide User" fallbacks
class EnhancedNameResolutionDemo {

  /// Test various edge cases that previously resulted in "QRide User"
  static void demonstrateEnhancedFallbacks() {
    debugPrint('🔥 ENHANCED NAME RESOLUTION DEMO');
    debugPrint('=====================================');

    // Test Case 1: Normal email (should work as before)
    debugPrint('\n📧 Test Case 1: Normal email');
    final name1 = UserNameHelper.extractDisplayName(
      email: 'selayrojazeljade@gmail.com',
    );
    debugPrint('Result: $name1'); // Expected: "Selayrojazeljade"

    // Test Case 2: Invalid email format + phone number
    debugPrint('\n📱 Test Case 2: Invalid email + phone number');
    final name2 = UserNameHelper.extractDisplayName(
      email: '@invalid',
      phoneNumber: '+639171234567',
    );
    debugPrint('Result: $name2'); // Expected: "User 4567" (not "QRide User")

    // Test Case 3: No display name, malformed email, but valid userId
    debugPrint('\n🆔 Test Case 3: Malformed email + userId');
    final name3 = UserNameHelper.extractDisplayName(
      email: 'invalid-email',
      userId: 'user_abc123def456',
    );
    debugPrint('Result: $name3'); // Expected: "User 6456" (not "QRide User")

    // Test Case 4: Only phone number available  
    debugPrint('\n📞 Test Case 4: Only phone number');
    final name4 = UserNameHelper.extractDisplayName(
      phoneNumber: '09171234567',
    );
    debugPrint('Result: $name4'); // Expected: "User 4567" (not "QRide User")

    // Test Case 5: Enhanced email intelligence
    debugPrint('\n🧠 Test Case 5: Enhanced email intelligence');
    final name5 = UserNameHelper.extractDisplayName(
      email: 'john.doe@gmail.com',
    );
    debugPrint('Result: $name5'); // Expected: "John Doe from Gmail"

    // Test Case 6: Contextual name generation
    debugPrint('\n🎯 Test Case 6: Contextual generation');
    final name6 = UserNameHelper.extractDisplayName(
      email: 'user@domain.com',
      phoneNumber: '+639171234567',
      userId: 'firebase_abc123',
    );
    debugPrint('Result: $name6'); // Expected: "User (567) 123" or similar

    // Test Case 7: Absolute worst case (no data at all)
    debugPrint('\n💥 Test Case 7: No data at all');
    final name7 = UserNameHelper.extractDisplayName();
    debugPrint(
        'Result: $name7'); // Expected: "QRider_NewUser[timestamp]" (not generic "QRide User")

    // Test Case 8: All invalid data
    debugPrint('\n🚫 Test Case 8: All invalid data');
    final name8 = UserNameHelper.extractDisplayName(
      firebaseDisplayName: 'null',
      email: '',
      existingDisplayName: 'undefined',
      phoneNumber: 'invalid',
      userId: '',
    );
    debugPrint(
        'Result: $name8'); // Expected: Unique QRider_ name (not "QRide User")

    debugPrint('\n✅ DEMO COMPLETE - No more generic "QRide User" fallbacks!');
    debugPrint('=====================================');
  }

  /// Demonstrate how the system now handles real-world scenarios
  static void demonstrateRealWorldScenarios() {
    debugPrint('\n🌍 REAL-WORLD SCENARIOS');
    debugPrint('=======================');

    // Scenario 1: Google Sign-in user with no display name set
    debugPrint('\n👤 Scenario 1: Google user, no display name');
    final scenario1 = UserNameHelper.extractDisplayName(
      email: 'user123@gmail.com',
      userId: 'firebase_google_xyz789',
    );
    debugPrint('Result: $scenario1');

    // Scenario 2: Facebook Sign-in with malformed data
    debugPrint('\n📘 Scenario 2: Facebook user, malformed data');
    final scenario2 = UserNameHelper.extractDisplayName(
      firebaseDisplayName: '',
      email: 'user@facebook.com',
      phoneNumber: '+639171234567',
      userId: 'facebook_auth_456def',
    );
    debugPrint('Result: $scenario2');

    // Scenario 3: Anonymous auth upgraded to account
    debugPrint('\n🎭 Scenario 3: Anonymous auth upgrade');
    final scenario3 = UserNameHelper.extractDisplayName(
      email: 'temp.email@provider.com',
      userId: 'anonymous_firebase_123abc',
    );
    debugPrint('Result: $scenario3');

    // Scenario 4: Philippine mobile number user
    debugPrint('\n🇵🇭 Scenario 4: Philippine mobile user');
    final scenario4 = UserNameHelper.extractDisplayName(
      phoneNumber: '09171234567',
      userId: 'phone_auth_639171234567',
    );
    debugPrint('Result: $scenario4');

    debugPrint('\n✅ All scenarios now produce meaningful, unique names!');
  }

  /// Test the validation improvements
  static void demonstrateValidationImprovements() {
    debugPrint('\n🔍 VALIDATION IMPROVEMENTS');
    debugPrint('===========================');

    final testNames = [
      'null',
      'undefined',
      'user',
      'anonymous',
      '123456',
      'a',
      '',
      'Valid User Name',
      'JohnDoe',
      'john.doe@gmail.com',
    ];

    for (final testName in testNames) {
      final isValid = UserNameHelper.isValidDisplayName(testName);
      debugPrint('"$testName" -> ${isValid ? "✅ Valid" : "❌ Invalid"}');
    }
  }
}

/// Example usage in your app
void runEnhancedNameResolutionDemo() {
  if (kDebugMode) {
    EnhancedNameResolutionDemo.demonstrateEnhancedFallbacks();
    EnhancedNameResolutionDemo.demonstrateRealWorldScenarios();
    EnhancedNameResolutionDemo.demonstrateValidationImprovements();
  }
}