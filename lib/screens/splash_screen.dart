import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api/auth_service.dart';
import '../api/network_service.dart';
import '../api/sync_service.dart';
import '../api/message_service.dart';
import '../api/social_service.dart';
import '../theme/qride_theme.dart';
import '../utils/size_config.dart';
import '../widgets/common/qride_logo.dart';
import '../utils/debug_helper.dart';
import 'auth/login_screen.dart';
import 'home/dashboard_screen.dart';
import 'dart:math' as math;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _primaryController;
  late AnimationController _secondaryController;
  late AnimationController _pulseController;
  late AnimationController _particleController;
  late AnimationController _glowController;

  late Animation<double> _fadeInAnimation;
  late Animation<double> _slideUpAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _particleAnimation;
  late Animation<double> _glowAnimation;

  String _status = 'Launching QRide...';
  bool _hasError = false;
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _initializeApp();
  }

  void _setupAnimations() {
    // Primary animation controller for main content
    _primaryController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );

    // Secondary controller for status updates
    _secondaryController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    // Pulse animation for loading indicator
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )
      ..repeat(reverse: true);

    // Particle animation controller
    _particleController = AnimationController(
      duration: const Duration(milliseconds: 4000),
      vsync: this,
    )
      ..repeat();

    // Glow animation controller
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )
      ..repeat(reverse: true);

    // Enhanced animations with better curves
    _fadeInAnimation = CurvedAnimation(
      parent: _primaryController,
      curve: const Interval(0.0, 0.7, curve: Curves.easeOutQuart),
    );

    _slideUpAnimation = Tween<double>(
      begin: 80.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _primaryController,
      curve: const Interval(0.2, 0.8, curve: Curves.easeOutCubic),
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _primaryController,
      curve: const Interval(0.0, 0.8, curve: Curves.elasticOut),
    ));

    _pulseAnimation = Tween<double>(
      begin: 0.9,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOutSine,
    ));

    _particleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _particleController,
      curve: Curves.linear,
    ));

    _glowAnimation = Tween<double>(
      begin: 0.3,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOutSine,
    ));

    // Start animations
    _primaryController.forward();
  }

  Future<void> _initializeApp() async {
    try {
      // 🔥 DIRECT INITIALIZATION: Run initialization directly without timeout
      await _performInitialization();
    } catch (e) {
      debugPrint('❌ Initialization error: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
          _status = '⚠️ Starting in safe mode...';
          _progress = 1.0;
        });

        // Navigate anyway after error to prevent permanent splash screen
        await Future.delayed(const Duration(milliseconds: 2000));
        if (mounted) {
          _navigateToLogin();
        }
      }
    }
  }

  Future<void> _performInitialization() async {
    // Initial delay for animation
    await Future.delayed(const Duration(milliseconds: 1000));

    if (!mounted) return;
    _updateStatus('🔗 Connecting to services...', 0.1);

    // 🔍 DIAGNOSTIC: Print comprehensive diagnostics
    await DebugHelper.printDiagnostics();

    // 🔍 DIAGNOSTIC: Check app health (without aggressive fixes)
    final isHealthy = await DebugHelper.isAppHealthy();
    debugPrint('🏥 App Health Status: ${isHealthy ? "HEALTHY" : "UNHEALTHY"}');

    // 🔥 CRITICAL FIX: Don't run aggressive Hive fixes during normal startup
    // This was causing box deletion conflicts
    if (!isHealthy) {
      debugPrint('🔧 Skipping aggressive Hive fixes to prevent box conflicts');
    }

    // Get services safely with timeout
    try {
      if (!mounted) return;

      // Get all services before any async operations to avoid context async gaps
      final authService = Provider.of<AuthService>(context, listen: false);
      final networkService = Provider.of<NetworkService>(
          context, listen: false);
      final syncService = Provider.of<SyncService>(context, listen: false);
      final messageService = Provider.of<MessageService>(
          context, listen: false);
      final socialService = Provider.of<SocialService>(context, listen: false);

      // Initialize network first with timeout
      try {
        await networkService.initialize().timeout(const Duration(seconds: 3));
        if (mounted) _updateStatus('🌐 Connected successfully...', 0.2);
      } catch (e) {
        debugPrint('Network init warning: $e');
        if (mounted) _updateStatus('📱 Starting offline mode...', 0.2);
      }

      if (!mounted) return;
      _updateStatus('👤 Loading your profile...', 0.4);

      // Initialize auth service with timeout
      try {
        if (!authService.isInitialized) {
          debugPrint(
              '🔧 AuthService not initialized, starting initialization...');
          await authService.initialize().timeout(const Duration(seconds: 10));
          debugPrint('✅ AuthService initialization completed');
        } else {
          debugPrint('✅ AuthService already initialized');
        }

        // Wait for auto-login check to complete with robust timeout
        int attempts = 0;
        for (; !authService.isAutoLoginChecked && attempts < 40; attempts++) {
          await Future.delayed(const Duration(milliseconds: 100));
          if (!mounted) return;
        }
        if (!authService.isAutoLoginChecked) {
          debugPrint('⚠️ AuthService auto-login NOT confirmed after timeout');
        }

        debugPrint(
            '🔧 AuthService auto-login check completed after $attempts attempts');
        debugPrint('👤 Current user: ${authService.currentUser?.displayName ??
            "None"}');
        debugPrint('🔐 Is logged in: ${authService.isLoggedIn}');
      } catch (e) {
        debugPrint('❌ Auth service init error: $e');
        // 🔥 CRITICAL FIX: Don't fail completely, just mark as checked
        if (mounted) {
          _updateStatus(
              '⚠️ Authentication timeout, continuing...', 0.5);
        }
        // Continue anyway to prevent hanging
      }

      if (!mounted) return;
      _updateStatus('👥 Setting up social features...', 0.6);

      // Initialize social service (depends on Hive boxes being open)
      try {
        if (!socialService.isInitialized) {
          debugPrint(
              '🔧 SocialService not initialized, starting initialization...');
          await socialService.initialize().timeout(
              const Duration(seconds: 5));
          debugPrint('✅ SocialService initialization completed');
        } else {
          debugPrint('✅ SocialService already initialized');
        }

        debugPrint(
            '👥 Social profile: ${socialService.currentProfile?.displayName ??
                "None"}');
        debugPrint('👫 Friends count: ${socialService.friends.length}');
      } catch (e) {
        debugPrint('⚠️ Social service init warning: $e');
        // Continue anyway
      }

      if (!mounted) return;
      _updateStatus('🔄 Syncing your data...', 0.8);

      // Initialize other services with timeouts
      try {
        if (!syncService.isInitialized) {
          syncService.initialize()
              .timeout(const Duration(seconds: 5))
              .catchError((e) {
            debugPrint('Sync service warning: $e');
          });
        }

        if (!messageService.isInitialized) {
          messageService.initialize()
              .timeout(const Duration(seconds: 5))
              .catchError((e) {
            debugPrint('Message service warning: $e');
          });
        }
      } catch (e) {
        debugPrint('Service initialization warning: $e');
      }

      if (!mounted) return;
      _updateStatus('✨ Almost ready...', 0.9);

      // 🔍 FINAL DIAGNOSTIC: Print final status
      final finalStatus = await DebugHelper.checkServiceStatus();
      debugPrint('🏁 Final Service Status: $finalStatus');

      // Final delay and completion
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) _updateStatus('🚀 Welcome to QRide!', 1.0);

      // Small delay before navigation
      await Future.delayed(const Duration(milliseconds: 800));

      if (mounted) {
        _navigateToNextScreen();
      }
    } catch (serviceError) {
      debugPrint('❌ Service access error: $serviceError');
      if (mounted) {
        setState(() {
          _hasError = true;
          _status = '⚠️ Starting in safe mode...';
          _progress = 1.0;
        });

        // Navigate anyway after error to prevent permanent splash screen
        await Future.delayed(const Duration(milliseconds: 2000));
        if (mounted) {
          _navigateToLogin();
        }
      }
    }
  }

  void _updateStatus(String status, double progress) {
    if (mounted) {
      setState(() {
        _status = status;
        _progress = progress;
      });

      // Trigger secondary animation for status updates
      _secondaryController.reset();
      _secondaryController.forward();
    }
  }

  void _navigateToNextScreen() {
    if (!mounted) return;

    try {
      final authService = Provider.of<AuthService>(context, listen: false);

      debugPrint('🔥 Navigation Decision - Current State:');
      debugPrint('  - Auto-login status: ${authService.isLoggedIn}');
      debugPrint(
          '  - User object: ${authService.currentUser?.displayName ?? "null"}');
      debugPrint('  - Firebase UID: ${authService.currentUserId ?? "null"}');
      debugPrint('  - Auth initialized: ${authService.isInitialized}');
      debugPrint('  - Auto-login checked: ${authService.isAutoLoginChecked}');

      // 🔥 ADD TIMEOUT SAFETY: If user is stuck for too long, force navigation
      Future.delayed(const Duration(seconds: 10), () {
        if (mounted) {
          debugPrint('⚠️ TIMEOUT: Force navigating after 10 seconds');
          if (authService.isLoggedIn || authService.currentUserId != null) {
            debugPrint('🚀 TIMEOUT: Navigating to Dashboard');
            Navigator.of(context).pushReplacement(
              _createPageTransition(const DashboardScreen()),
            );
          } else {
            debugPrint('🚀 TIMEOUT: Navigating to Login');
            _navigateToLogin();
          }
        }
      });

      // Use post-frame callback to ensure widgets are ready
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        // 🔧 ENHANCED NAVIGATION LOGIC: More flexible conditions
        final isAuthenticated = authService.isLoggedIn ||
            authService.currentUserId != null;
        final authReady = authService.isInitialized &&
            authService.isAutoLoginChecked;

        debugPrint('🔥 Navigation Calculation:');
        debugPrint('  - Is authenticated: $isAuthenticated');
        debugPrint('  - Auth ready: $authReady');

        if (isAuthenticated && authReady) {
          debugPrint('🚀 Navigating to Dashboard (user authenticated)');
          Navigator.of(context).pushReplacement(
            _createPageTransition(const DashboardScreen()),
          );
        } else {
          debugPrint('🚀 Navigating to Login (not authenticated or not ready)');
          _navigateToLogin();
        }
      });
    } catch (e) {
      debugPrint('❌ Navigation error: $e');
      // 🔥 FALLBACK: Always navigate somewhere to prevent permanent loading
      _navigateToLogin();
    }
  }

  void _navigateToLogin() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      _createPageTransition(const LoginScreen()),
    );
  }

  PageRouteBuilder _createPageTransition(Widget destination) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => destination,
      transitionDuration: const Duration(milliseconds: 1000),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(
              parent: animation, curve: Curves.easeInOutCubic),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.1),
              end: Offset.zero,
            ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: child,
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _primaryController.dispose();
    _secondaryController.dispose();
    _pulseController.dispose();
    _particleController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SizeConfig.init(context);

    return Scaffold(
      body: Container(
        decoration: _buildModernBackground(),
        child: SafeArea(
          child: Stack(
            children: [
              // Animated particles
              _buildParticleSystem(),

              // Main content
              _buildMainContent(),

              // Glow overlay effect
              _buildGlowOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _buildModernBackground() {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF667eea),
          const Color(0xFF764ba2),
          QRideColors.primaryBlue,
          const Color(0xFF4facfe),
        ],
        stops: const [0.0, 0.3, 0.7, 1.0],
      ),
    );
  }

  Widget _buildParticleSystem() {
    return AnimatedBuilder(
      animation: _particleAnimation,
      builder: (context, child) {
        return CustomPaint(
          size: Size(MediaQuery
              .of(context)
              .size
              .width, MediaQuery
              .of(context)
              .size
              .height),
          painter: ParticleSystemPainter(_particleAnimation.value),
        );
      },
    );
  }

  Widget _buildGlowOverlay() {
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.3),
              radius: 1.5,
              colors: [
                QRideColors.white.withOpacity(0.1 * _glowAnimation.value),
                Colors.transparent,
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMainContent() {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery
              .of(context)
              .size
              .height - MediaQuery
              .of(context)
              .padding
              .top - MediaQuery
              .of(context)
              .padding
              .bottom,
        ),
        child: IntrinsicHeight(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: SizeConfig.wp(8)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Add flexible spacing at the top
                const Flexible(flex: 1, child: SizedBox()),

                // Modern logo with enhanced effects
                _buildEnhancedLogo(),

                SizedBox(height: SizeConfig.hp(6)), // Reduced from 8

                // App title with modern typography
                _buildModernTitle(),

                SizedBox(height: SizeConfig.hp(8)), // Reduced from 10

                // Enhanced loading section
                _buildEnhancedLoadingSection(),

                SizedBox(height: SizeConfig.hp(6)), // Reduced from 8

                // Status section with glassmorphism
                _buildGlassmorphicStatusSection(),

                // Add flexible spacing at the bottom
                const Flexible(flex: 1, child: SizedBox()),
              ],
            ),
          ),
        ),
      ),
    );
  }


  Widget _buildEnhancedLogo() {
    return AnimatedBuilder(
      animation: Listenable.merge([_scaleAnimation, _glowAnimation]),
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            width: SizeConfig.wp(35),
            height: SizeConfig.wp(35),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFFFFF),
                  Color(0xFFF8F9FA),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: QRideColors.white.withOpacity(
                      0.4 * _glowAnimation.value),
                  blurRadius: 40,
                  offset: const Offset(0, 20),
                  spreadRadius: 5,
                ),
                BoxShadow(
                  color: QRideColors.primaryBlue.withOpacity(0.3),
                  blurRadius: 60,
                  offset: const Offset(0, 30),
                  spreadRadius: 10,
                ),
              ],
            ),
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: QRideLogo(
                    size: SizeConfig.wp(32),
                    showShadow: true,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }


  Widget _buildModernTitle() {
    return AnimatedBuilder(
      animation: Listenable.merge([_fadeInAnimation, _slideUpAnimation]),
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideUpAnimation.value),
          child: Opacity(
            opacity: _fadeInAnimation.value,
            child: Column(
              children: [
                // App name with enhanced typography
                ShaderMask(
                  shaderCallback: (bounds) =>
                      const LinearGradient(
                        colors: [Colors.white, Color(0xFFF0F8FF)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ).createShader(bounds),
                  child: Text(
                    'QRide',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: SizeConfig.sp(64),
                      fontWeight: FontWeight.w900,
                      letterSpacing: -3,
                      height: 0.9,
                      shadows: [
                        Shadow(
                          color: QRideColors.primaryBlue.withOpacity(0.5),
                          offset: const Offset(0, 12),
                          blurRadius: 32,
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: SizeConfig.hp(2)),

                // Enhanced tagline with glassmorphism
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: SizeConfig.wp(10),
                    vertical: SizeConfig.hp(2),
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.25),
                        Colors.white.withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.1),
                        blurRadius: 30,
                        offset: const Offset(0, 15),
                      ),
                    ],
                  ),
                  child: Text(
                    'Safe Rides, Peace of Mind',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: SizeConfig.sp(18),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                      height: 1.2,
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(0.1),
                          offset: const Offset(0, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEnhancedLoadingSection() {
    return AnimatedBuilder(
      animation: _fadeInAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeInAnimation.value,
          child: Column(
            children: [
              // Enhanced loading indicator
              Stack(
                alignment: Alignment.center,
                children: [
                  // Outer ring with glow effect
                  Container(
                    width: SizeConfig.wp(25),
                    height: SizeConfig.wp(25),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.1),
                          Colors.white.withOpacity(0.05),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.2),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                  ),

                  // Progress indicator or status icon
                  if (_hasError)
                    Container(
                      padding: EdgeInsets.all(SizeConfig.wp(4)),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: QRideColors.warning.withOpacity(0.2),
                      ),
                      child: Icon(
                        Icons.warning_rounded,
                        color: QRideColors.warning.withOpacity(0.9),
                        size: SizeConfig.wp(10),
                      ),
                    )
                  else
                    SizedBox(
                      width: SizeConfig.wp(18),
                      height: SizeConfig.wp(18),
                      child: CircularProgressIndicator(
                        value: _progress > 0 ? _progress : null,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white),
                        backgroundColor: Colors.white.withOpacity(0.2),
                        strokeWidth: 4,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                ],
              ),

              SizedBox(height: SizeConfig.hp(5)),

              // Enhanced progress bar with glassmorphism
              Container(
                width: SizeConfig.wp(70),
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  width: SizeConfig.wp(70) * _progress,
                  height: 6,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Colors.white, Color(0xFFF0F8FF)],
                    ),
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.6),
                        blurRadius: 12,
                        offset: const Offset(0, 0),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGlassmorphicStatusSection() {
    return AnimatedBuilder(
      animation: _secondaryController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - _secondaryController.value)),
          child: Opacity(
            opacity: _secondaryController.value,
            child: Column(
              children: [
                // Status text with enhanced glassmorphism
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: SizeConfig.wp(8),
                    vertical: SizeConfig.hp(2),
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.2),
                        Colors.white.withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.1),
                        blurRadius: 25,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Text(
                    _status,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: SizeConfig.sp(16),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(0.1),
                          offset: const Offset(0, 1),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                SizedBox(height: SizeConfig.hp(3)), // Reduced from 4

                // Network status with enhanced styling
                Consumer<NetworkService>(
                  builder: (context, networkService, child) {
                    return Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: SizeConfig.wp(6),
                        vertical: SizeConfig.hp(1.5),
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: networkService.isConnected
                              ? [
                            QRideColors.trustGreen.withOpacity(0.3),
                            QRideColors.trustGreen.withOpacity(0.15),
                          ]
                              : [
                            QRideColors.warning.withOpacity(0.3),
                            QRideColors.warning.withOpacity(0.15),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: networkService.isConnected
                              ? QRideColors.trustGreen.withOpacity(0.4)
                              : QRideColors.warning.withOpacity(0.4),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (networkService.isConnected
                                ? QRideColors.trustGreen
                                : QRideColors.warning).withOpacity(0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Animated status dot with enhanced glow
                          AnimatedBuilder(
                            animation: _pulseAnimation,
                            builder: (context, child) {
                              return Container(
                                width: SizeConfig.wp(3) * _pulseAnimation.value,
                                height: SizeConfig.wp(3) *
                                    _pulseAnimation.value,
                                decoration: BoxDecoration(
                                  color: networkService.isConnected
                                      ? QRideColors.trustGreen
                                      : QRideColors.warning,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: (networkService.isConnected
                                          ? QRideColors.trustGreen
                                          : QRideColors.warning).withOpacity(
                                          0.8),
                                      blurRadius: 15,
                                      spreadRadius: 3,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                          SizedBox(width: SizeConfig.wp(3)),

                          Text(
                            networkService.isConnected ? 'Online' : 'Offline',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: SizeConfig.sp(14),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                SizedBox(height: SizeConfig.hp(3)), // Reduced from 5

                // Enhanced version info with glassmorphism
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: SizeConfig.wp(5),
                    vertical: SizeConfig.hp(1.2),
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withOpacity(0.15),
                        Colors.white.withOpacity(0.05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'Version 1.0.0 • Premium Experience',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: SizeConfig.sp(12),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),

                // Error message with enhanced styling
                if (_hasError) ...[
                  SizedBox(height: SizeConfig.hp(2)), // Reduced from 3
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: SizeConfig.wp(6),
                      vertical: SizeConfig.hp(1.5),
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          QRideColors.warning.withOpacity(0.25),
                          QRideColors.warning.withOpacity(0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: QRideColors.warning.withOpacity(0.4),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      'Safe mode enabled • All features available',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: SizeConfig.sp(13),
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

// Enhanced QR pattern painter with modern design
class ModernQRPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = QRideColors.primaryBlue
      ..style = PaintingStyle.fill;

    final cellSize = size.width / 15;

    // Modern QR-like pattern with rounded corners and better spacing
    final pattern = [
      [1, 1, 1, 0, 0, 1, 0, 1, 0, 0, 1, 1, 1, 0, 0],
      [1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1],
      [1, 1, 1, 0, 0, 1, 0, 1, 0, 0, 1, 1, 1, 0, 0],
      [0, 0, 0, 1, 1, 0, 1, 0, 1, 1, 0, 0, 0, 1, 1],
      [1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1],
      [0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0],
      [1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1],
    ];

    for (int row = 0; row < pattern.length; row++) {
      for (int col = 0; col < pattern[row].length; col++) {
        if (pattern[row][col] == 1) {
          final rect = Rect.fromLTWH(
            col * cellSize + size.width * 0.05,
            row * cellSize + size.height * 0.15,
            cellSize - 1.5,
            cellSize - 1.5,
          );

          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(3)),
            paint,
          );
        }
      }
    }

    // Enhanced positioning markers
    final markerPaint = Paint()
      ..color = QRideColors.primaryBlue
      ..style = PaintingStyle.fill;

    // Top-left marker
    _drawEnhancedPositioningMarker(canvas, markerPaint,
        Offset(size.width * 0.15, size.height * 0.25), cellSize * 2.5);

    // Top-right marker
    _drawEnhancedPositioningMarker(canvas, markerPaint,
        Offset(size.width * 0.85, size.height * 0.25), cellSize * 2.5);

    // Bottom-left marker
    _drawEnhancedPositioningMarker(canvas, markerPaint,
        Offset(size.width * 0.15, size.height * 0.75), cellSize * 2.5);
  }

  void _drawEnhancedPositioningMarker(Canvas canvas, Paint paint, Offset center,
      double size) {
    // Outer square with rounded corners
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: size, height: size),
        const Radius.circular(4),
      ),
      paint,
    );

    // Inner square (hollow) with background color
    final innerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: center, width: size * 0.65, height: size * 0.65),
        const Radius.circular(3),
      ),
      innerPaint,
    );

    // Center dot with enhanced styling
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: size * 0.3, height: size * 0.3),
        const Radius.circular(2),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Particle system painter for background animation
class ParticleSystemPainter extends CustomPainter {
  final double animationValue;
  final List<Particle> particles = [];

  ParticleSystemPainter(this.animationValue) {
    if (particles.isEmpty) {
      _generateParticles();
    }
  }

  void _generateParticles() {
    final random = math.Random();
    for (int i = 0; i < 25; i++) {
      particles.add(Particle(
        x: random.nextDouble(),
        y: random.nextDouble(),
        size: random.nextDouble() * 4 + 2,
        speed: random.nextDouble() * 0.5 + 0.2,
        opacity: random.nextDouble() * 0.5 + 0.1,
      ));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill;

    for (final particle in particles) {
      final progress = (animationValue + particle.speed) % 1.0;
      final x = particle.x * size.width;
      final y = (particle.y + progress * 0.1) % 1.0 * size.height;

      paint.color = Colors.white.withOpacity(particle.opacity * (1 - progress));

      canvas.drawCircle(
        Offset(x, y),
        particle.size * (1 - progress * 0.5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class Particle {
  final double x;
  final double y;
  final double size;
  final double speed;
  final double opacity;

  Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
  });
}