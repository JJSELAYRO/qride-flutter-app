import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:go_router/go_router.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/driver_service.dart';
import 'services/analytics_service.dart';
import 'screens/login_screen.dart';
import 'screens/modern_dashboard_screen.dart'; // 🎨 New modern dashboard
import 'screens/drivers_screen.dart';
import 'screens/analytics_screen.dart';
import 'screens/users_screen.dart';
import 'screens/ride_monitoring_screen.dart'; // Updated ride monitoring

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    debugPrint('🎉 QRide Modern Web Admin Dashboard Initialized');
    debugPrint('🔥 Firebase Project: qride-new-2025');
    debugPrint('🌐 Real-time sync with mobile app enabled');
    debugPrint('🎨 Modern animated UI loaded');
  } catch (e) {
    debugPrint('❌ Firebase initialization error: $e');
    debugPrint('📱 Running in offline mode');
  }

  runApp(const QRideWebAdmin());
}

class QRideWebAdmin extends StatelessWidget {
  const QRideWebAdmin({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => DriverService()),
        ChangeNotifierProvider(create: (_) => AnalyticsService()),
      ],
      child: Consumer<AuthService>(
        builder: (context, authService, child) {
          return MaterialApp.router(
            title: 'QRide Modern Admin Dashboard',
            debugShowCheckedModeBanner: false,
            theme: _buildModernTheme(),
            routerConfig: _buildRouter(authService),
            builder: (context, child) =>
                ResponsiveBreakpoints.builder(
                  child: child!,
                  breakpoints: [
                    const Breakpoint(start: 0, end: 450, name: MOBILE),
                    const Breakpoint(start: 451, end: 800, name: TABLET),
                    const Breakpoint(start: 801, end: 1920, name: DESKTOP),
                    const Breakpoint(
                        start: 1921, end: double.infinity, name: '4K'),
                  ],
                ),
          );
        },
      ),
    );
  }

  ThemeData _buildModernTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2563EB),
        brightness: Brightness.light,
      ).copyWith(
        primary: const Color(0xFF2563EB),
        secondary: const Color(0xFF8B5CF6),
        // Purple accent
        tertiary: const Color(0xFF10B981),
        // Green
        surface: Colors.white,
        background: const Color(0xFFF8FAFC),
        error: const Color(0xFFEF4444),
        surfaceVariant: const Color(0xFFF1F5F9),
        onSurface: const Color(0xFF1F2937),
        onSurfaceVariant: const Color(0xFF64748B),
      ),
      textTheme: GoogleFonts.interTextTheme().apply(
        bodyColor: const Color(0xFF1F2937),
        displayColor: const Color(0xFF111827),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16), // More rounded
          side: BorderSide(
            color: Colors.grey[200]!,
            width: 1,
          ),
        ),
        color: Colors.white,
        shadowColor: Colors.black.withOpacity(0.1),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12), // More rounded
          ),
          shadowColor: const Color(0xFF2563EB).withOpacity(0.3),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2563EB), width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 12),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF111827),
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Color(0xFF111827),
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
      // Modern floating action button
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  GoRouter _buildRouter(AuthService authService) {
    return GoRouter(
      initialLocation: '/',
      redirect: (context, state) {
        final isAuthenticated = authService.isAuthenticated;
        final isLoginRoute = state.fullPath == '/login';

        // For testing purposes, allow access without authentication
        // Remove this in production
        if (!isAuthenticated && !isLoginRoute) {
          debugPrint('🔓 Testing mode: Allowing unauthenticated access');
          // return '/login'; // Uncomment for production
        }

        // If authenticated and on login page, redirect to dashboard
        if (isAuthenticated && isLoginRoute) {
          return '/';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/',
          name: 'dashboard',
          builder: (context,
              state) => const ModernDashboardScreen(), // 🎨 New modern dashboard
        ),
        GoRoute(
          path: '/drivers',
          name: 'drivers',
          builder: (context, state) => const DriversScreen(),
        ),
        GoRoute(
          path: '/monitoring',
          name: 'monitoring',
          builder: (context, state) => const RideMonitoringScreen(),
        ),
        GoRoute(
          path: '/analytics',
          name: 'analytics',
          builder: (context, state) => const AnalyticsScreen(),
        ),
        GoRoute(
          path: '/users',
          name: 'users',
          builder: (context, state) => const UsersScreen(),
        ),
      ],
    );
  }
}