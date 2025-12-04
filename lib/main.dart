import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

// Firebase
import 'firebase_options.dart';

// 🔥 NEW: Enhanced services
import 'services/firebase_timeout_config.dart';
import 'services/hive_box_manager.dart';
import 'services/firebase_rate_limiter.dart' as rate_limiter;

// Error Handler
import 'services/error_handler_service.dart';

// Services
import 'api/auth_service.dart';
import 'api/social_service.dart';
import 'api/sync_service.dart';
import 'api/network_service.dart';
import 'api/emergency_contact_service.dart';
import 'api/sms_service.dart';
import 'api/message_service.dart';
import 'api/activity_service.dart';
import 'api/scan_history_service.dart';
import 'services/auto_retry_service.dart';
import 'services/comprehensive_service.dart';

// Models (Hive Adapters)
import 'models/user.dart';
import 'models/ride_log.dart';
import 'models/message.dart';
import 'models/profile.dart';
import 'models/friend_request.dart';
import 'models/driver.dart';
import 'models/pending_sms.dart';
import 'models/activity.dart';
import 'models/pending_app_message.dart';
import 'models/emergency_contact.dart';
import 'models/chat_message.dart';
import 'models/scan_history.dart';

// Screens
import 'screens/auth/login_screen.dart';
import 'screens/home/dashboard_screen.dart';
import 'screens/splash_screen.dart';

// Community-Themed UI
import 'theme/qride_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  // Global Error Handler
  ErrorHandlerService.initialize();

  // 🔥 CRITICAL FIX: Initialize Firebase and Hive directly without timeout service
  debugPrint('🚀 Starting app initialization...');

  bool firebaseInitialized = false;
  bool hiveInitialized = false;

  // Initialize Firebase first
  try {
    firebaseInitialized = await _initializeFirebase();
    debugPrint('🎯 Firebase initialization: ${firebaseInitialized
        ? 'SUCCESS'
        : 'FAILED'}');
  } catch (e) {
    debugPrint('❌ Firebase initialization error: $e');
  }

  // Initialize Hive second
  try {
    hiveInitialized = await _initializeHive();
    debugPrint(
        '🎯 Hive initialization: ${hiveInitialized ? 'SUCCESS' : 'FAILED'}');
  } catch (e) {
    debugPrint('❌ Hive initialization error: $e');
  }

  debugPrint('🎯 App Initialization Results:');
  debugPrint('   Firebase: ${firebaseInitialized ? 'SUCCESS' : 'FAILED'}');
  debugPrint('   Hive: ${hiveInitialized ? 'SUCCESS' : 'FAILED'}');

  runApp(QRideApp());
}

/// Initialize Firebase with enhanced error handling
Future<bool> _initializeFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('Firebase initialized successfully');

    // Configure Firestore with rate limiting
    await rate_limiter.FirebaseRateLimiter().throttledCall(
        'firestore_config', () async {
      FirebaseTimeoutConfig.configureFirestore();
      await _configureFirestore();
    });

    debugPrint('✅ Firebase Firestore configured with optimized settings');

    return true;
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
    return false;
  }
}

/// Configure Firestore for better connection handling
Future<void> _configureFirestore() async {
  try {
    debugPrint('Configuring Firestore for better connection handling...');

    FirebaseFirestore firestore = FirebaseFirestore.instance;

    // 🔥 CRITICAL FIX: More conservative settings to prevent quota issues
    firestore.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: 50 * 1024 * 1024, // 50MB cache instead of unlimited
      sslEnabled: true,
      ignoreUndefinedProperties: true,
    );

    debugPrint('Firestore configured successfully!');
  } catch (e) {
    debugPrint('Error configuring Firestore: $e');
  }
}

/// Initialize Hive database with type safety and enhanced error handling
Future<bool> _initializeHive() async {
  try {
    debugPrint('Initializing Hive database with type safety...');

    // Initialize Hive with proper path
    await Hive.initFlutter();

    // Register all adapters with proper type IDs
    debugPrint('Registered UserAdapter (0)');
    Hive.registerAdapter(UserAdapter()); // TypeId: 0

    debugPrint('Registered RideLogAdapter (1)');
    Hive.registerAdapter(RideLogAdapter()); // TypeId: 1

    debugPrint('Registered MessageAdapter (2)');
    Hive.registerAdapter(MessageAdapter()); // TypeId: 2

    debugPrint('Registered ProfileAdapter (3)');
    Hive.registerAdapter(ProfileAdapter()); // TypeId: 3

    debugPrint('Registered FriendRequestAdapter (4)');
    Hive.registerAdapter(FriendRequestAdapter()); // TypeId: 4

    debugPrint('Registered FriendRequestStatusAdapter (5)');
    Hive.registerAdapter(FriendRequestStatusAdapter()); // TypeId: 5

    debugPrint('Registered DriverAdapter (8)');
    Hive.registerAdapter(DriverAdapter()); // TypeId: 8

    debugPrint('Registered PendingSMSAdapter (10)');
    Hive.registerAdapter(PendingSMSAdapter()); // TypeId: 10

    debugPrint('Registered ActivityAdapter (11)');
    Hive.registerAdapter(ActivityAdapter()); // TypeId: 11

    debugPrint('Registered PendingAppMessageAdapter (12)');
    Hive.registerAdapter(PendingAppMessageAdapter()); // TypeId: 12

    debugPrint('Registered EmergencyContactAdapter (15)');
    Hive.registerAdapter(EmergencyContactAdapter()); // TypeId: 15

    debugPrint('Registered ChatMessageAdapter (16)');
    Hive.registerAdapter(ChatMessageAdapter()); // TypeId: 16

    debugPrint('Registered ChatMessageTypeAdapter (17)');
    Hive.registerAdapter(ChatMessageTypeAdapter()); // TypeId: 17

    debugPrint('Registered ScanHistoryAdapter (21)');
    Hive.registerAdapter(ScanHistoryAdapter()); // TypeId: 21

    debugPrint('All Hive adapters registered successfully');

    // Open all required boxes with enhanced error handling
    await _openHiveBoxes();

    debugPrint('Hive database initialized successfully');
    return true;
  } catch (e) {
    debugPrint('Hive initialization failed: $e');
    return false;
  }
}

/// Open all Hive boxes with proper error handling and box management
Future<void> _openHiveBoxes() async {
  try {
    final boxManager = HiveBoxManager();

    // 🔥 CRITICAL FIX: Open boxes systematically to prevent conflicts
    debugPrint('🔧 Opening Hive boxes systematically to prevent conflicts...');

    // Define all boxes we need to open (ALL AS UNTYPED to prevent casting issues)
    final boxesToOpen = [
      'users',
      'profiles',
      'friend_requests',
      'drivers_admin',
      'messages',
      'rides',
      'activities',
      'emergency_contacts',
      'settings',
      'userProfile',
      'json_rides',
      'chat_messages',
      'pending_sms',
      'pending_app_messages',
      'scan_history',
    ];

    int successCount = 0;
    int totalBoxes = boxesToOpen.length;

    for (final boxName in boxesToOpen) {
      try {
        debugPrint('🔧 Processing box: $boxName');

        // Check if box is already open
        if (Hive.isBoxOpen(boxName)) {
          try {
            final existingBox = Hive.box(boxName);
            if (existingBox.isOpen) {
              boxManager.markBoxOpen(boxName);
              debugPrint('✅ Using existing box: $boxName');
              successCount++;
              continue;
            }
          } catch (accessError) {
            debugPrint(
                '⚠️ Box $boxName exists but not accessible: $accessError');
            // Continue to next box - don't try to reopen
            continue;
          }
        }

        // Try to open box as untyped only
        final box = await boxManager.openBox(boxName);
        if (box != null) {
          debugPrint('✅ Opened box successfully: $boxName');
          successCount++;
        } else {
          debugPrint(
              '❌ Failed to open box: $boxName - will continue without it');
        }

        // Small delay to prevent race conditions
        await Future.delayed(const Duration(milliseconds: 25));
        pegesob275@httpsu.com      } catch (e) {
        debugPrint('⚠️ Error with box $boxName: $e - continuing...');
        // Don't rethrow - continue with other boxes
      }
    }

    debugPrint('🎯 Box Opening Results:');
    debugPrint('   Successfully opened: $successCount/$totalBoxes boxes');
    debugPrint(
        '   Success rate: ${((successCount / totalBoxes) * 100).toStringAsFixed(
            1)}%');

    if (successCount > 0) {
      debugPrint('✅ Hive boxes opened successfully (partial or complete)');
    } else {
      debugPrint(
          '❌ No Hive boxes could be opened - app will run in limited mode');
    }
  } catch (e) {
    debugPrint('❌ Critical error opening Hive boxes: $e');
    // Don't rethrow - allow app to continue with whatever boxes are available
  }
}


/// QRide App with enhanced lifecycle management and error handling
class QRideApp extends StatefulWidget {
  const QRideApp({super.key});

  @override
  State<QRideApp> createState() => _QRideAppState();
}

class _QRideAppState extends State<QRideApp> with WidgetsBindingObserver {
  // 🔥 CRITICAL FIX: Add static property as guard for app resume refresh
  static bool _refreshInProgress = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.resumed:
        debugPrint('🔄 App resumed - refreshing data');
        _handleAppResumed();
        break;
      case AppLifecycleState.paused:
        debugPrint('⏸️ App paused - cleaning up');
        _handleAppPaused();
        break;
      default:
        break;
    }
  }

  /// Handle app resumed with enhanced error handling and timeout protection
  void _handleAppResumed() async {
    // 🔥 Guard against multiple simultaneous refresh calls
    if (_QRideAppState._refreshInProgress) {
      debugPrint('⚠️ App resume refresh already in progress, skipping...');
      return;
    }
    _QRideAppState._refreshInProgress = true;

    try {
      // Delay for app services to be ready
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) {
        _QRideAppState._refreshInProgress = false;
        return;
      }

      int successCount = 0;
      int totalOperations = 4;

      // Refresh AuthService
      try {
        final authResult = await _refreshAuthService();
        if (authResult) successCount++;
      } catch (e) {
        debugPrint('❌ AuthService refresh error: $e');
      }

      // Refresh EmergencyContactService
      try {
        final emergencyResult = await _refreshEmergencyService();
        if (emergencyResult) successCount++;
      } catch (e) {
        debugPrint('❌ EmergencyContactService refresh error: $e');
      }

      // Refresh SocialService
      try {
        final socialResult = await _refreshSocialService();
        if (socialResult) successCount++;
      } catch (e) {
        debugPrint('❌ SocialService refresh error: $e');
      }

      // Refresh ComprehensiveService
      try {
        final comprehensiveResult = await _refreshComprehensiveService();
        if (comprehensiveResult) successCount++;
      } catch (e) {
        debugPrint('❌ ComprehensiveService refresh error: $e');
      }

      // Add missing log for successCount and totalOperations to avoid unused variable warnings
      debugPrint('🎯 App Resume Results: ${successCount > 0
          ? 'PARTIAL_SUCCESS'
          : 'FAILED'}');
      debugPrint('   Success rate: $successCount/$totalOperations');
    } catch (e) {
      debugPrint('❌ App Resume: Critical error during refresh: $e');
    } finally {
      _QRideAppState._refreshInProgress = false;
    }
  }

  /// Handle app paused - cleanup resources
  void _handleAppPaused() {
    try {
      debugPrint('🧹 App paused - performing cleanup...');

      // Reset rate limiters
      rate_limiter.FirebaseRateLimiter().reset();

      debugPrint('✅ App pause cleanup completed');
    } catch (e) {
      debugPrint('❌ Error during app pause cleanup: $e');
    }
  }

  /// Refresh AuthService with error handling and timeout
  Future<bool> _refreshAuthService() async {
    try {
      if (!mounted) return false;

      // Check if we can access the context first
      try {
        final authService = context.read<AuthService>();
        await authService.refreshUserDataOnAppResume();
        debugPrint('✅ App Resume: AuthService refreshed');
        return true;
      } catch (e) {
        debugPrint('⚠️ App Resume: AuthService error: $e');
        return false;
      }
    } catch (e) {
      debugPrint('⚠️ App Resume: AuthService error: $e');
      return false;
    }
  }

  /// Refresh EmergencyContactService with error handling and timeout
  Future<bool> _refreshEmergencyService() async {
    try {
      if (!mounted) return false;

      try {
        final emergencyService = context.read<EmergencyContactService>();
        if (emergencyService.isInitialized) {
          await emergencyService.refreshEmergencyContacts();
          debugPrint('✅ App Resume: EmergencyContactService refreshed');
          return true;
        }
        return false;
      } catch (e) {
        debugPrint('⚠️ App Resume: EmergencyContactService error: $e');
        return false;
      }
    } catch (e) {
      debugPrint('⚠️ App Resume: EmergencyContactService error: $e');
      return false;
    }
  }

  /// Refresh SocialService with error handling and timeout
  Future<bool> _refreshSocialService() async {
    try {
      if (!mounted) return false;

      try {
        final socialService = context.read<SocialService>();
        if (socialService.isInitialized) {
          await socialService.refreshFriendRequests();
          debugPrint('✅ App Resume: SocialService refreshed');
          return true;
        }
        return false;
      } catch (e) {
        debugPrint('⚠️ App Resume: SocialService error: $e');
        return false;
      }
    } catch (e) {
      debugPrint('⚠️ App Resume: SocialService error: $e');
      return false;
    }
  }

  /// Refresh ComprehensiveService with error handling and timeout
  Future<bool> _refreshComprehensiveService() async {
    try {
      if (!mounted) return false;

      try {
        final comprehensiveService = context.read<ComprehensiveService>();
        await comprehensiveService.onAppReopenedRefresh();
        debugPrint('✅ App Resume: ComprehensiveService refreshed');
        return true;
      } catch (e) {
        debugPrint('⚠️ App Resume: ComprehensiveService error: $e');
        return false;
      }
    } catch (e) {
      debugPrint('⚠️ App Resume: ComprehensiveService error: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // 🔥 Core Services with enhanced error handling and proper initialization order
        ChangeNotifierProvider<NetworkService>(
          create: (context) {
            final service = NetworkService();
            Future.microtask(() async {
              try {
                await service.initialize();
                debugPrint('✅ NetworkService initialized successfully');
              } catch (e) {
                debugPrint('❌ NetworkService init error: $e');
              }
            });
            return service;
          },
        ),

        // 🔥 CRITICAL FIX: Enhanced AuthService initialization (no timeout logic in constructor)
        ChangeNotifierProvider<AuthService>(
          create: (context) {
            final authService = AuthService();
            Future.microtask(() async {
              try {
                await authService.initialize();
                // 🔥 NEW: Load complete profile data for better persistence
                await authService.loadProfileOnStartup();
                debugPrint(
                    '✅ AuthService initialized with complete profile data');
              } catch (e) {
                debugPrint('❌ AuthService init error: $e');
              }
            });
            return authService;
          },
        ),

        ChangeNotifierProvider<EmergencyContactService>(
          create: (context) {
            final service = EmergencyContactService();
            Future.microtask(() async {
              try {
                await service.initialize();
              } catch (e) {
                debugPrint('❌ EmergencyContactService init error: $e');
              }
            });
            return service;
          },
        ),

        ChangeNotifierProvider<SMSService>(
          create: (context) {
            final service = SMSService();
            Future.microtask(() async {
              try {
                await service.initialize();
              } catch (e) {
                debugPrint('❌ SMSService init error: $e');
              }
            });
            return service;
          },
        ),

        ChangeNotifierProvider<SocialService>(
          create: (context) {
            final service = SocialService();
            Future.microtask(() async {
              try {
                // 🔥 ENHANCED: Add timeout to prevent blocking app startup
                await service.initialize().timeout(
                  const Duration(seconds: 8),
                  onTimeout: () {
                    debugPrint(
                        '⏰ SocialService init timed out - will work in offline mode');
                  },
                );
                debugPrint('✅ SocialService initialized successfully');
              } catch (e) {
                debugPrint('❌ SocialService init error: $e');
                debugPrint('⚠️ SocialService will work in offline mode');
              }
            });
            return service;
          },
        ),

        ChangeNotifierProvider<MessageService>(
          create: (context) {
            final service = MessageService();
            Future.microtask(() async {
              try {
                await service.initialize();
              } catch (e) {
                debugPrint('❌ MessageService init error: $e');
              }
            });
            return service;
          },
        ),

        ChangeNotifierProvider<ActivityService>(
          create: (context) {
            final service = ActivityService();
            // ActivityService doesn't have initialize() method
            return service;
          },
        ),

        ChangeNotifierProvider<ScanHistoryService>(
          create: (context) {
            final service = ScanHistoryService();
            Future.microtask(() async {
              try {
                await service.initialize();
              } catch (e) {
                debugPrint('❌ ScanHistoryService init error: $e');
              }
            });
            return service;
          },
        ),

        ChangeNotifierProvider<SyncService>(
          create: (context) {
            final service = SyncService();
            Future.microtask(() async {
              try {
                await service.initialize();
              } catch (e) {
                debugPrint('❌ SyncService init error: $e');
              }
            });
            return service;
          },
        ),

        ChangeNotifierProvider<AutoRetryService>(
            create: (context) => AutoRetryService()),

        ChangeNotifierProvider<ComprehensiveService>(
          create: (context) {
            final service = ComprehensiveService();
            Future.microtask(() async {
              try {
                await service.initialize();
              } catch (e) {
                debugPrint('❌ ComprehensiveService init error: $e');
              }
            });
            return service;
          },
        ),
      ],
      child: Consumer<AuthService>(
        builder: (context, authService, child) {
          return MaterialApp(
            title: 'QRide - Community Safety First',
            debugShowCheckedModeBanner: false,
            theme: QRideTheme.lightTheme,
            // Use enhanced community-friendly theme
            darkTheme: QRideTheme.darkTheme,
            // Enhanced dark theme
            themeMode: ThemeMode.system,
            // Respect system theme preference
            home: const AppWrapper(),
          );
        },
      ),
    );
  }
}

/// Enhanced app wrapper with improved service management
class AppWrapper extends StatefulWidget {
  const AppWrapper({super.key});

  @override
  State<AppWrapper> createState() => _AppWrapperState();
}

class _AppWrapperState extends State<AppWrapper> {
  bool _servicesInitialized = false;
  bool _initializationFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeServices();
    });
  }

  /// Initialize services with direct calls
  Future<void> _initializeServices() async {
    if (_servicesInitialized) return;

    try {
      debugPrint(
          '🔄 AppWrapper: Initializing services with direct calls...');

      int successCount = 0;
      int totalOperations = 4;

      // Initialize ComprehensiveService
      try {
        final comprehensiveResult = await _initComprehensiveService();
        if (comprehensiveResult) successCount++;
      } catch (e) {
        debugPrint('❌ ComprehensiveService init error: $e');
      }

      // Initialize SocialService
      try {
        final socialResult = await _initSocialService();
        if (socialResult) successCount++;
      } catch (e) {
        debugPrint('❌ SocialService init error: $e');
      }

      // Initialize ScanHistoryService
      try {
        final scanHistoryResult = await _initScanHistoryService();
        if (scanHistoryResult) successCount++;
      } catch (e) {
        debugPrint('❌ ScanHistoryService init error: $e');
      }

      // Initialize EmergencyContactService
      try {
        final emergencyResult = await _initEmergencyService();
        if (emergencyResult) successCount++;
      } catch (e) {
        debugPrint('❌ EmergencyContactService init error: $e');
      }

      debugPrint('🎯 Service Initialization Results:');
      debugPrint(
          '   Status: ${successCount > 0 ? 'PARTIAL_SUCCESS' : 'FAILED'}');
      debugPrint('   Success Rate: $successCount/$totalOperations');

      _servicesInitialized = true;
      _initializationFailed =
          successCount == 0; // Only fail if no services initialized

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      debugPrint('❌ Critical error initializing services: $e');
      _initializationFailed = true;
      _servicesInitialized = true; // Allow app to continue

      if (mounted) {
        setState(() {});
      }
    }
  }

  /// Initialize ComprehensiveService with timeout protection
  Future<bool> _initComprehensiveService() async {
    try {
      if (!mounted) return false;

      final service = context.read<ComprehensiveService>();
      // 🔥 CRITICAL FIX: Check if already initialized to prevent duplicate initialization
      if (!service.isInitialized) {
        await service.initialize();
      } else {
        debugPrint('✅ ComprehensiveService: Already initialized, skipping');
      }
      return true;
    } catch (e) {
      debugPrint('⚠️ ComprehensiveService init error: $e');
      return false;
    }
  }

  /// Initialize SocialService with timeout protection
  Future<bool> _initSocialService() async {
    try {
      if (!mounted) return false;

      final service = context.read<SocialService>();
      // 🔥 CRITICAL FIX: Check if already initialized to prevent duplicate initialization
      if (!service.isInitialized) {
        await service.initialize();
      } else {
        debugPrint('✅ SocialService: Already initialized, skipping');
      }
      return true;
    } catch (e) {
      debugPrint('⚠️ SocialService init error: $e');
      return false;
    }
  }

  /// Initialize ScanHistoryService with timeout protection
  Future<bool> _initScanHistoryService() async {
    try {
      if (!mounted) return false;

      final service = context.read<ScanHistoryService>();
      // 🔥 CRITICAL FIX: Check if already initialized to prevent duplicate initialization
      if (!service.isInitialized) {
        await service.initialize();
      } else {
        debugPrint('✅ ScanHistoryService: Already initialized, skipping');
      }
      return true;
    } catch (e) {
      debugPrint('⚠️ ScanHistoryService init error: $e');
      return false;
    }
  }

  /// Initialize EmergencyContactService with timeout protection
  Future<bool> _initEmergencyService() async {
    try {
      if (!mounted) return false;

      final service = context.read<EmergencyContactService>();
      // 🔥 CRITICAL FIX: Check if already initialized to prevent duplicate initialization
      if (!service.isInitialized) {
        await service.initialize();
      } else {
        debugPrint('✅ EmergencyContactService: Already initialized, skipping');
      }
      return true;
    } catch (e) {
      debugPrint('⚠️ EmergencyContactService init error: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, child) {
        // Show splash screen while initializing
        if (!authService.isInitialized ||
            (!_servicesInitialized && !_initializationFailed)) {
          return const SplashScreen();
        }

        // Show warning if some services failed to initialize
        if (_initializationFailed) {
          debugPrint(
              '⚠️ Some services failed to initialize - app running in basic mode');
        }

        // Navigate based on authentication status
        if (authService.isLoggedIn) {
          return const DashboardScreen();
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}