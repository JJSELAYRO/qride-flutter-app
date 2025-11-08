
/// 🚨 EMERGENCY HOTFIX: Provider Rebuild Loop Prevention
/// 
/// This file contains emergency fixes to stop the infinite rebuild loop
/// caused by Provider state management issues.
/// 
/// Apply these fixes IMMEDIATELY to restore app functionality.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

/// Emergency wrapper to prevent Provider rebuild loops
class EmergencyProviderWrapper extends StatefulWidget {
  final Widget child;
  final List<SingleChildWidget> providers;

  const EmergencyProviderWrapper({
    super.key,
    required this.child,
    required this.providers,
  });

  @override
  State<EmergencyProviderWrapper> createState() =>
      _EmergencyProviderWrapperState();
}

class _EmergencyProviderWrapperState extends State<EmergencyProviderWrapper> {
  bool _initializationComplete = false;

  @override
  void initState() {
    super.initState();
    _delayedInitialization();
  }

  Future<void> _delayedInitialization() async {
    try {
      debugPrint(
          '🚨 EMERGENCY: Starting delayed initialization to prevent rebuild loop...');

      // Wait for Flutter to be fully ready and avoid immediate Provider access
      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        setState(() {
          _initializationComplete = true;
        });
      }

      debugPrint('✅ EMERGENCY: Delayed initialization completed');
    } catch (e) {
      debugPrint('❌ EMERGENCY: Initialization error: $e');
      // Set as complete anyway to prevent infinite loading
      if (mounted) {
        setState(() {
          _initializationComplete = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initializationComplete) {
      return const _EmergencyLoadingScreen();
    }

    return MultiProvider(
      providers: widget.providers,
      child: widget.child,
    );
  }
}

/// Emergency loading screen
class _EmergencyLoadingScreen extends StatelessWidget {
  const _EmergencyLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QRide Emergency Mode',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFFFF6B6B),
                Color(0xFFFF8E53),
                Color(0xFFFF6B6B),
              ],
            ),
          ),
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.healing,
                  size: 64,
                  color: Colors.white,
                ),
                SizedBox(height: 24),
                Text(
                  '🚨 Emergency Mode Active',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 16),
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
                SizedBox(height: 24),
                Text(
                  'Preventing rebuild loop...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'App will stabilize shortly',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 32),
                Text(
                  '⏰ Applying emergency fixes...',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Emergency service mixin to prevent rebuild loops
mixin EmergencyServiceMixin on ChangeNotifier {
  bool _emergencyMode = false;
  bool _isInitializing = false;

  /// Safe notifyListeners that prevents rebuild loops
  @override
  void notifyListeners() {
    if (_emergencyMode || _isInitializing) {
      debugPrint(
          '🔒 EMERGENCY: Notifications suppressed to prevent rebuild loop');
      return;
    }

    try {
      super.notifyListeners();
    } catch (e) {
      debugPrint('❌ EMERGENCY: Error in notifyListeners: $e');
      _emergencyMode = true;
    }
  }

  /// Start emergency initialization
  void startEmergencyInitialization() {
    _isInitializing = true;
    _emergencyMode = false;
  }

  /// Complete emergency initialization
  void completeEmergencyInitialization() {
    _isInitializing = false;
    _emergencyMode = false;

    // Now safe to notify
    try {
      super.notifyListeners();
    } catch (e) {
      debugPrint('❌ EMERGENCY: Final notification failed: $e');
      _emergencyMode = true;
    }
  }

  /// Check if in emergency mode
  bool get isEmergencyMode => _emergencyMode;

  /// Reset emergency state
  void resetEmergencyMode() {
    _emergencyMode = false;
    _isInitializing = false;
  }
}
