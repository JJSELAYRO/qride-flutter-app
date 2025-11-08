import 'package:flutter/material.dart';

/// FIREBENDER Size Configuration for QRide Safety App
/// Provides responsive sizing for Android devices from 320dp to 600dp+
/// Ensures consistent UI scaling across all supported screen sizes
class SizeConfig {
  static MediaQueryData? _mediaQueryData;
  static double? screenWidth;
  static double? screenHeight;
  static double? defaultSize;
  static Orientation? orientation;

  // Device breakpoints (FIREBENDER Specification)
  static const double smallDevice = 320; // Small phones
  static const double mediumDevice = 360; // Standard phones
  static const double largeDevice = 400; // Large phones
  static const double xlDevice = 480; // Very large phones
  static const double tabletDevice = 600; // Small tablets
  static const double desktopDevice = 800; // Large tablets/desktop

  /// Initialize size configuration with context
  static void init(BuildContext context) {
    _mediaQueryData = MediaQuery.of(context);
    screenWidth = _mediaQueryData!.size.width;
    screenHeight = _mediaQueryData!.size.height;
    orientation = _mediaQueryData!.orientation;

    // Set default size based on device orientation
    defaultSize = orientation == Orientation.landscape
        ? screenHeight! * 0.024 // 2.4% of screen height in landscape
        : screenWidth! * 0.024; // 2.4% of screen width in portrait
  }

  /// Get responsive width percentage
  /// Usage: SizeConfig.wp(50) returns 50% of screen width
  static double wp(double percentage) {
    assert(screenWidth !=
        null, 'SizeConfig not initialized. Call SizeConfig.init(context) first.');
    return (percentage / 100) * screenWidth!;
  }

  /// Get responsive height percentage  
  /// Usage: SizeConfig.hp(30) returns 30% of screen height
  static double hp(double percentage) {
    assert(screenHeight !=
        null, 'SizeConfig not initialized. Call SizeConfig.init(context) first.');
    return (percentage / 100) * screenHeight!;
  }

  /// Get responsive font size
  /// Automatically scales based on device size and accessibility settings
  static double sp(double fontSize) {
    assert(defaultSize !=
        null, 'SizeConfig not initialized. Call SizeConfig.init(context) first.');

    // Get text scale factor for accessibility
    final textScaleFactor = _mediaQueryData!.textScaler.scale(1.0);

    // Calculate base font size
    double scaledSize = fontSize * getScaleFactor();

    // Apply accessibility text scaling
    scaledSize *= textScaleFactor;

    // Ensure minimum readable size
    return scaledSize.clamp(10.0, 40.0);
  }

  /// Get device-specific scale factor
  static double getScaleFactor() {
    assert(screenWidth !=
        null, 'SizeConfig not initialized. Call SizeConfig.init(context) first.');

    if (screenWidth! <= smallDevice) {
      return 0.85; // Smaller scale for small devices
    } else if (screenWidth! <= mediumDevice) {
      return 0.9; // Slightly smaller for standard phones
    } else if (screenWidth! <= largeDevice) {
      return 1.0; // Normal scale for large phones
    } else if (screenWidth! <= xlDevice) {
      return 1.1; // Slightly larger for XL phones
    } else if (screenWidth! <= tabletDevice) {
      return 1.2; // Larger for tablets
    } else {
      return 1.3; // Largest for desktop-size screens
    }
  }

  /// Check if device is considered small
  static bool get isSmallDevice {
    assert(screenWidth !=
        null, 'SizeConfig not initialized. Call SizeConfig.init(context) first.');
    return screenWidth! <= smallDevice;
  }

  /// Check if device is tablet size or larger
  static bool get isTablet {
    assert(screenWidth !=
        null, 'SizeConfig not initialized. Call SizeConfig.init(context) first.');
    return screenWidth! >= tabletDevice;
  }

  /// Check if device is in landscape mode
  static bool get isLandscape {
    assert(orientation !=
        null, 'SizeConfig not initialized. Call SizeConfig.init(context) first.');
    return orientation == Orientation.landscape;
  }

  /// Get adaptive padding based on device size
  static EdgeInsets get defaultPadding {
    if (isSmallDevice) {
      return EdgeInsets.all(wp(4)); // 4% padding for small devices
    } else if (isTablet) {
      return EdgeInsets.all(wp(3)); // 3% padding for tablets
    } else {
      return EdgeInsets.all(wp(5)); // 5% padding for standard devices
    }
  }

  /// Get adaptive margin based on device size
  static EdgeInsets get defaultMargin {
    if (isSmallDevice) {
      return EdgeInsets.all(wp(2)); // 2% margin for small devices
    } else if (isTablet) {
      return EdgeInsets.all(wp(1.5)); // 1.5% margin for tablets
    } else {
      return EdgeInsets.all(wp(3)); // 3% margin for standard devices
    }
  }

  /// Get adaptive border radius
  static BorderRadius get defaultRadius {
    double radius = isSmallDevice ? wp(3) : wp(4);
    return BorderRadius.circular(radius);
  }

  /// Get adaptive icon size
  static double get iconSize {
    if (isSmallDevice) {
      return wp(6); // 6% of width for small devices
    } else if (isTablet) {
      return wp(4); // 4% of width for tablets
    } else {
      return wp(7); // 7% of width for standard devices
    }
  }

  /// Get adaptive button height
  static double get buttonHeight {
    if (isSmallDevice) {
      return hp(6); // 6% of height for small devices
    } else if (isTablet) {
      return hp(7); // 7% of height for tablets
    } else {
      return hp(7); // 7% of height for standard devices
    }
  }

  /// Get adaptive QR scanner overlay size
  static double get qrScannerSize {
    double size = screenWidth! < screenHeight! ? screenWidth! : screenHeight!;
    size = size * 0.7; // 70% of smaller dimension

    // Ensure minimum and maximum sizes
    return size.clamp(200.0, 400.0);
  }

  /// Get current device category as string (for debugging)
  static String get deviceCategory {
    assert(screenWidth !=
        null, 'SizeConfig not initialized. Call SizeConfig.init(context) first.');

    if (screenWidth! <= smallDevice) {
      return 'Small Phone';
    } else if (screenWidth! <= mediumDevice) {
      return 'Standard Phone';
    } else if (screenWidth! <= largeDevice) {
      return 'Large Phone';
    } else if (screenWidth! <= xlDevice) {
      return 'XL Phone';
    } else if (screenWidth! <= tabletDevice) {
      return 'Small Tablet';
    } else {
      return 'Large Tablet/Desktop';
    }
  }

  /// Legacy compatibility - Width multiplier (equivalent to wp(1))
  static double get widthMultiplier {
    assert(screenWidth !=
        null, 'SizeConfig not initialized. Call SizeConfig.init(context) first.');
    return screenWidth! / 100;
  }

  /// Legacy compatibility - Height multiplier (equivalent to hp(1))
  static double get heightMultiplier {
    assert(screenHeight !=
        null, 'SizeConfig not initialized. Call SizeConfig.init(context) first.');
    return screenHeight! / 100;
  }

  /// Debug information for development
  static Map<String, dynamic> get debugInfo {
    return {
      'screenWidth': screenWidth,
      'screenHeight': screenHeight,
      'orientation': orientation.toString(),
      'deviceCategory': deviceCategory,
      'scaleFactor': getScaleFactor(),
      'isSmallDevice': isSmallDevice,
      'isTablet': isTablet,
      'isLandscape': isLandscape,
    };
  }
}

/// Extension for easier usage of SizeConfig
extension SizeExtension on num {
  /// Convert number to responsive width percentage
  double get wp => SizeConfig.wp(toDouble());

  /// Convert number to responsive height percentage
  double get hp => SizeConfig.hp(toDouble());

  /// Convert number to responsive font size
  double get sp => SizeConfig.sp(toDouble());
}