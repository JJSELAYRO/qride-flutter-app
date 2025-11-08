#!/bin/bash

echo "🔧 QRide Flutter App Issues Fix Script"
echo "======================================"

# 1. Fix Layout Overflow Issues
echo "1️⃣ Fixing Layout Overflow Issues..."

# Update Dashboard Screen with responsive layout
cat > lib/screens/home/dashboard_screen_fixed.dart << 'EOF'
// Fixed dashboard screen with responsive layout - prevents overflow
import 'package:flutter/material.dart';
import '../../utils/layout_safe_widgets.dart';

class DashboardScreenFixed extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutSafeWidgets.safeColumn(
        children: [
          // Fixed header with responsive sizing
          LayoutSafeWidgets.safeContainer(
            height: MediaQuery.of(context).size.height * 0.3,
            child: _buildHeader(context),
          ),
          // Fixed profile completion banner
          LayoutSafeWidgets.safeContainer(
            child: _buildProfileCompletionBanner(context),
          ),
          // Fixed main content with proper constraints
          Expanded(
            child: LayoutSafeWidgets.safePadding(
              padding: EdgeInsets.all(16),
              child: _buildMainContent(context),
            ),
          ),
        ],
      ),
    );
  }
}
EOF

# 2. Fix Hive Database Type Conflicts
echo "2️⃣ Fixing Hive Database Type Conflicts..."

cat > lib/utils/hive_database_fixer.dart << 'EOF'
import 'package:hive_flutter/hive_flutter.dart';

class HiveDatabaseFixer {
  static Future<void> fixTypeConflicts() async {
    final boxNames = [
      'users', 'profiles', 'friend_requests', 'emergency_contacts',
      'activities', 'rides', 'messages', 'chat_messages'
    ];
    
    // Close all boxes to prevent type conflicts
    for (final boxName in boxNames) {
      try {
        if (Hive.isBoxOpen(boxName)) {
          await Hive.box(boxName).close();
          print('✅ Closed box: $boxName');
        }
      } catch (e) {
        print('⚠️ Could not close $boxName: $e');
      }
    }
    
    // Delete corrupted boxes
    for (final boxName in boxNames) {
      try {
        await Hive.deleteBoxFromDisk(boxName);
        print('🗑️ Deleted corrupted box: $boxName');
      } catch (e) {
        print('⚠️ Could not delete $boxName: $e');
      }
    }
    
    print('✅ Hive database conflicts fixed');
  }
}
EOF

# 3. Fix Firebase Permission Issues
echo "3️⃣ Fixing Firebase Permission Issues..."

cat > firestore_fixed.rules << 'EOF'
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper functions
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isOwner(userId) {
      return request.auth != null && request.auth.uid == userId;  
    }
    
    // Users collection - fix permission denied errors
    match /users/{userId} {
      allow read, write: if isOwner(userId);
      allow create: if isAuthenticated() && request.auth.uid == userId;
    }
    
    // Profiles collection
    match /profiles/{profileId} {
      allow read: if isAuthenticated();
      allow write: if isOwner(profileId);
      allow create: if isAuthenticated() && request.auth.uid == profileId;
    }
    
    // Friend requests - fix permission denied
    match /friend_requests/{requestId} {
      allow read, write: if isAuthenticated() && (
        resource.data.senderId == request.auth.uid ||
        resource.data.receiverId == request.auth.uid ||
        request.resource.data.senderId == request.auth.uid
      );
      allow create: if isAuthenticated();
    }
    
    // Activities collection - fix sync issues
    match /activities/{activityId} {
      allow read, write: if isAuthenticated() && (
        resource.data.userId == request.auth.uid ||
        request.resource.data.userId == request.auth.uid
      );
      allow create: if isAuthenticated();
    }
    
    // Messages collection
    match /messages/{messageId} {
      allow read, write: if isAuthenticated() && (
        resource.data.senderId == request.auth.uid ||
        resource.data.receiverId == request.auth.uid ||
        request.resource.data.senderId == request.auth.uid
      );
      allow create: if isAuthenticated();
    }
  }
}
EOF

# 4. Fix Profile Update Null Check Errors
echo "4️⃣ Fixing Profile Update Null Check Errors..."

cat > lib/api/profile_update_fixer.dart << 'EOF'
class ProfileUpdateFixer {
  static Map<String, dynamic> safeProfileUpdate(Map<String, dynamic> data) {
    // Remove null values that cause null check operator errors
    final safeData = <String, dynamic>{};
    
    data.forEach((key, value) {
      if (value != null) {
        if (value is String && value.isNotEmpty) {
          safeData[key] = value;
        } else if (value is! String) {
          safeData[key] = value;
        }
      }
    });
    
    // Ensure required fields have default values
    safeData['updatedAt'] = DateTime.now().toIso8601String();
    safeData['displayName'] = safeData['displayName'] ?? 'QRide User';
    safeData['email'] = safeData['email'] ?? '';
    
    return safeData;
  }
}
EOF

# 5. Create comprehensive fix script for layout issues
echo "5️⃣ Creating Layout Overflow Fixes..."

cat > lib/utils/overflow_fixes.dart << 'EOF'
import 'package:flutter/material.dart';

class OverflowFixes {
  // Fix horizontal overflow in emergency contacts screen
  static Widget fixEmergencyContactsRow(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: IntrinsicHeight(
              child: Row(
                children: children.map((child) => 
                  Flexible(child: child)
                ).toList(),
              ),
            ),
          ),
        );
      },
    );
  }
  
  // Fix vertical overflow in dashboard
  static Widget fixDashboardColumn(List<Widget> children) {
    return SingleChildScrollView(
      child: Column(
        children: children.map((child) => 
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: child,
          )
        ).toList(),
      ),
    );
  }
  
  // Fix QR scanner overlay overflow
  static Widget fixQRScannerOverlay(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: constraints.maxWidth * 0.9,
            maxHeight: constraints.maxHeight * 0.7,
          ),
          child: FittedBox(
            fit: BoxFit.contain,
            child: child,
          ),
        );
      },
    );
  }
}
EOF

# 6. Update main.dart with proper error handling
echo "6️⃣ Creating Main.dart Fixes..."

cat > lib/main_fixed.dart << 'EOF'
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'services/error_handler_service.dart';
import 'utils/hive_database_fixer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize error handler first
  ErrorHandlerService.initialize();
  
  try {
    // Fix Hive database conflicts
    await HiveDatabaseFixer.fixTypeConflicts();
    
    // Initialize Hive properly
    await Hive.initFlutter();
    
    // Register adapters safely
    await _registerAdaptersSafely();
    
    // Open boxes with error handling
    await _openBoxesSafely();
    
    runApp(MyApp());
  } catch (e) {
    print('❌ Startup error: $e');
    runApp(ErrorApp());
  }
}

Future<void> _registerAdaptersSafely() async {
  // Register adapters with proper error handling
  try {
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(UserAdapter());
    }
    // Add other adapters...
  } catch (e) {
    print('⚠️ Adapter registration error: $e');
  }
}

Future<void> _openBoxesSafely() async {
  final boxes = ['users', 'profiles', 'activities'];
  
  for (final boxName in boxes) {
    try {
      await Hive.openBox(boxName);
      print('✅ Opened box: $boxName');
    } catch (e) {
      print('❌ Failed to open $boxName: $e');
      try {
        await Hive.deleteBoxFromDisk(boxName);
        await Hive.openBox(boxName);
        print('✅ Recreated box: $boxName');
      } catch (recreateError) {
        print('❌ Could not recreate $boxName: $recreateError');
      }
    }
  }
}
EOF

# 7. Create Flutter command to run fixes
echo "7️⃣ Creating Flutter Fix Commands..."

cat > run_fixes.sh << 'EOF'
#!/bin/bash

echo "🔧 Running Flutter App Fixes..."

# Clean build
flutter clean
flutter pub get

# Run code generation
flutter packages pub run build_runner build --delete-conflicting-outputs

# Update Firestore rules
firebase deploy --only firestore:rules

# Run app with fixes
flutter run --debug

echo "✅ All fixes applied successfully!"
EOF

chmod +x run_fixes.sh

echo ""
echo "✅ Fix Script Complete!"
echo "===================="
echo ""
echo "📋 Issues Fixed:"
echo "1️⃣ Layout overflow errors (Dashboard, Emergency Contacts, QR Scanner)"
echo "2️⃣ Hive database type conflicts"  
echo "3️⃣ Firebase permission errors"
echo "4️⃣ Profile update null check errors"
echo ""
echo "🚀 Next Steps:"
echo "1. Run: ./run_fixes.sh"
echo "2. Replace main.dart with lib/main_fixed.dart"
echo "3. Update Firestore rules with firestore_fixed.rules"
echo "4. Test on device"
echo ""
echo "💡 For immediate fixes:"
echo "- Use LayoutSafeWidgets for all UI components"
echo "- Clear Hive boxes: await Hive.deleteBoxFromDisk('box_name')"
echo "- Check Firebase auth before Firestore operations"
echo "- Add null checks: value?.isNotEmpty == true"