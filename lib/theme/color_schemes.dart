import 'package:flutter/material.dart';

// QRide Safety App Color Scheme - FIREBENDER Specification
// Primary: #007BFF, Secondary: #004E92, Background: #F8FAFF

const ColorScheme qrideLightColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF007BFF),
  // FIREBENDER Primary: #007BFF
  onPrimary: Color(0xFFFFFFFF),
  // White text on primary
  primaryContainer: Color(0xFFCCE7FF),
  // Light blue container
  onPrimaryContainer: Color(0xFF003D7A),
  // Dark blue text on container
  secondary: Color(0xFF004E92),
  // FIREBENDER Secondary: #004E92
  onSecondary: Color(0xFFFFFFFF),
  // White text on secondary
  secondaryContainer: Color(0xFFB3CCFF),
  // Light secondary container
  onSecondaryContainer: Color(0xFF002749),
  // Dark text on secondary container
  tertiary: Color(0xFF28A745),
  // Success green
  onTertiary: Color(0xFFFFFFFF),
  // White text on tertiary
  tertiaryContainer: Color(0xFFD4EDDA),
  // Light green container
  onTertiaryContainer: Color(0xFF155724),
  // Dark green text
  error: Color(0xFFDC3545),
  // Bootstrap danger red
  onError: Color(0xFFFFFFFF),
  // White text on error
  errorContainer: Color(0xFFF8D7DA),
  // Light red container
  onErrorContainer: Color(0xFF721C24),
  // Dark red text
  background: Color(0xFFF8FAFF),
  // FIREBENDER Background: #F8FAFF
  onBackground: Color(0xFF1A1A1A),
  // Dark text on background
  surface: Color(0xFFFFFFFF),
  // White surface
  onSurface: Color(0xFF1A1A1A),
  // Dark text on surface
  surfaceContainerHighest: Color(0xFFF0F4FF),
  // Very light blue surface
  onSurfaceVariant: Color(0xFF666666),
  // Medium grey text
  outline: Color(0xFFCCCCCC),
  // Light grey outline
  outlineVariant: Color(0xFFE6E6E6),
  // Very light grey outline
  shadow: Color(0xFF000000),
  // Black shadow
  scrim: Color(0xFF000000),
  // Black scrim
  inverseSurface: Color(0xFF2D2D2D),
  // Dark surface for inverse
  onInverseSurface: Color(0xFFFFFFFF),
  // White text on inverse
  inversePrimary: Color(0xFF66B3FF),
  // Light blue for inverse
  surfaceTint: Color(0xFF007BFF), // Primary color tint
);

const ColorScheme qrideDarkColorScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF66B3FF),
  // Lighter blue for dark mode
  onPrimary: Color(0xFF003D7A),
  // Dark blue text
  primaryContainer: Color(0xFF005CB8),
  // Medium blue container
  onPrimaryContainer: Color(0xFFCCE7FF),
  // Light blue text
  secondary: Color(0xFF668CFF),
  // Lighter secondary for dark
  onSecondary: Color(0xFF002749),
  // Dark text
  secondaryContainer: Color(0xFF003D7A),
  // Dark blue container
  onSecondaryContainer: Color(0xFFB3CCFF),
  // Light blue text
  tertiary: Color(0xFF5CBF73),
  // Light green for dark mode
  onTertiary: Color(0xFF155724),
  // Dark green text
  tertiaryContainer: Color(0xFF1E7E34),
  // Medium green container
  onTertiaryContainer: Color(0xFFD4EDDA),
  // Light green text
  error: Color(0xFFFF6B7A),
  // Light red for dark mode
  onError: Color(0xFF721C24),
  // Dark red text
  errorContainer: Color(0xFFB71C1C),
  // Dark red container
  onErrorContainer: Color(0xFFF8D7DA),
  // Light red text
  background: Color(0xFF0D1117),
  // Very dark background
  onBackground: Color(0xFFFFFFFF),
  // White text
  surface: Color(0xFF161B22),
  // Dark surface
  onSurface: Color(0xFFFFFFFF),
  // White text
  surfaceContainerHighest: Color(0xFF21262D),
  // Dark container
  onSurfaceVariant: Color(0xFFB3B3B3),
  // Light grey text
  outline: Color(0xFF484F58),
  // Medium grey outline
  outlineVariant: Color(0xFF30363D),
  // Dark grey outline
  shadow: Color(0xFF000000),
  // Black shadow
  scrim: Color(0xFF000000),
  // Black scrim
  inverseSurface: Color(0xFFFFFFFF),
  // White inverse surface
  onInverseSurface: Color(0xFF0D1117),
  // Dark text on inverse
  inversePrimary: Color(0xFF007BFF),
  // Primary for inverse
  surfaceTint: Color(0xFF66B3FF), // Light blue tint
);

// QRide Safety Specific Colors - FIREBENDER Enhanced
class QRideColors {
  // Primary Brand Colors (FIREBENDER Spec)
  static const Color primaryBlue = Color(0xFF007BFF); // #007BFF
  static const Color primary = primaryBlue; // Alias for primaryBlue
  static const Color secondaryNavy = Color(0xFF004E92); // #004E92
  static const Color backgroundTint = Color(0xFFF8FAFF); // #F8FAFF

  // Status Colors (Semantic)
  static const Color successGreen = Color(0xFF28A745); // Bootstrap success
  static const Color successLight = Color(0xFF28A745); // Used throughout app
  static const Color warningOrange = Color(0xFFFFC107); // Bootstrap warning
  static const Color warningLight = Color(0xFFFFC107); // Used throughout app
  static const Color dangerRed = Color(0xFFDC3545); // Bootstrap danger
  static const Color infoBlue = Color(0xFF17A2B8); // Bootstrap info

  // Message/Ride Status Colors (Missing ones)
  static const Color statusPending = Color(0xFFFFC107); // Orange for pending
  static const Color statusSent = Color(0xFF28A745); // Green for sent
  static const Color statusFailed = Color(0xFFDC3545); // Red for failed
  static const Color statusDelivered = Color(0xFF007BFF); // Blue for delivered

  // QR Scanner Specific
  static const Color scannerOverlay = Color(0x99000000); // 60% black overlay
  static const Color scannerSuccess = Color(
      0xFF28A745); // Green for successful scan
  static const Color scannerError = Color(0xFFDC3545); // Red for scan error
  static const Color scannerFrame = Color(0xFFFFFFFF); // White scanner frame

  // Message Status Colors
  static const Color messageSent = Color(0xFF28A745); // Green
  static const Color messagePending = Color(0xFFFFC107); // Orange
  static const Color messageFailed = Color(0xFFDC3545); // Red
  static const Color messageDelivered = Color(0xFF007BFF); // Blue

  // Gradient Collections (FIREBENDER Style)
  static const List<Color> primaryGradient = [
    Color(0xFF007BFF), // Primary blue
    Color(0xFF0056CC), // Darker blue
  ];

  static const List<Color> secondaryGradient = [
    Color(0xFF004E92), // Secondary navy
    Color(0xFF003366), // Darker navy
  ];

  static const List<Color> successGradient = [
    Color(0xFF28A745), // Success green
    Color(0xFF1E7E34), // Darker green
  ];

  static const List<Color> warningGradient = [
    Color(0xFFFFC107), // Warning orange
    Color(0xFFE0A800), // Darker orange
  ];

  // Surface Colors for Material 3
  static const Color surfaceElevated1 = Color(0xFFFBFCFF); // Slight tint
  static const Color surfaceElevated2 = Color(0xFFF5F7FF); // More tint
  static const Color surfaceElevated3 = Color(0xFFEDF2FF); // Strong tint

  // Text Colors (High Contrast - Accessibility)
  static const Color textPrimary = Color(0xFF1A1A1A); // Very dark grey
  static const Color textSecondary = Color(0xFF666666); // Medium grey
  static const Color textTertiary = Color(0xFF999999); // Light grey
  static const Color textInverse = Color(0xFFFFFFFF); // White

  // Border & Outline Colors
  static const Color borderLight = Color(0xFFE6E6E6); // Light border
  static const Color borderMedium = Color(0xFFCCCCCC); // Medium border
  static const Color borderDark = Color(0xFF999999); // Dark border

  // Accessibility Helpers
  static bool meetsContrastRequirement(Color foreground, Color background) {
    final luminance1 = foreground.computeLuminance();
    final luminance2 = background.computeLuminance();
    final ratio = (luminance1 > luminance2)
        ? (luminance1 + 0.05) / (luminance2 + 0.05)
        : (luminance2 + 0.05) / (luminance1 + 0.05);
    return ratio >= 4.5; // WCAG AA standard
  }
}