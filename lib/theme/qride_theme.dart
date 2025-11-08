import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';

/// 🎨 QRide Enhanced Community-Friendly Theme System
/// Designed for all age groups with accessibility and usability in mind
class QRideTheme {
  // Enhanced Primary Brand Colors with better accessibility
  static const Color primaryBlue = Color(
      0xFF2563EB); // Slightly darker for better contrast
  static const Color lightBlue = Color(
      0xFF60A5FA); // More accessible light blue
  static const Color deepBlue = Color(0xFF1E40AF); // Darker blue for emphasis
  static const Color trustGreen = Color(0xFF059669); // More vibrant green
  static const Color white = Color(0xFFFFFFFF); // Pure white background
  static const Color offWhite = Color(0xFFFAFBFC); // Warmer off-white

  // Enhanced Community-Friendly Colors
  static const Color lightGray = Color(0xFFF8FAFC); // Softer gray for cards
  static const Color mediumGray = Color(
      0xFF64748B); // Better contrast medium gray
  static const Color darkGray = Color(0xFF334155); // Easier to read dark gray
  static const Color borderGray = Color(0xFFE2E8F0); // Subtle borders

  // Enhanced Semantic Colors for all ages
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // New colors for better age-inclusive design
  static const Color elderlyFriendly = Color(
      0xFF6366F1); // Purple accent for seniors
  static const Color youthFriendly = Color(
      0xFF8B5CF6); // Vibrant purple for youth
  static const Color communityOrange = Color(
      0xFFF97316); // Warm community color

  // Enhanced Gradients with better visual appeal
  static const Gradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
  );

  static const Gradient communityGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
  );

  /// Enhanced Community-Friendly Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,

      // Enhanced Color Scheme for community use
      colorScheme: const ColorScheme.light(
        brightness: Brightness.light,
        primary: primaryBlue,
        onPrimary: white,
        primaryContainer: Color(0xFFDBEAFE),
        onPrimaryContainer: Color(0xFF1E3A8A),
        secondary: lightBlue,
        onSecondary: white,
        secondaryContainer: Color(0xFFE0F2FE),
        onSecondaryContainer: Color(0xFF0C4A6E),
        tertiary: trustGreen,
        onTertiary: white,
        tertiaryContainer: Color(0xFFD1FAE5),
        onTertiaryContainer: Color(0xFF064E3B),
        error: error,
        onError: white,
        errorContainer: Color(0xFFFEE2E2),
        onErrorContainer: Color(0xFF991B1B),
        background: white,
        onBackground: darkGray,
        surface: white,
        onSurface: darkGray,
        surfaceVariant: lightGray,
        onSurfaceVariant: mediumGray,
        outline: borderGray,
        outlineVariant: Color(0xFFF1F5F9),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: darkGray,
        onInverseSurface: white,
        inversePrimary: lightBlue,
        surfaceTint: Colors.transparent,
      ),

      // Enhanced Typography for all age groups (larger, more readable)
      textTheme: GoogleFonts.interTextTheme().copyWith(
        displayLarge: GoogleFonts.inter(
          fontSize: 64,
          // Increased from 57
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
          color: darkGray,
          height: 1.1,
        ),
        displayMedium: GoogleFonts.inter(
          fontSize: 50,
          // Increased from 45
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          color: darkGray,
          height: 1.2,
        ),
        displaySmall: GoogleFonts.inter(
          fontSize: 40,
          // Increased from 36
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          color: darkGray,
          height: 1.2,
        ),
        headlineLarge: GoogleFonts.inter(
          fontSize: 36,
          // Increased from 32
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          color: darkGray,
          height: 1.25,
        ),
        headlineMedium: GoogleFonts.inter(
          fontSize: 32,
          // Increased from 28
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          color: darkGray,
          height: 1.25,
        ),
        headlineSmall: GoogleFonts.inter(
          fontSize: 28,
          // Increased from 24
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          color: darkGray,
          height: 1.3,
        ),
        titleLarge: GoogleFonts.inter(
          fontSize: 24,
          // Increased from 22
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          color: darkGray,
          height: 1.3,
        ),
        titleMedium: GoogleFonts.inter(
          fontSize: 18,
          // Increased from 16
          fontWeight: FontWeight.w500,
          letterSpacing: 0.15,
          color: darkGray,
          height: 1.4,
        ),
        titleSmall: GoogleFonts.inter(
          fontSize: 16,
          // Increased from 14
          fontWeight: FontWeight.w500,
          letterSpacing: 0.1,
          color: darkGray,
          height: 1.4,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 18,
          // Increased from 16
          fontWeight: FontWeight.w400,
          letterSpacing: 0.15,
          color: darkGray,
          height: 1.6, // Increased line height for readability
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 16,
          // Increased from 14
          fontWeight: FontWeight.w400,
          letterSpacing: 0.25,
          color: darkGray,
          height: 1.6,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: 14,
          // Increased from 12
          fontWeight: FontWeight.w400,
          letterSpacing: 0.4,
          color: mediumGray,
          height: 1.5,
        ),
        labelLarge: GoogleFonts.inter(
          fontSize: 16,
          // Increased from 14
          fontWeight: FontWeight.w500,
          letterSpacing: 0.1,
          color: darkGray,
          height: 1.4,
        ),
        labelMedium: GoogleFonts.inter(
          fontSize: 14,
          // Increased from 12
          fontWeight: FontWeight.w500,
          letterSpacing: 0.5,
          color: mediumGray,
          height: 1.3,
        ),
        labelSmall: GoogleFonts.inter(
          fontSize: 12,
          // Increased from 11
          fontWeight: FontWeight.w500,
          letterSpacing: 0.5,
          color: mediumGray,
          height: 1.3,
        ),
      ),

      // Enhanced AppBar Theme with better accessibility
      appBarTheme: AppBarTheme(
        backgroundColor: white,
        foregroundColor: darkGray,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20, // Increased from 18
          fontWeight: FontWeight.w600,
          color: darkGray,
        ),
        iconTheme: const IconThemeData(
          color: darkGray,
          size: 26, // Increased from 24 for better touch targets
        ),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
        ),
      ),

      // Enhanced Card Theme with better visual hierarchy
      cardTheme: CardThemeData(
        elevation: 2,
        // Slight elevation for better depth perception
        shadowColor: primaryBlue.withOpacity(0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16), // Increased from 12
          side: BorderSide(color: borderGray, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        color: white,
        surfaceTintColor: Colors.transparent,
      ),

      // Enhanced Button Themes with larger touch targets
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryBlue,
          foregroundColor: white,
          elevation: 2,
          shadowColor: primaryBlue.withOpacity(0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          // Increased padding
          minimumSize: const Size(0, 56),
          // Increased from 44 for better accessibility
          textStyle: GoogleFonts.inter(
            fontSize: 16, // Increased from 14
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryBlue,
          side: BorderSide(color: primaryBlue, width: 1.5),
          // Thicker border
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          minimumSize: const Size(0, 56),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          // Increased padding
          minimumSize: const Size(0, 48),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),

      // Enhanced Input Theme with better accessibility
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightGray,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), // Increased from 8
          borderSide: BorderSide(color: borderGray, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderGray, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
              color: primaryBlue, width: 2.5), // Thicker focus border
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error, width: 2.5),
        ),
        contentPadding: const EdgeInsets.symmetric( // Increased padding
            horizontal: 20, vertical: 20),
        hintStyle: GoogleFonts.inter(
          color: mediumGray,
          fontSize: 16, // Increased from 14
          fontWeight: FontWeight.w400,
        ),
        labelStyle: GoogleFonts.inter(
          color: mediumGray,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        floatingLabelStyle: GoogleFonts.inter(
          color: primaryBlue,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),

      // Enhanced Scaffold Theme
      scaffoldBackgroundColor: white,

      // Enhanced Divider Theme
      dividerTheme: DividerThemeData(
        color: borderGray,
        thickness: 1,
        space: 1,
      ),

      // Enhanced SnackBar Theme
      snackBarTheme: SnackBarThemeData(
        backgroundColor: darkGray,
        contentTextStyle: GoogleFonts.inter(
          color: white,
          fontSize: 16, // Increased from 14
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        behavior: SnackBarBehavior.fixed,
        elevation: 4,
      ),

      // Enhanced Dialog Theme
      dialogTheme: DialogThemeData(
        backgroundColor: white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20), // Increased from 16
        ),
        elevation: 8,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20, // Increased from 18
          fontWeight: FontWeight.w600,
          color: darkGray,
        ),
        contentTextStyle: GoogleFonts.inter(
          fontSize: 16, // Increased from 14
          fontWeight: FontWeight.w400,
          color: darkGray,
          height: 1.6,
        ),
      ),

      // Enhanced IconButton Theme
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48), // Larger touch targets
          iconSize: 24,
        ),
      ),

      // Enhanced FAB Theme
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        sizeConstraints: BoxConstraints(
          minWidth: 64, // Larger FAB
          minHeight: 64,
        ),
        iconSize: 28,
      ),
    );
  }

  /// Enhanced Dark theme for system dark mode with community-friendly design
  static ThemeData get darkTheme {
    return lightTheme.copyWith(
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        brightness: Brightness.dark,
        primary: lightBlue,
        onPrimary: Color(0xFF1E3A8A),
        primaryContainer: Color(0xFF1E40AF),
        onPrimaryContainer: Color(0xFFDBEAFE),
        secondary: Color(0xFF60A5FA),
        onSecondary: Color(0xFF0C4A6E),
        secondaryContainer: Color(0xFF075985),
        onSecondaryContainer: Color(0xFFE0F2FE),
        tertiary: Color(0xFF34D399),
        onTertiary: Color(0xFF064E3B),
        tertiaryContainer: Color(0xFF065F46),
        onTertiaryContainer: Color(0xFFD1FAE5),
        error: Color(0xFFF87171),
        onError: Color(0xFF991B1B),
        errorContainer: Color(0xFFDC2626),
        onErrorContainer: Color(0xFFFEE2E2),
        background: Color(0xFF0F172A),
        onBackground: Color(0xFFF1F5F9),
        surface: Color(0xFF1E293B),
        onSurface: Color(0xFFF1F5F9),
        surfaceVariant: Color(0xFF334155),
        onSurfaceVariant: Color(0xFFCBD5E1),
        outline: Color(0xFF475569),
        outlineVariant: Color(0xFF3F4B5B),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
        inverseSurface: Color(0xFFF1F5F9),
        onInverseSurface: Color(0xFF0F172A),
        inversePrimary: primaryBlue,
        surfaceTint: Colors.transparent,
      ),
      scaffoldBackgroundColor: const Color(0xFF0F172A),
    );
  }
}

/// Enhanced QRide Colors for consistent community-friendly use
class QRideColors {
  static const Color primaryBlue = QRideTheme.primaryBlue;
  static const Color primary = primaryBlue;
  static const Color lightBlue = QRideTheme.lightBlue;
  static const Color deepBlue = QRideTheme.deepBlue;
  static const Color trustGreen = QRideTheme.trustGreen;
  static const Color white = QRideTheme.white;
  static const Color offWhite = QRideTheme.offWhite;
  static const Color lightGray = QRideTheme.lightGray;
  static const Color mediumGray = QRideTheme.mediumGray;
  static const Color darkGray = QRideTheme.darkGray;
  static const Color borderGray = QRideTheme.borderGray;

  // Enhanced Status Colors
  static const Color success = QRideTheme.success;
  static const Color successLight = Color(0xFF10B981);
  static const Color warning = QRideTheme.warning;
  static const Color warningLight = Color(0xFFF59E0B);
  static const Color error = QRideTheme.error;
  static const Color info = QRideTheme.info;

  // New Community Colors
  static const Color elderlyFriendly = QRideTheme.elderlyFriendly;
  static const Color youthFriendly = QRideTheme.youthFriendly;
  static const Color communityOrange = QRideTheme.communityOrange;

  // Enhanced Gradients
  static const List<Color> primaryGradient = [primaryBlue, lightBlue];
  static const List<Color> communityGradient = [elderlyFriendly, youthFriendly];
  static const List<Color> lightGradient = [white, lightGray];
}

/// Accessibility helpers for community-friendly design
class QRideAccessibility {
  /// Check if contrast meets community accessibility standards
  static bool meetsContrastRequirement(Color foreground, Color background) {
    final luminance1 = foreground.computeLuminance();
    final luminance2 = background.computeLuminance();
    final ratio = (luminance1 > luminance2)
        ? (luminance1 + 0.05) / (luminance2 + 0.05)
        : (luminance2 + 0.05) / (luminance1 + 0.05);
    return ratio >= 4.5; // WCAG AA standard
  }

  /// Get appropriate text color for community use
  static Color getTextColor(Color background) {
    return background.computeLuminance() > 0.5
        ? QRideColors.darkGray
        : QRideColors.white;
  }

  /// Get touch-friendly size for community use
  static double getTouchFriendlySize(double baseSize) {
    return baseSize < 44 ? 48 : baseSize +
        4; // Ensure minimum 48dp touch targets
  }
}