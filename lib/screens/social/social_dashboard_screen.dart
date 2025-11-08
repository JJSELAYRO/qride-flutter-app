import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async' show Timer;
import '../../api/social_service.dart';
import '../../api/auth_service.dart';
import '../../services/comprehensive_service.dart';
import '../../models/friend_request.dart';
import '../../models/profile.dart';
import '../../theme/color_schemes.dart';
import 'profile_screen.dart';
import 'chat_screen.dart';
import '../home/qr_scan_screen.dart';

class SocialDashboardScreen extends StatefulWidget {
  const SocialDashboardScreen({super.key});

  @override
  State<SocialDashboardScreen> createState() => _SocialDashboardScreenState();
}

class _SocialDashboardScreenState extends State<SocialDashboardScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  bool _isRefreshing = false;
  Timer? _realTimeRefreshTimer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // 🔥 NEW: Add lifecycle observer for better refresh handling
    WidgetsBinding.instance.addObserver(this);

    _initializeSocialProfile();

    // 🔥 IMPROVED: Force refresh all social data when screen opens for real-time updates
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAllSocialDataOnInit();
    });

    // 🔥 NEW: Start real-time refresh timer
    _startRealTimeRefresh();
  }


  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // 🔥 NEW: Auto-refresh when app comes to foreground
    if (state == AppLifecycleState.resumed && mounted && !_isRefreshing) {
      debugPrint(
          '🔄 SocialDashboard: App resumed - auto-refreshing social data...');
      _refreshFriendRequests();
    }
  }

  /// 🔥 NEW: Start periodic real-time refresh for friend requests
  void _startRealTimeRefresh() {
    _realTimeRefreshTimer?.cancel();
    _realTimeRefreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted && !_isRefreshing) {
        _silentRefreshFriendRequests();
      }
    });
    debugPrint(
        '🔄 SocialDashboard: Started real-time refresh timer (5s interval)');
  }

  /// 🔥 NEW: Silent refresh that doesn't show loading indicators
  Future<void> _silentRefreshFriendRequests() async {
    try {
      final socialService = Provider.of<SocialService>(context, listen: false);
      final comprehensiveService = Provider.of<ComprehensiveService>(
          context, listen: false);

      // Silent refresh without UI indicators
      await Future.wait([
        socialService.refreshFriendRequests(),
        comprehensiveService.refreshSocialDataNow(),
      ]);

      debugPrint('✅ SocialDashboard: Silent real-time refresh completed');
    } catch (e) {
      debugPrint('⚠️ SocialDashboard: Silent refresh error: $e');
    }
  }

  /// 🔥 IMPROVED: Refresh all social data when screen opens for real-time friend updates
  Future<void> _refreshAllSocialDataOnInit() async {
    try {
      debugPrint(
          '🔄 SocialDashboard: Starting comprehensive social data refresh...');

      final socialService = Provider.of<SocialService>(context, listen: false);
      final comprehensiveService = Provider.of<ComprehensiveService>(
          context, listen: false);

      // 🔥 STEP 1: Initialize ComprehensiveService for messaging and real-time updates
      if (!comprehensiveService.isInitialized) {
        debugPrint('🔧 SocialDashboard: Initializing ComprehensiveService...');
        await comprehensiveService.initialize();
      }

      // 🔥 STEP 2: Force refresh social data immediately (no throttling)
      debugPrint('🔄 SocialDashboard: Force refreshing social data...');
      await comprehensiveService.refreshSocialDataNow();

      // 🔥 STEP 3: Initialize SocialService if needed
      if (!socialService.isInitialized) {
        debugPrint('🔧 SocialDashboard: Initializing SocialService...');
        await socialService.initialize();
      }

      // 🔥 STEP 4: Refresh friend requests from Firestore for real-time data
      debugPrint(
          '🔄 SocialDashboard: Refreshing friend requests from Firestore...');
      await socialService.refreshFriendRequests();

      // 🔥 STEP 5: Refresh comprehensive service user data for consistency
      await comprehensiveService.refreshUserData();

      debugPrint(
          '✅ SocialDashboard: All social data refreshed successfully for real-time updates');
      debugPrint('   SocialService Friends: ${socialService.friends.length}');
      debugPrint(
          '   ComprehensiveService Friends: ${comprehensiveService.friends
              .length}');
      debugPrint('   Friend Requests: ${socialService.friendRequests.length}');
    } catch (e) {
      debugPrint('⚠️ SocialDashboard: Error refreshing social data: $e');
    }
  }

  /// 🔥 IMPROVED: Manual refresh with comprehensive service integration
  Future<void> _refreshFriendRequests() async {
    if (_isRefreshing) return;

    _isRefreshing = true;
    try {
      final socialService = Provider.of<SocialService>(context, listen: false);
      final comprehensiveService = Provider.of<ComprehensiveService>(
          context, listen: false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      Theme
                          .of(context)
                          .colorScheme
                          .onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('Refreshing social data...'),
              ],
            ),
            backgroundColor: QRideColors.primaryGradient[0],
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Changed from floating to fixed
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }

      // 🔥 IMPROVED: Force comprehensive refresh with duplicate cleanup
      debugPrint('🔄 SocialDashboard: Starting comprehensive friend refresh...');

      // Step 1: Reset throttling for immediate refresh
      comprehensiveService.resetThrottlingStates();

      // Step 2: Force refresh both services for complete real-time sync
      await comprehensiveService.forceRefreshSocialData();
      await socialService.refreshFriendRequests();

      // Step 3: Additional comprehensive service refresh for consistency
      await comprehensiveService.refreshUserData();

      final friendsCount = socialService.friends.length;
      final comprehensiveFriendsCount = comprehensiveService.friends.length;

      debugPrint('✅ SocialDashboard: Refresh completed');
      debugPrint('   SocialService Friends: $friendsCount');
      debugPrint('   ComprehensiveService Friends: $comprehensiveFriendsCount');

      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text('✅ Social data refreshed! Friends: $friendsCount'),
              ],
            ),
            backgroundColor: QRideColors.successLight,
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Changed from floating to fixed
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ SocialDashboard: Refresh error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_rounded, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Refresh failed: $e')),
              ],
            ),
            backgroundColor: Theme
                .of(context)
                .colorScheme
                .error,
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Changed from floating to fixed
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      _isRefreshing = false;
    }
  }

  /// Ensure user has social profile when accessing social features
  Future<void> _initializeSocialProfile() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final socialService = Provider.of<SocialService>(context, listen: false);

      final currentUser = authService.currentUser;
      if (currentUser == null) return;

      // Initialize SocialService if needed
      if (!socialService.isInitialized) {
        await socialService.initialize();
      }

      // Check if user already has a social profile
      if (socialService.currentProfile != null) return;

      // Create better display name from user data
      String displayName = currentUser.displayName ?? '';

      // If display name is empty or generic, try to derive from email
      if (displayName.isEmpty || displayName == 'User' ||
          displayName.length < 2) {
        final email = currentUser.email;
        if (email.isNotEmpty && email.contains('@')) {
          String emailName = email.split('@')[0];
          emailName = emailName.replaceAll(RegExp(r'[0-9._]'), ' ').trim();
          if (emailName.isNotEmpty && emailName.length > 2) {
            // Capitalize each word properly
            displayName = emailName.split(' ').map((word) =>
            word.isNotEmpty ? '${word[0].toUpperCase()}${word
                .substring(1)
                .toLowerCase()}' : ''
            ).join(' ').trim();
          }
          if (displayName.isEmpty || displayName.length < 2) {
            displayName = email.split('@')[0];
          }
        } else {
          displayName = 'QRide User';
        }
      }

      // Create social profile automatically for friend features
      final result = await socialService.createProfile(
        displayName: displayName,
        email: currentUser.email,
        phoneNumber: currentUser.phoneNumber ?? '',
        emergencyContact: currentUser.emergencyContact ?? '',
        bio: 'Ready to connect safely on QRide!',
        isPublic: true,
      );

      if (result.success && mounted) {
        // Trigger rebuild to show the new profile capabilities
        setState(() {});
        debugPrint(
            '✅ SocialDashboard: Auto-created profile for $displayName');
      }
    } catch (e) {
      // Silently handle errors - user can try manual profile creation
      debugPrint('⚠️ SocialDashboard: Error initializing profile: $e');
    }
  }

  @override
  void dispose() {
    // 🔥 NEW: Remove lifecycle observer and cancel timer
    WidgetsBinding.instance.removeObserver(this);
    _realTimeRefreshTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.background,
      body: SafeArea(
        child: Column(
          children: [
            // Modern Header matching other screens
            _buildModernHeader(theme, colorScheme),

            // Tab Bar with modern styling
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.shadow.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: colorScheme.primary,
                unselectedLabelColor: colorScheme.onSurfaceVariant,
                indicatorColor: colorScheme.primary,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.tab,
                labelStyle: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: theme.textTheme.labelLarge,
                tabs: [
                  Tab(
                    icon: const Icon(Icons.group_rounded),
                    text: 'Friends',
                  ),
                  Tab(
                    icon: const Icon(Icons.notifications_active_rounded),
                    text: 'Requests',
                  ),
                  Tab(
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    text: 'Add Friends',
                  ),
                ],
              ),
            ),

            Expanded(
              child: Consumer<SocialService>(
                builder: (context, socialService, child) {
                  if (!socialService.isInitialized) {
                    return _buildLoadingState(theme, colorScheme);
                  }

                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildFriendsTab(theme, colorScheme, socialService),
                      _buildRequestsTab(theme, colorScheme, socialService),
                      _buildAddFriendsTab(theme, colorScheme),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds modern header matching QRScanScreen and ProfileScreen
  Widget _buildModernHeader(ThemeData theme, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        children: [
          // App Logo/Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: QRideColors.primaryGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.people_alt_rounded,
              color: colorScheme.onPrimary,
              size: 24,
            ),
          ),

          const SizedBox(width: 16),

          // Title with gradient text
          Expanded(
            child: ShaderMask(
              shaderCallback: (bounds) =>
                  LinearGradient(
                    colors: QRideColors.primaryGradient,
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ).createShader(bounds),
              child: Text(
                'Social Hub',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
            ),
          ),

          // Refresh Button
          Container(
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.primaryContainer.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: IconButton(
              onPressed: _refreshFriendRequests,
              icon: Icon(
                Icons.refresh_rounded,
                color: colorScheme.onPrimaryContainer,
                size: 20,
              ),
              tooltip: 'Refresh friend requests',
            ),
          ),

          const SizedBox(width: 8),

          // Profile Button
          Container(
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.primaryContainer.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: IconButton(
              onPressed: () => _navigateToProfile(context),
              icon: Icon(
                Icons.person_rounded,
                color: colorScheme.onPrimaryContainer,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(ThemeData theme, ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 60,
            height: 60,
            child: Stack(
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    colorScheme.primary,
                  ),
                  strokeWidth: 3,
                ),
                Center(
                  child: Icon(
                    Icons.people_rounded,
                    color: colorScheme.primary,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Loading Social Hub...',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onBackground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFriendsTab(ThemeData theme, ColorScheme colorScheme,
      SocialService socialService) {
    final friends = socialService.friends;

    // 🔥 NEW: Always show refresh guidance at the top
    return Column(
      children: [
        // 🔥 NEW: Prominent refresh guidance section
        Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                QRideColors.primaryGradient[0].withOpacity(0.1),
                QRideColors.primaryGradient[1].withOpacity(0.1),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: QRideColors.primaryGradient[0].withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: QRideColors.primaryGradient[0].withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.people_rounded,
                      color: QRideColors.primaryGradient[0],
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Friends (${friends.length})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onBackground,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          friends.isEmpty
                              ? 'No friends found - try refreshing'
                              : 'Tap refresh to update your friends list',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 🔥 PROMINENT: Large refresh button with animation
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: QRideColors.primaryGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: QRideColors.primaryGradient[0].withOpacity(
                              0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _refreshFriendRequests,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(Icons.refresh_rounded, size: 18),
                      label: Text(
                        'Refresh Friends',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              if (friends.isEmpty) ...[
                const SizedBox(height: 12),
                // Help text for empty state
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Try refreshing if you recently added friends or accepted friend requests.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        Expanded(
          child: friends.isEmpty
              ? _buildEmptyFriendsState(theme, colorScheme)
              : ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: friends.length,
            itemBuilder: (context, index) {
              final friend = friends[index];
              return _buildFriendCard(theme, colorScheme, friend);
            },
          ),
        ),
      ],
    );
  }

  /// 🔥 NEW: Better empty friends state with clear guidance
  Widget _buildEmptyFriendsState(ThemeData theme, ColorScheme colorScheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32.0),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery
              .of(context)
              .size
              .height * 0.6,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.shadow.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                Icons.group_add_rounded,
                size: 48,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Friends Yet',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Add friends to start building your safety network!',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildTipRow(theme, colorScheme, 'Scan their QR codes'),
                  const SizedBox(height: 8),
                  _buildTipRow(theme, colorScheme, 'Share your QR code'),
                  const SizedBox(height: 8),
                  _buildTipRow(theme, colorScheme, 'Accept friend requests'),
                  const SizedBox(height: 8),
                  _buildTipRow(theme, colorScheme, 'Tap refresh to update'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Action buttons
            Column(
              children: [
                SizedBox(
                  width: 200,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: QRideColors.primaryGradient,
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: QRideColors.primaryGradient[0].withOpacity(
                              0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: () => _tabController.animateTo(2),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.all(16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: Icon(Icons.person_add_alt_1_rounded),
                      label: Text(
                        'Add Friends',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                SizedBox(
                  width: 200,
                  child: OutlinedButton.icon(
                    onPressed: _refreshFriendRequests,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.primary,
                      padding: const EdgeInsets.all(16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      side: BorderSide(color: colorScheme.primary),
                    ),
                    icon: Icon(Icons.refresh_rounded),
                    label: Text(
                      'Refresh Friends',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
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

  Widget _buildTipRow(ThemeData theme, ColorScheme colorScheme, String text) {
    return Row(
      children: [
        Icon(
          Icons.check_circle_outline,
          size: 16,
          color: colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFriendCard(ThemeData theme, ColorScheme colorScheme,
      Profile friend) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(20),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: colorScheme.primary.withOpacity(0.3),
              width: 2,
            ),
          ),
          child: CircleAvatar(
            radius: 24,
            backgroundImage: friend.photoUrl != null
                ? NetworkImage(friend.photoUrl!)
                : null,
            backgroundColor: colorScheme.primaryContainer,
            child: friend.photoUrl == null
                ? Text(
              friend.initials,
              style: TextStyle(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            )
                : null,
          ),
        ),
        title: Text(
          friend.displayName,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (friend.bio?.isNotEmpty == true) ...[
              const SizedBox(height: 4),
              Text(
                friend.bio ?? '',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: QRideColors.successLight.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: QRideColors.successLight.withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_rounded,
                    size: 12,
                    color: QRideColors.successLight,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Verified',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: QRideColors.successLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        trailing: Container(
          decoration: BoxDecoration(
            color: colorScheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: Icon(
              Icons.chat_bubble_rounded,
              color: colorScheme.primary,
              size: 20,
            ),
            onPressed: () => _openChat(context, friend),
          ),
        ),
        onTap: () => _showFriendDetails(context, friend),
      ),
    );
  }

  Widget _buildRequestsTab(ThemeData theme, ColorScheme colorScheme,
      SocialService socialService) {
    final pendingRequests = socialService.getPendingRequests();
    final sentRequests = socialService.getSentRequests();

    return Column(
      children: [
        // Enhanced debug and refresh section
        Container(
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                QRideColors.primaryGradient[0].withOpacity(0.1),
                QRideColors.primaryGradient[1].withOpacity(0.1),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: QRideColors.primaryGradient[0].withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: QRideColors.primaryGradient[0].withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.sync_rounded,
                      color: QRideColors.primaryGradient[0],
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Friend Request Status',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onBackground,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Received: ${pendingRequests
                              .length} • Sent: ${sentRequests.length}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: QRideColors.primaryGradient[0].withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextButton.icon(
                      onPressed: _refreshFriendRequests,
                      icon: Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: QRideColors.primaryGradient[0],
                      ),
                      label: Text(
                        'Refresh',
                        style: TextStyle(
                          color: QRideColors.primaryGradient[0],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Help text
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tap refresh if you don\'t see new friend requests immediately.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Segmented Control for Received/Sent
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: _buildSegmentedButton(
                  theme,
                  colorScheme,
                  label: 'Received',
                  count: pendingRequests.length,
                  isSelected: true,
                  onTap: () {}, // We'll use TabBarView for switching
                ),
              ),
              Expanded(
                child: _buildSegmentedButton(
                  theme,
                  colorScheme,
                  label: 'Sent',
                  count: sentRequests.length,
                  isSelected: false,
                  onTap: () {}, // We'll use TabBarView for switching
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        Expanded(
          child: IndexedStack(
            index: 0,
            // Always show received for now, you can make this stateful
            children: [
              _buildReceivedRequests(
                  theme, colorScheme, pendingRequests, socialService),
              _buildSentRequests(theme, colorScheme, sentRequests),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSegmentedButton(ThemeData theme, ColorScheme colorScheme, {
    required String label,
    required int count,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: isSelected ? colorScheme.onPrimary : colorScheme
                    .onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? colorScheme.onPrimary.withOpacity(0.2)
                    : colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                count.toString(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: isSelected ? colorScheme.onPrimary : colorScheme
                      .onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceivedRequests(ThemeData theme, ColorScheme colorScheme,
      List<FriendRequest> requests, SocialService socialService) {
    if (requests.isEmpty) {
      return _buildEmptyState(
        theme,
        colorScheme,
        icon: Icons.inbox_outlined,
        title: 'No Friend Requests',
        description: 'When someone sends you a friend request, it will appear here',
        buttonText: 'Add Friends',
        onButtonPressed: () => _tabController.animateTo(2),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        return _buildRequestCard(
          theme, colorScheme, request, socialService, isReceived: true,
        );
      },
    );
  }

  Widget _buildSentRequests(ThemeData theme, ColorScheme colorScheme,
      List<FriendRequest> requests) {
    if (requests.isEmpty) {
      return _buildEmptyState(
        theme,
        colorScheme,
        icon: Icons.send_outlined,
        title: 'No Sent Requests',
        description: 'Requests you send to other users will appear here',
        buttonText: 'Add Friends',
        onButtonPressed: () => _tabController.animateTo(2),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        return _buildRequestCard(
          theme, colorScheme, request, null, isReceived: false,
        );
      },
    );
  }

  Widget _buildRequestCard(ThemeData theme, ColorScheme colorScheme,
      FriendRequest request, SocialService? socialService,
      {required bool isReceived}) {
    // Get the other user's data properly from FriendRequest
    String otherUserName = isReceived ? request.senderName : request
        .receiverName;
    String otherUserEmail = isReceived ? request.senderEmail : request
        .receiverEmail;
    String? otherUserPhotoUrl = isReceived ? request.senderPhotoUrl : request
        .receiverPhotoUrl;

    // 🔥 CRITICAL FIX: Use email address as display name for better user identification
    String displayName = '';

    // Priority 1: Use email address if available (most identifiable)
    if (otherUserEmail.isNotEmpty && otherUserEmail.contains('@')) {
      displayName = otherUserEmail;
    }
    // Priority 2: Use provided name if it's meaningful (not generic)
    else if (otherUserName.isNotEmpty &&
        otherUserName != 'QRide User' &&
        otherUserName.length > 2 &&
        !otherUserName.startsWith('User ')) {
      displayName = otherUserName;
    }
    // Priority 3: Try to derive name from email
    else if (otherUserEmail.isNotEmpty && otherUserEmail.contains('@')) {
      String emailName = otherUserEmail.split('@')[0];
      emailName = emailName.replaceAll(RegExp(r'[0-9._]'), ' ').trim();
      if (emailName.isNotEmpty && emailName.length > 2) {
        // Capitalize each word properly
        displayName = emailName.split(' ').map((word) =>
        word.isNotEmpty ? '${word[0].toUpperCase()}${word
            .substring(1)
            .toLowerCase()}' : ''
        ).join(' ').trim();
      }
      if (displayName.isEmpty || displayName.length < 2) {
        displayName = otherUserEmail.split('@')[0];
      }
    }
    // Priority 4: Final fallback
    else {
      final userId = isReceived ? request.senderUid : request.receiverUid;
      if (userId.isNotEmpty && userId.length > 8) {
        displayName = 'User ${userId.substring(0, 8)}...';
      } else {
        displayName = 'QRide User';
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colorScheme.primary.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundImage: otherUserPhotoUrl != null
                        ? NetworkImage(otherUserPhotoUrl)
                        : null,
                    backgroundColor: colorScheme.primaryContainer,
                    child: otherUserPhotoUrl == null
                        ? Text(
                      displayName.isNotEmpty
                          ? displayName[0].toUpperCase()
                          : 'U',
                      style: TextStyle(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    )
                        : null,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (otherUserEmail.isNotEmpty &&
                          displayName != otherUserEmail) ...[
                        Text(
                          otherUserEmail,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            request.timeAgo,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (request.message?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Message:',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      request.message?.toString() ?? '',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],

            if (isReceived && socialService != null) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _declineRequest(socialService, request),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.error,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: colorScheme.error),
                      ),
                      child: Text(
                        'Decline',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: QRideColors.primaryGradient,
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: QRideColors.primaryGradient[0].withOpacity(
                                0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () => _acceptRequest(socialService, request),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Accept',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else
              if (!isReceived) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Pending',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildAddFriendsTab(ThemeData theme, ColorScheme colorScheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Modern Connect Card
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: QRideColors.primaryGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: QRideColors.primaryGradient[0].withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: colorScheme.onPrimary.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.connect_without_contact_rounded,
                    size: 40,
                    color: colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Connect with Friends',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Build your safety network by connecting with other QRide users. Scan their QR codes or share yours to stay connected during rides.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onPrimary.withOpacity(0.9),
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Action Buttons
          Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: QRideColors.primaryGradient,
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: QRideColors.primaryGradient[0].withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () => _openQRScanner(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.all(20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.qr_code_scanner_rounded, size: 24),
                      const SizedBox(width: 12),
                      Text(
                        'Scan QR Code',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              OutlinedButton(
                onPressed: () => _showMyQRCode(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  padding: const EdgeInsets.all(20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  side: BorderSide(color: colorScheme.primary),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.qr_code_2_rounded, size: 24),
                    const SizedBox(width: 12),
                    Text(
                      'Show My QR Code',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Safety Tips
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.shadow.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: QRideColors.successLight.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.security_rounded,
                        color: QRideColors.successLight,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Safety First',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSafetyTip(
                  theme,
                  colorScheme,
                  icon: Icons.verified_user_rounded,
                  text: 'Only connect with verified QRide users',
                ),
                _buildSafetyTip(
                  theme,
                  colorScheme,
                  icon: Icons.group_rounded,
                  text: 'Build a trusted network of fellow passengers',
                ),
                _buildSafetyTip(
                  theme,
                  colorScheme,
                  icon: Icons.notifications_rounded,
                  text: 'Get notified when friends start and end rides',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme,
      ColorScheme colorScheme, {
        required IconData icon,
        required String title,
        required String description,
        required String buttonText,
        required VoidCallback onButtonPressed,
      }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32.0),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery
              .of(context)
              .size
              .height * 0.5,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.shadow.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                icon,
                size: 48,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              description,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 200,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: QRideColors.primaryGradient,
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: QRideColors.primaryGradient[0].withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: onButtonPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    buttonText,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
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

  Widget _buildSafetyTip(ThemeData theme, ColorScheme colorScheme, {
    required IconData icon,
    required String text,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: QRideColors.successLight,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToProfile(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const ProfileScreen(),
      ),
    );
  }

  void _openChat(BuildContext context, Profile friend) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ChatScreen(friend: friend),
      ),
    );
  }

  void _showFriendDetails(BuildContext context, Profile friend) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;

        return Container(
          margin: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 30,
                offset: const Offset(0, 20),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 24),

                CircleAvatar(
                  radius: 50,
                  backgroundImage: friend.photoUrl != null
                      ? NetworkImage(friend.photoUrl!)
                      : null,
                  backgroundColor: colorScheme.primaryContainer,
                  child: friend.photoUrl == null
                      ? Text(
                    friend.initials,
                    style: TextStyle(
                      color: colorScheme.onPrimaryContainer,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                      : null,
                ),
                const SizedBox(height: 20),

                Text(
                  friend.displayName,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                Text(
                  friend.email,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),

                if (friend.bio?.isNotEmpty == true) ...[
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceVariant.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      friend.bio ?? '',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: QRideColors.primaryGradient,
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _openChat(context, friend);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.all(16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        'Start Chat',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openQRScanner(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const QRScanScreen(scanMode: 'friend'),
      ),
    );
  }

  void _showMyQRCode(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const ProfileScreen(),
      ),
    );
  }

  Future<void> _acceptRequest(SocialService socialService,
      FriendRequest request) async {
    try {
      final result = await socialService.acceptFriendRequest(request.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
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
            backgroundColor: result.success ? QRideColors.successLight : Theme
                .of(context)
                .colorScheme
                .error,
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Changed from floating to fixed
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }

      // 🔥 NEW: Automatically refresh friends list after accepting request
      if (result.success) {
        await Future.delayed(const Duration(milliseconds: 500));
        await _refreshFriendRequests();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_rounded, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Error accepting request: $e')),
              ],
            ),
            backgroundColor: Theme
                .of(context)
                .colorScheme
                .error,
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Changed from floating to fixed
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }

  Future<void> _declineRequest(SocialService socialService,
      FriendRequest request) async {
    try {
      final result = await socialService.declineFriendRequest(request.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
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
            backgroundColor: result.success ? QRideColors.successLight : Theme
                .of(context)
                .colorScheme
                .error,
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Changed from floating to fixed
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }

      // 🔥 NEW: Automatically refresh after declining request
      if (result.success) {
        await Future.delayed(const Duration(milliseconds: 500));
        await _refreshFriendRequests();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_rounded, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Error declining request: $e')),
              ],
            ),
            backgroundColor: Theme
                .of(context)
                .colorScheme
                .error,
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Changed from floating to fixed
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    }
  }
}