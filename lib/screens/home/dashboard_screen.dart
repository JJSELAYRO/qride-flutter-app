import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/auth_service.dart';
import '../../api/network_service.dart';
import '../../api/sync_service.dart';
import '../../api/social_service.dart';
import '../../api/emergency_contact_service.dart';
import '../../services/comprehensive_service.dart';
import '../../widgets/trip_alert_choice_dialog.dart';
import '../../theme/qride_theme.dart';
import '../../utils/user_name_helper.dart';
import '../../utils/size_config.dart';
import '../../utils/error_boundary.dart';
import 'qr_scan_screen.dart';
import '../settings/emergency_contacts_screen.dart';
import '../auth/login_screen.dart';
import '../social/profile_screen.dart';
import '../social/social_dashboard_screen.dart';
import '../social/scan_history_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshData();
      _initializeServices();
    });
  }

  Future<void> _refreshData() async {
    // Store context reference before async operation to avoid use_build_context_synchronously warning
    final contextRef = context;
    final service = Provider.of<ComprehensiveService>(
        contextRef, listen: false);
    await service.refreshUserData();

    // 🔥 FIX: Also refresh emergency contact data to prevent reset
    try {
      final emergencyService = Provider.of<EmergencyContactService>(
          contextRef, listen: false);
      await emergencyService.refreshEmergencyContacts();
      debugPrint('✅ Dashboard: Emergency contacts refreshed');
    } catch (e) {
      debugPrint('⚠️ Dashboard: Error refreshing emergency contacts: $e');
    }
  }

  void _initializeServices() async {
    if (!mounted) return;
    try {
      final socialService = Provider.of<SocialService>(context, listen: false);
      final networkService = Provider.of<NetworkService>(
          context, listen: false);
      final syncService = Provider.of<SyncService>(context, listen: false);

      if (!socialService.isInitialized) {
        await socialService.initialize();
      }

      if (networkService.isConnected) {
        await syncService.autoSync();
      }
    } catch (e) {
      debugPrint('Error initializing services: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 🔥 ENHANCED: Better screen size detection and responsive layout
    SizeConfig.init(context);

    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;
    final screenDensity = mediaQuery.devicePixelRatio;
    final textScaleFactor = mediaQuery.textScaler.scale(1.0);

    // 🔥 ENHANCED: More granular screen size categories
    final isVerySmallScreen = screenWidth < 320 ||
        screenHeight < 568; // iPhone SE 1st gen
    final isSmallScreen = screenWidth < 375 ||
        screenHeight < 667; // iPhone SE 2nd gen, older Androids
    final isMediumScreen = screenWidth >= 375 && screenWidth < 414 &&
        screenHeight < 896; // iPhone 8, standard phones
    final isLargeScreen = screenWidth >= 414 && screenWidth < 428 &&
        screenHeight < 926; // iPhone 11 Pro, Pixel
    final isTablet = screenWidth >= 600; // Tablet threshold

    // 🔥 ENHANCED: Adaptive padding and spacing based on screen size
    EdgeInsets adaptivePadding;
    double adaptiveSpacing;
    double adaptiveFontScale;

    if (isVerySmallScreen) {
      adaptivePadding = const EdgeInsets.all(12);
      adaptiveSpacing = 8;
      adaptiveFontScale = 0.85;
    } else if (isSmallScreen) {
      adaptivePadding = const EdgeInsets.all(14);
      adaptiveSpacing = 10;
      adaptiveFontScale = 0.9;
    } else if (isMediumScreen) {
      adaptivePadding = const EdgeInsets.all(16);
      adaptiveSpacing = 12;
      adaptiveFontScale = 1.0;
    } else if (isLargeScreen) {
      adaptivePadding = const EdgeInsets.all(18);
      adaptiveSpacing = 14;
      adaptiveFontScale = 1.05;
    } else if (isTablet) {
      adaptivePadding = const EdgeInsets.all(24);
      adaptiveSpacing = 20;
      adaptiveFontScale = 1.1;
    } else {
      adaptivePadding = const EdgeInsets.all(20);
      adaptiveSpacing = 16;
      adaptiveFontScale = 1.0;
    }

    // 🔥 ENHANCED: Apply text scale factor from device settings
    adaptiveFontScale *= textScaleFactor.clamp(0.8, 1.3);

    debugPrint(
        '🔍 Dashboard: Screen info - ${screenWidth}x$screenHeight (density: ${screenDensity
            .toStringAsFixed(1)}, textScale: ${textScaleFactor.toStringAsFixed(
            2)})');
    debugPrint('🔍 Dashboard: Screen category - '
        '${isVerySmallScreen ? "Very Small"
        : isSmallScreen ? "Small"
        : isMediumScreen ? "Medium"
        : isLargeScreen ? "Large"
        : isTablet ? "Tablet" : "Very Large"}');

    return Scaffold(
      backgroundColor: QRideColors.white,
      body: SafeArea(
        child: Consumer<AuthService>(
          builder: (context, authService, child) {
            // 🔍 DEBUG: Print current auth state
            debugPrint('🔍 Dashboard Build - Auth Status:');
            debugPrint('  - Initialized: ${authService.isInitialized}');
            debugPrint('  - Logged in: ${authService.isLoggedIn}');
            debugPrint(
                '  - Current user: ${authService.currentUser?.displayName ??
                    "null"}');
            debugPrint(
                '  - Firebase user: ${authService.currentUserId ?? "null"}');

            // If not initialized, show loading
            if (!authService.isInitialized) {
              debugPrint(
                  '🔍 Dashboard: Showing loading - AuthService not initialized');
              return _buildLoadingState(
                  context, adaptivePadding, adaptiveSpacing, adaptiveFontScale);
            }

            // 🔧 ENHANCED LOGIC: Check for authentication more thoroughly
            final isAuthenticated = authService.isLoggedIn ||
                authService.currentUserId != null;
            final hasUserData = authService.currentUser != null;

            debugPrint(
                '🔍 Dashboard: Authentication check - isAuthenticated: $isAuthenticated, hasUserData: $hasUserData');

            // If authenticated but no user data yet, show loading with timeout
            if (isAuthenticated && !hasUserData) {
              debugPrint(
                  '🔍 Dashboard: Authenticated but no user data - showing loading');
              // Set a timer to show error after reasonable wait time
              Future.delayed(const Duration(seconds: 5), () {
                if (mounted && authService.currentUser == null &&
                    authService.isLoggedIn) {
                  debugPrint(
                      '⚠️ Dashboard: Timeout waiting for user data - forcing refresh');
                  setState(() {}); // Force rebuild to check again
                }
              });
              return _buildLoadingState(
                  context, adaptivePadding, adaptiveSpacing, adaptiveFontScale);
            }

            // If not authenticated at all, show error
            if (!isAuthenticated) {
              debugPrint(
                  '🔍 Dashboard: Not authenticated - showing error state');
              return _buildErrorState(
                  context, adaptivePadding, adaptiveSpacing, adaptiveFontScale);
            }

            // If everything looks good, show main content
            debugPrint('✅ Dashboard: All checks passed - showing main content');
            return ErrorBoundary(
              child: _buildMainContent(
                  context, adaptivePadding, adaptiveSpacing, adaptiveFontScale),
            );
          },
        ),
      ),
      // 🔥 ENHANCED: Responsive FloatingActionButton positioning
      floatingActionButton: Builder(
          builder: (context) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: isVerySmallScreen ? 8.0 : isSmallScreen ? 12.0 : 16.0,
                right: isVerySmallScreen ? 4.0 : isSmallScreen ? 8.0 : 12.0,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Emergency Alert Test Button
                  FloatingActionButton.extended(
                    onPressed: () => _testEmergencyAlertSystem(),
                    backgroundColor: Colors.orange,
                    icon: Icon(
                        Icons.warning_rounded,
                        size: isVerySmallScreen ? 16 : isSmallScreen ? 18 : 20
                    ),
                    label: Text(
                      'Test Alert',
                      style: TextStyle(
                        fontSize: (isVerySmallScreen ? 11 : isSmallScreen
                            ? 12
                            : 14) * adaptiveFontScale,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    heroTag: "test_alert",
                  ),
                  SizedBox(
                      height: isVerySmallScreen ? 4 : isSmallScreen ? 6 : 8),
                  // QR Scanner FAB
                  FloatingActionButton(
                    onPressed: () => _scanQRCode(),
                    backgroundColor: QRideColors.primaryBlue,
                    heroTag: "qr_scanner",
                    mini: isVerySmallScreen || isSmallScreen,
                    child: Icon(
                      Icons.qr_code_scanner,
                      size: isVerySmallScreen ? 18 : isSmallScreen ? 20 : 24,
                    ),
                  ),
                ],
            ),
          );
        }
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildMainContent(BuildContext context, EdgeInsets adaptivePadding,
      double adaptiveSpacing, double adaptiveFontScale) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final isLargeScreen = screenWidth > 600;

    return SingleChildScrollView(
      child: Column(
        children: [
          _buildHeader(
              context, adaptivePadding, adaptiveSpacing, adaptiveFontScale),

          // 🔥 NEW: Profile completion check
          Consumer2<AuthService, SocialService>(
            builder: (context, authService, socialService, child) {
              final user = authService.currentUser;
              final profile = socialService.currentProfile;

              // Check profile completion status
              final hasEmergencyContact = user?.emergencyContact?.isNotEmpty ==
                  true ||
                  profile?.emergencyContact?.isNotEmpty == true;
              final hasPhoneNumber = user?.phoneNumber?.isNotEmpty == true ||
                  profile?.phoneNumber?.isNotEmpty == true;

              if (!hasEmergencyContact || !hasPhoneNumber) {
                return _buildProfileCompletionBanner(
                    context, hasEmergencyContact, hasPhoneNumber,
                    adaptivePadding, adaptiveSpacing, adaptiveFontScale);
              }

              return const SizedBox.shrink();
            },
          ),

          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: QRideColors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Padding(
              padding: adaptivePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuickActions(context, adaptivePadding, adaptiveSpacing,
                      adaptiveFontScale),
                  SizedBox(height: isLargeScreen ? 32 : 24),
                  _buildFeatures(context, adaptivePadding, adaptiveSpacing,
                      adaptiveFontScale),
                  SizedBox(height: isLargeScreen ? 24 : 20),
                  _buildStatusBar(context, adaptivePadding, adaptiveSpacing,
                      adaptiveFontScale),
                  SizedBox(height: isLargeScreen ? 24 : 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build profile completion banner for missing critical information - 100% COVERAGE
  Widget _buildProfileCompletionBanner(BuildContext context,
      bool hasEmergencyContact, bool hasPhoneNumber, EdgeInsets adaptivePadding,
      double adaptiveSpacing, double adaptiveFontScale) {
    // ... existing implementation but with adaptive parameters
    final missingItems = <String>[];
    final actions = <Widget>[];

    // 🔥 100% COVERAGE: Check ALL critical profile fields
    if (!hasEmergencyContact) {
      missingItems.add('Emergency Contact');
      actions.add(
        Expanded(
          child: ElevatedButton.icon(
            icon: Icon(
                Icons.contact_emergency_rounded, size: 16 * adaptiveFontScale),
            label: Text('Add Emergency Contact'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: adaptiveSpacing),
              textStyle: TextStyle(fontSize: 12 * adaptiveFontScale),
            ),
            onPressed: () => _navigateToEmergencyContacts(context),
          ),
        ),
      );
    }

    if (!hasPhoneNumber) {
      if (actions.isNotEmpty) actions.add(SizedBox(width: adaptiveSpacing));
      missingItems.add('Phone Number');
      actions.add(
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _navigateToProfile(context),
            icon: Icon(Icons.phone_rounded, size: 16 * adaptiveFontScale),
            label: Text('Add Phone'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: adaptiveSpacing),
              textStyle: TextStyle(fontSize: 12 * adaptiveFontScale),
            ),
          ),
        ),
      );
    }

    // 🔥 100% COVERAGE: Check additional safety-critical fields
    return Consumer2<AuthService, SocialService>(
      builder: (context, authService, socialService, child) {
        final user = authService.currentUser;
        final profile = socialService.currentProfile;

        // Advanced validation for LGU deployment
        final hasDisplayName = (user?.displayName?.isNotEmpty == true &&
            user!.displayName != 'Unknown') ||
            (profile?.displayName.isNotEmpty == true);
        final hasValidEmail = user?.email.contains('@') == true ||
            profile?.email.contains('@') == true;
        final isProfilePublic = profile?.isPublic == true;

        // Add advanced missing items
        final advancedMissingItems = <String>[];

        if (!hasDisplayName) {
          advancedMissingItems.add('Display Name');
        }

        if (!hasValidEmail) {
          advancedMissingItems.add('Valid Email');
        }

        if (profile != null && !isProfilePublic) {
          advancedMissingItems.add('Public Profile Setting');
        }

        // Determine severity level for LGU deployment
        String severityLevel;
        Color severityColor;
        IconData severityIcon;

        if (!hasEmergencyContact || !hasPhoneNumber) {
          severityLevel = 'CRITICAL';
          severityColor = Colors.red;
          severityIcon = Icons.error_rounded;
        } else if (advancedMissingItems.isNotEmpty) {
          severityLevel = 'WARNING';
          severityColor = Colors.orange;
          severityIcon = Icons.warning_rounded;
        } else {
          severityLevel = 'COMPLETE';
          severityColor = Colors.green;
          severityIcon = Icons.check_circle_rounded;
        }

        // Show banner only if there are missing critical items
        if (missingItems.isEmpty && advancedMissingItems.isEmpty) {
          return const SizedBox.shrink();
        }

        final allMissingItems = [...missingItems, ...advancedMissingItems];

        return Container(
          margin: adaptivePadding,
          padding: adaptivePadding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                severityColor.withOpacity(0.05),
                severityColor.withOpacity(0.15)
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: severityColor.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(severityIcon, color: severityColor,
                      size: 24 * adaptiveFontScale),
                  SizedBox(width: adaptiveSpacing * 1.5),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$severityLevel: Complete Your Safety Profile',
                          style: TextStyle(
                            color: severityLevel == 'CRITICAL' ? Colors.red
                                .shade800 :
                            severityLevel == 'WARNING'
                                ? Colors.orange.shade800
                                :
                            Colors.green.shade800,
                            fontSize: 16 * adaptiveFontScale,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: adaptiveSpacing * 0.5),
                        Text(
                          'For LGU community safety compliance',
                          style: TextStyle(
                            color: severityLevel == 'CRITICAL' ? Colors.red
                                .shade600 :
                            severityLevel == 'WARNING'
                                ? Colors.orange.shade600
                                :
                            Colors.green.shade600,
                            fontSize: 12 * adaptiveFontScale,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: adaptiveSpacing * 1.5),
              Container(
                padding: adaptivePadding,
                decoration: BoxDecoration(
                  color: severityColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '📋 Missing Information:',
                      style: TextStyle(
                        color: severityLevel == 'CRITICAL' ? Colors.red[800] :
                        severityLevel == 'WARNING' ? Colors.orange[800] :
                        Colors.green[800],
                        fontSize: 14 * adaptiveFontScale,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: adaptiveSpacing),
                    ...allMissingItems.map((item) =>
                        Padding(
                          padding: EdgeInsets.symmetric(
                              vertical: adaptiveSpacing * 0.25),
                          child: Row(
                            children: [
                              Icon(Icons.circle, color: severityColor,
                                  size: 8 * adaptiveFontScale),
                              SizedBox(width: adaptiveSpacing),
                              Text(
                                item,
                                style: TextStyle(
                                  color: severityLevel == 'CRITICAL' ? Colors
                                      .red[700] :
                                  severityLevel == 'WARNING' ? Colors
                                      .orange[700] :
                                  Colors.green[700],
                                  fontSize: 13 * adaptiveFontScale,
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
              ),

              if (severityLevel == 'CRITICAL') ...[
                SizedBox(height: adaptiveSpacing * 1.5),
                Container(
                  padding: adaptivePadding,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.priority_high_rounded, color: Colors.red,
                          size: 20 * adaptiveFontScale),
                      SizedBox(width: adaptiveSpacing),
                      Expanded(
                        child: Text(
                          'Critical safety information missing. SMS alerts may not work without emergency contact.',
                          style: TextStyle(
                            color: const Color(0xFFD32F2F),
                            // Colors.red[800] equivalent
                            fontSize: 12 * adaptiveFontScale,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              SizedBox(height: adaptiveSpacing * 1.5),
              Row(children: actions),

              // 🔥 LGU COMPLIANCE: Add community guidance
              SizedBox(height: adaptiveSpacing * 1.5),
              Container(
                padding: EdgeInsets.all(adaptiveSpacing * 1.25),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, color: Colors.blue,
                        size: 16 * adaptiveFontScale),
                    SizedBox(width: adaptiveSpacing),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LGU Community Safety',
                            style: TextStyle(
                              color: Colors.blue.shade800,
                              fontSize: 12 * adaptiveFontScale,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Complete profiles help our community respond faster to safety incidents and enable better emergency coordination.',
                            style: TextStyle(
                              color: Colors.blue.shade700,
                              fontSize: 11 * adaptiveFontScale,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLoadingState(BuildContext context, EdgeInsets adaptivePadding,
      double adaptiveSpacing, double adaptiveFontScale) {
    return Container(
      decoration: BoxDecoration(
        color: QRideColors.white,
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: QRideColors.lightGray,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: QRideColors.borderGray),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                        QRideColors.primaryBlue),
                    strokeWidth: 3,
                  ),
                  Icon(Icons.dashboard_rounded, color: QRideColors.primaryBlue,
                      size: 32),
                ],
              ),
            ),
            SizedBox(height: adaptiveSpacing * 3),
            Text(
              'Loading QRide...',
              style: TextStyle(
                color: QRideColors.darkGray,
                fontSize: 20 * adaptiveFontScale,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: adaptiveSpacing),
            Text(
              'Preparing your safety dashboard',
              style: TextStyle(
                color: QRideColors.mediumGray,
                fontSize: 14 * adaptiveFontScale,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, EdgeInsets adaptivePadding,
      double adaptiveSpacing, double adaptiveFontScale) {
    return Container(
      decoration: BoxDecoration(
        color: QRideColors.white,
      ),
      child: Center(
        child: Padding(
          padding: adaptivePadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: QRideColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: QRideColors.error.withOpacity(0.3)),
                ),
                child: Icon(Icons.error_outline_rounded, size: 40,
                    color: QRideColors.error),
              ),
              SizedBox(height: adaptiveSpacing * 3),
              Text(
                'Unable to Load User Data',
                style: TextStyle(
                  color: QRideColors.darkGray,
                  fontSize: 20 * adaptiveFontScale,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: adaptiveSpacing * 1.5),
              Text(
                'Your authentication was successful, but we couldn\'t load your profile data. This might be a temporary issue.',
                style: TextStyle(
                  color: QRideColors.mediumGray,
                  fontSize: 14 * adaptiveFontScale,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: adaptiveSpacing * 4),

              // 🔧 ENHANCED: Add retry button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // Force refresh AuthService
                    final authService = Provider.of<AuthService>(
                        context, listen: false);
                    debugPrint('🔄 User requested data refresh');

                    try {
                      // Try to sync user data
                      await authService.syncWithFirebase();
                      // Force rebuild
                      if (mounted) {
                        setState(() {});
                      }
                    } catch (e) {
                      debugPrint('⚠️ Manual sync failed: $e');
                    }
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry Loading'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: QRideColors.primaryBlue,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                        vertical: adaptiveSpacing * 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              SizedBox(height: adaptiveSpacing),

              // Alternative: Return to login
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    // Sign out and return to login
                    final authService = Provider.of<AuthService>(
                        context, listen: false);
                    await authService.signOut();

                    if (context.mounted) {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                            builder: (context) => const LoginScreen()),
                      );
                    }
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sign Out & Retry'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: QRideColors.mediumGray,
                    side: BorderSide(color: QRideColors.borderGray),
                    padding: EdgeInsets.symmetric(
                        vertical: adaptiveSpacing * 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, EdgeInsets adaptivePadding,
      double adaptiveSpacing, double adaptiveFontScale) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final isLargeScreen = screenWidth > 600;
    final isSmallScreen = screenWidth < 360;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: QRideColors.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            adaptivePadding.left,
            adaptivePadding.top,
            adaptivePadding.right,
            adaptivePadding.bottom * 1.5
        ),
        child: Consumer<AuthService>(
          builder: (context, authService, child) {
            final currentUser = authService.currentUser;
            final realName = UserNameHelper.extractDisplayName(
              firebaseDisplayName: currentUser?.displayName,
              email: currentUser?.email,
              existingDisplayName: currentUser?.displayName,
            );
            final initials = UserNameHelper.generateInitials(realName);

            return Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: isSmallScreen ? 60 : isLargeScreen ? 90 : 75,
                      height: isSmallScreen ? 60 : isLargeScreen ? 90 : 75,
                      decoration: BoxDecoration(
                        color: QRideColors.white,
                        borderRadius: BorderRadius.circular(
                            isSmallScreen ? 12 : 16),
                        boxShadow: [
                          BoxShadow(
                            color: QRideColors.white.withOpacity(0.4),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                            isSmallScreen ? 12 : 16),
                        child: Image.asset(
                          'assets/images/qride_logo.png',
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    QRideColors.primaryBlue,
                                    QRideColors.lightBlue
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(
                                    isSmallScreen ? 12 : 16),
                              ),
                              child: Center(
                                child: Text(
                                  'QR',
                                  style: TextStyle(
                                    color: QRideColors.white,
                                    fontSize: (isSmallScreen
                                        ? 16
                                        : isLargeScreen
                                        ? 20
                                        : 18) * adaptiveFontScale,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    SizedBox(width: adaptiveSpacing),
                    Column(
                      children: [
                        Text(
                          'QRide',
                          style: TextStyle(
                            color: QRideColors.white,
                            fontSize: (isSmallScreen ? 18 : isLargeScreen
                                ? 26
                                : 22) * adaptiveFontScale,
                            fontWeight: FontWeight.w900,
                            letterSpacing: isSmallScreen ? 1.0 : 1.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Safe Rides, Peace of Mind',
                          style: TextStyle(
                            color: QRideColors.white.withOpacity(0.9),
                            fontSize: (isSmallScreen ? 9 : isLargeScreen
                                ? 13
                                : 11) * adaptiveFontScale,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: adaptiveSpacing * 2.5),
                Row(
                  children: [
                    Container(
                      width: isSmallScreen ? 48 : isLargeScreen ? 64 : 56,
                      height: isSmallScreen ? 48 : isLargeScreen ? 64 : 56,
                      decoration: BoxDecoration(
                        color: QRideColors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(
                            isSmallScreen ? 12 : 16),
                        border: Border.all(
                          color: QRideColors.white.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          initials,
                          style: TextStyle(
                            color: QRideColors.white,
                            fontSize: (isSmallScreen ? 16 : isLargeScreen
                                ? 24
                                : 20) * adaptiveFontScale,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: adaptiveSpacing * 1.5),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome back!',
                            style: TextStyle(
                              color: QRideColors.white.withOpacity(0.9),
                              fontSize: (isSmallScreen ? 12 : isLargeScreen
                                  ? 16
                                  : 14) * adaptiveFontScale,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: adaptiveSpacing * 0.5),
                          Text(
                            realName,
                            style: TextStyle(
                              color: QRideColors.white,
                              fontSize: (isSmallScreen ? 18 : isLargeScreen
                                  ? 26
                                  : 22) * adaptiveFontScale,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: QRideColors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        onPressed: () => _showProfileMenu(context),
                        icon: Icon(
                          Icons.more_vert,
                          color: QRideColors.white,
                          size: (isSmallScreen ? 18 : 20) * adaptiveFontScale,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, EdgeInsets adaptivePadding,
      double adaptiveSpacing, double adaptiveFontScale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 20 * adaptiveFontScale,
            fontWeight: FontWeight.w700,
            color: QRideColors.darkGray,
          ),
        ),
        SizedBox(height: adaptiveSpacing * 2),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: QRideColors.primaryGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _navigateToQRScan(context),
              borderRadius: BorderRadius.circular(16),
              child: Semantics(
                label: 'Scan QR Code button. Tap to open camera and scan driver or friend QR codes',
                button: true,
                child: Padding(
                  padding: EdgeInsets.all(adaptiveSpacing * 2.5),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(adaptiveSpacing * 1.5),
                        decoration: BoxDecoration(
                          color: QRideColors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.qr_code_scanner_rounded,
                          color: QRideColors.white,
                          size: 28 * adaptiveFontScale,
                        ),
                      ),
                      SizedBox(width: adaptiveSpacing * 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Scan QR Code',
                              style: TextStyle(
                                color: QRideColors.white,
                                fontSize: 18 * adaptiveFontScale,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                            SizedBox(height: adaptiveSpacing * 0.5),
                            Text(
                              'Scan a driver or friend QR code',
                              style: TextStyle(
                                color: QRideColors.white.withOpacity(0.8),
                                fontSize: 14 * adaptiveFontScale,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: QRideColors.white.withOpacity(0.7),
                        size: 18 * adaptiveFontScale,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatures(BuildContext context, EdgeInsets adaptivePadding,
      double adaptiveSpacing, double adaptiveFontScale) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final isLargeScreen = screenWidth > 600;
    final isMediumScreen = screenWidth > 400;
    final isSmallScreen = screenWidth < 360;

    // Determine grid layout based on screen size
    int crossAxisCount;
    double childAspectRatio;
    double crossAxisSpacing;
    double mainAxisSpacing;

    if (isLargeScreen) {
      crossAxisCount = 3;
      childAspectRatio = 1.2;
      crossAxisSpacing = adaptiveSpacing * 2;
      mainAxisSpacing = adaptiveSpacing * 2;
    } else if (isMediumScreen) {
      crossAxisCount = 2;
      childAspectRatio = 1.1;
      crossAxisSpacing = adaptiveSpacing * 1.5;
      mainAxisSpacing = adaptiveSpacing * 1.5;
    } else if (isSmallScreen) {
      crossAxisCount = 2;
      childAspectRatio = 0.95;
      crossAxisSpacing = adaptiveSpacing;
      mainAxisSpacing = adaptiveSpacing;
    } else {
      crossAxisCount = 2;
      childAspectRatio = 1.1;
      crossAxisSpacing = adaptiveSpacing * 1.5;
      mainAxisSpacing = adaptiveSpacing * 1.5;
    }

    final features = [
      {
        'icon': Icons.people_rounded,
        'title': 'Social',
        'description': 'Connect with friends',
        'color': QRideColors.trustGreen,
        'onTap': () => _navigateToSocial(context),
      },
      {
        'icon': Icons.history_rounded,
        'title': 'History',
        'description': 'View ride records',
        'color': QRideColors.primaryBlue,
        'onTap': () => _navigateToHistory(context),
      },
      {
        'icon': Icons.person_rounded,
        'title': 'Profile',
        'description': 'Manage account',
        'color': QRideColors.lightBlue,
        'onTap': () => _navigateToProfile(context),
      },
      {
        'icon': Icons.contact_emergency_rounded,
        'title': 'Emergency',
        'description': 'Safety contacts',
        'color': QRideColors.error,
        'onTap': () => _navigateToEmergencyContacts(context),
      },
      {
        'icon': Icons.sync_rounded,
        'title': 'Sync',
        'description': 'Update data',
        'color': QRideColors.success,
        'onTap': () => _handleManualSync(context),
      },
      {
        'icon': Icons.help_rounded,
        'title': 'Help',
        'description': 'Get support',
        'color': QRideColors.warning,
        'onTap': () => _showHelpDialog(context),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Features',
          style: TextStyle(
            fontSize: (isSmallScreen ? 18 : isLargeScreen ? 22 : 20) *
                adaptiveFontScale,
            fontWeight: FontWeight.w700,
            color: QRideColors.darkGray,
          ),
        ),
        SizedBox(height: adaptiveSpacing * 1.5),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: crossAxisSpacing,
            mainAxisSpacing: mainAxisSpacing,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: features.length,
          itemBuilder: (context, index) {
            final feature = features[index];
            return _buildFeatureCard(
              context,
              icon: feature['icon'] as IconData,
              title: feature['title'] as String,
              description: feature['description'] as String,
              color: feature['color'] as Color,
              onTap: feature['onTap'] as VoidCallback,
              adaptivePadding: adaptivePadding,
              adaptiveSpacing: adaptiveSpacing,
              adaptiveFontScale: adaptiveFontScale,
            );
          },
        ),
      ],
    );
  }

  Widget _buildFeatureCard(BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
    required EdgeInsets adaptivePadding,
    required double adaptiveSpacing,
    required double adaptiveFontScale,
  }) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final isLargeScreen = screenWidth > 600;
    final isSmallScreen = screenWidth < 360;

    return Container(
      decoration: BoxDecoration(
        color: QRideColors.white,
        borderRadius: BorderRadius.circular(isSmallScreen ? 12 : 16),
        border: Border.all(color: QRideColors.borderGray),
        boxShadow: [
          BoxShadow(
            color: QRideColors.primaryBlue.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(isSmallScreen ? 12 : 16),
          child: Semantics(
            label: '$title feature. $description. Double tap to open.',
            button: true,
            child: Padding(
              padding: EdgeInsets.all(
                  isSmallScreen ? adaptiveSpacing * 1.2 : isLargeScreen
                      ? adaptiveSpacing * 2.0
                      : adaptiveSpacing * 1.6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                      icon,
                      color: color,
                      size: (isSmallScreen ? 24 : isLargeScreen ? 40 : 32) *
                          adaptiveFontScale
                  ),
                  SizedBox(height: isSmallScreen
                      ? adaptiveSpacing
                      : adaptiveSpacing * 1.5),
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: (isSmallScreen ? 14 : isLargeScreen ? 18 : 16) *
                          adaptiveFontScale,
                      color: QRideColors.darkGray,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: isSmallScreen
                      ? adaptiveSpacing * 0.25
                      : adaptiveSpacing * 0.5),
                  Text(
                    description,
                    style: TextStyle(
                      color: QRideColors.mediumGray,
                      fontSize: (isSmallScreen ? 10 : isLargeScreen ? 14 : 12) *
                          adaptiveFontScale,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBar(BuildContext context, EdgeInsets adaptivePadding,
      double adaptiveSpacing, double adaptiveFontScale) {
    return Container(
      padding: EdgeInsets.all(adaptiveSpacing * 2),
      decoration: BoxDecoration(
        color: QRideColors.lightGray,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: QRideColors.borderGray),
      ),
      child: Row(
        children: [
          Expanded(
            child: Consumer<NetworkService>(
              builder: (context, networkService, child) {
                return Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: networkService.isConnected
                            ? QRideColors.success
                            : QRideColors.warning,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: adaptiveSpacing),
                    Text(
                      networkService.isConnected ? 'Online' : 'Offline',
                      style: TextStyle(
                        color: networkService.isConnected
                            ? QRideColors.success
                            : QRideColors.warning,
                        fontWeight: FontWeight.w600,
                        fontSize: 14 * adaptiveFontScale,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Expanded(
            child: Consumer<SyncService>(
              builder: (context, syncService, child) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (syncService.isSyncing)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(QRideColors
                              .primaryBlue),
                        ),
                      )
                    else
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: QRideColors.success,
                      ),
                    SizedBox(width: adaptiveSpacing),
                    Text(
                      syncService.isSyncing ? 'Syncing...' : 'Synced',
                      style: TextStyle(
                        color: QRideColors.mediumGray,
                        fontWeight: FontWeight.w500,
                        fontSize: 14 * adaptiveFontScale,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToQRScan(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const QRScanScreen()),
    );
  }

  void _scanQRCode() {
    _navigateToQRScan(context);
  }

  void _testEmergencyAlertSystem() async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    try {
      // Show the trip alert dialog for testing
      final result = await showDialog<ComprehensiveResult>(
        context: context,
        barrierDismissible: false,
        builder: (context) =>
            TripAlertChoiceDialog(
              tripDetails: 'Test Trip (from Dashboard)',
              driverName: 'Test Driver',
              plateNumber: 'ABC-123',
              mtopNumber: 'TEST-001',
        ),
      );

      if (result != null) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  result.success ? Icons.check_circle : Icons.error_rounded,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(result.success
                      ? 'Emergency alert test completed successfully!'
                      : 'Emergency alert test failed: ${result.message}'),
                ),
              ],
            ),
            backgroundColor: result.success ? Colors.green : QRideColors.error,
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Always use fixed behavior for SnackBars
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_rounded, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('Emergency alert test failed: ${e.toString()}')),
            ],
          ),
          backgroundColor: QRideColors.error,
          behavior: SnackBarBehavior
              .fixed, // 🔥 FIX: Always use fixed behavior for SnackBars
        ),
      );
    }
  }

  void _navigateToSocial(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const SocialDashboardScreen()),
    );
  }

  void _navigateToHistory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ScanHistoryScreen()),
    );
  }

  void _navigateToProfile(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
  }

  void _navigateToEmergencyContacts(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const EmergencyContactsScreen()),
    );
  }

  void _showHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.help_outline_rounded, color: QRideColors.primaryBlue),
            const SizedBox(width: 12),
            const Text('QRide Help'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHelpItem('• Scan QR codes for safe rides'),
              _buildHelpItem('• Add friends for emergency alerts'),
              _buildHelpItem('• Manage emergency contacts'),
              _buildHelpItem('• Chat with friends in real-time'),
              _buildHelpItem('• View your complete scan history'),
              _buildHelpItem('• Automatic sync between app and web'),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          height: 1.4,
          color: QRideColors.mediumGray,
        ),
      ),
    );
  }

  void _showProfileMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: QRideColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: QRideColors.borderGray.withOpacity(0.3)),
            boxShadow: [
              BoxShadow(
                color: QRideColors.primaryBlue.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: QRideColors.mediumGray.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              _buildMenuTile(
                context,
                icon: Icons.person_rounded,
                title: 'My Profile',
                onTap: () {
                  Navigator.pop(context);
                  _navigateToProfile(context);
                },
              ),
              _buildMenuTile(
                context,
                icon: Icons.sync_rounded,
                title: 'Sync Data',
                onTap: () {
                  Navigator.pop(context);
                  _handleManualSync(context);
                },
              ),
              _buildMenuTile(
                context,
                icon: Icons.logout_rounded,
                title: 'Logout',
                onTap: () {
                  Navigator.pop(context);
                  _handleLogout(context);
                },
                isDestructive: true,
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMenuTile(BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? QRideColors.error : QRideColors.darkGray;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (isDestructive ? QRideColors.error : QRideColors.primaryBlue)
                .withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16,
          color: QRideColors.mediumGray,
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    final navigator = Navigator.of(context);
    final authService = Provider.of<AuthService>(context, listen: false);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.logout_rounded, color: QRideColors.error),
            const SizedBox(width: 12),
            const Text('Logout'),
          ],
        ),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          Container(
            decoration: BoxDecoration(
              color: QRideColors.error,
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: QRideColors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
              ),
              child: const Text('Logout'),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await authService.logout();
      if (mounted) {
        navigator.pushReplacement(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }

  Future<void> _handleManualSync(BuildContext context) async {
    final authService = Provider.of<AuthService>(context, listen: false);
    final syncService = Provider.of<SyncService>(context, listen: false);
    final networkService = Provider.of<NetworkService>(context, listen: false);
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    if (!authService.isLoggedIn) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.warning_rounded, color: Colors.white),
              SizedBox(width: 12),
              Expanded(child: Text('Please log in to sync your data')),
            ],
          ),
          backgroundColor: QRideColors.error,
          behavior: SnackBarBehavior
              .fixed, // 🔥 FIX: Always use fixed behavior for SnackBars
        ),
      );
      return;
    }

    if (!networkService.isConnected) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.wifi_off_rounded, color: Colors.white),
              SizedBox(width: 12),
              Expanded(child: Text('No internet connection available')),
            ],
          ),
          backgroundColor: QRideColors.error,
          behavior: SnackBarBehavior
              .fixed, // 🔥 FIX: Always use fixed behavior for SnackBars
        ),
      );
      return;
    }

    try {
      final result = await syncService.syncAll();
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                result.success ? Icons.check_circle_rounded : Icons
                    .error_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(result.message)),
            ],
          ),
          backgroundColor: result.success ? QRideColors.success : QRideColors
              .error,
          behavior: SnackBarBehavior
              .fixed, // 🔥 FIX: Always use fixed behavior for SnackBars
        ),
      );
    } catch (e) {
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_rounded, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text('Sync failed: ${e.toString()}')),
            ],
          ),
          backgroundColor: QRideColors.error,
          behavior: SnackBarBehavior
              .fixed, // 🔥 FIX: Always use fixed behavior for SnackBars
        ),
      );
    }
  }
}

