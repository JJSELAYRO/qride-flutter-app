import 'package:flutter/material.dart';

/// Responsive QRide logo widget that adapts to different screen sizes
/// Ensures the logo looks perfect on all devices from small phones to tablets
class ResponsiveLogo extends StatelessWidget {
  final double? width;
  final double? height;
  final bool showFallback;
  final Color? fallbackColor;
  final double? fallbackIconSize;
  final BoxFit fit;
  final bool enableGlow;
  final List<Color>? glowColors;
  final Animation<double>? pulseAnimation;
  final AnimationController? pulseController;
  final bool enableScanningLine;
  final bool enableCornerDecorations;

  const ResponsiveLogo({
    super.key,
    this.width,
    this.height,
    this.showFallback = true,
    this.fallbackColor,
    this.fallbackIconSize,
    this.fit = BoxFit.contain,
    this.enableGlow = false,
    this.glowColors,
    this.pulseAnimation,
    this.pulseController,
    this.enableScanningLine = false,
    this.enableCornerDecorations = false,
  });

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery
        .of(context)
        .size;
    final theme = Theme.of(context);

    // Calculate responsive dimensions based on screen size
    final responsiveDimensions = _calculateResponsiveDimensions(screenSize);

    final logoWidth = width ?? responsiveDimensions.width;
    final logoHeight = height ?? responsiveDimensions.height;

    Widget logoWidget = _buildLogoContainer(
        context, theme, logoWidth, logoHeight);

    // Add glow effect if enabled
    if (enableGlow && pulseAnimation != null) {
      logoWidget =
          _buildAnimatedGlowEffect(logoWidget, logoWidth, logoHeight, theme);
    } else if (enableGlow) {
      logoWidget = _buildGlowEffect(logoWidget, logoWidth, logoHeight, theme);
    }

    return logoWidget;
  }

  /// Calculate responsive dimensions based on screen size
  ResponsiveDimensions _calculateResponsiveDimensions(Size screenSize) {
    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;
    final isTablet = screenWidth > 600 || screenHeight > 900;
    final isSmallPhone = screenWidth < 350 || screenHeight < 600;

    double logoSize;

    if (isTablet) {
      // Larger screens - tablets, foldables
      logoSize = screenWidth * 0.25; // 25% of screen width
    } else if (isSmallPhone) {
      // Small phones - ensure logo isn't too big
      logoSize = screenWidth * 0.30; // 30% of screen width
    } else {
      // Standard phones
      logoSize = screenWidth * 0.35; // 35% of screen width
    }

    // Ensure minimum and maximum sizes
    logoSize = logoSize.clamp(80.0, 200.0);

    return ResponsiveDimensions(width: logoSize, height: logoSize);
  }


  /// Build the main logo container with all effects
  Widget _buildLogoContainer(BuildContext context, ThemeData theme,
      double logoWidth, double logoHeight) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Background glow effect (if pulse animation is provided)
        if (enableGlow && pulseAnimation != null)
          ScaleTransition(
            scale: pulseAnimation!,
            child: Container(
              width: logoWidth * 1.15,
              height: logoHeight * 1.15,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    theme.colorScheme.onPrimary.withOpacity(0.3),
                    theme.colorScheme.onPrimary.withOpacity(0.1),
                    Colors.transparent,
                  ],
                  stops: const [0.1, 0.5, 1.0],
                ),
              ),
            ),
          ),

        // Main logo container
        Container(
          width: logoWidth,
          height: logoHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.onPrimary,
                theme.colorScheme.onPrimary.withOpacity(0.9),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(logoWidth * 0.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: logoWidth * 0.2,
                offset: Offset(0, logoHeight * 0.1),
              ),
              BoxShadow(
                color: theme.colorScheme.primary.withOpacity(0.4),
                blurRadius: logoWidth * 0.15,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(logoWidth * 0.2),
            child: Stack(
              children: [
                // Official QRide Logo
                Center(
                  child: Image.asset(
                    'assets/images/qride_logo.png',
                    width: logoWidth * 0.85,
                    height: logoHeight * 0.85,
                    fit: fit,
                    errorBuilder: showFallback ? (context, error, stackTrace) {
                      return _buildFallbackIcon(theme, logoWidth, logoHeight);
                    } : null,
                  ),
                ),

                // Animated scanning line overlay (if enabled and animation provided)
                if (enableScanningLine && pulseController != null)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: AnimatedBuilder(
                      animation: pulseController!,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(0, pulseController!.value *
                              logoHeight),
                          child: Container(
                            height: 2,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withOpacity(0.0),
                                  Colors.white.withOpacity(0.8),
                                  Colors.white.withOpacity(0.0),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                // Corner decorations (if enabled)
                if (enableCornerDecorations)
                  ..._buildCornerDecorations(theme, logoWidth, logoHeight),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Build fallback icon when logo image fails
  Widget _buildFallbackIcon(ThemeData theme, double logoWidth,
      double logoHeight) {
    return Icon(
      Icons.qr_code_scanner_rounded,
      size: (logoWidth * 0.5).clamp(40.0, 80.0),
      color: theme.colorScheme.primary,
    );
  }

  /// Build corner decorations for the logo
  List<Widget> _buildCornerDecorations(ThemeData theme, double logoWidth,
      double logoHeight) {
    final cornerSize = (logoWidth * 0.08).clamp(8.0, 16.0);
    final cornerOffset = logoWidth * 0.1;

    return [
      // Top Left Corner
      Positioned(
        top: cornerOffset,
        left: cornerOffset,
        child: Container(
          width: cornerSize,
          height: cornerSize,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
            ),
          ),
        ),
      ),

      // Top Right Corner
      Positioned(
        top: cornerOffset,
        right: cornerOffset,
        child: Container(
          width: cornerSize,
          height: cornerSize,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(4),
            ),
          ),
        ),
      ),

      // Bottom Left Corner
      Positioned(
        bottom: cornerOffset,
        left: cornerOffset,
        child: Container(
          width: cornerSize,
          height: cornerSize,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(4),
            ),
          ),
        ),
      ),

      // Bottom Right Corner
      Positioned(
        bottom: cornerOffset,
        right: cornerOffset,
        child: Container(
          width: cornerSize,
          height: cornerSize,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: const BorderRadius.only(
              bottomRight: Radius.circular(4),
            ),
          ),
        ),
      ),
    ];
  }

  /// Build animated glow effect with pulse animation
  Widget _buildAnimatedGlowEffect(Widget logoWidget, double width,
      double height, ThemeData theme) {
    if (pulseAnimation == null) return logoWidget;

    return Stack(
      alignment: Alignment.center,
      children: [
        // Animated outer glow
        ScaleTransition(
          scale: pulseAnimation!,
          child: Container(
            width: width * 1.6,
            height: height * 1.6,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: glowColors ?? [
                  theme.colorScheme.primary.withOpacity(0.2),
                  theme.colorScheme.secondary.withOpacity(0.1),
                  Colors.transparent,
                ],
                stops: const [0.1, 0.5, 1.0],
              ),
              shape: BoxShape.circle,
            ),
          ),
        ),
        // Logo
        logoWidget,
      ],
    );
  }

  /// Build glow effect around the logo
  Widget _buildGlowEffect(Widget logoWidget, double width, double height,
      ThemeData theme) {
    final effectiveGlowColors = glowColors ?? [
      theme.colorScheme.primary.withOpacity(0.3),
      theme.colorScheme.secondary.withOpacity(0.2),
      Colors.transparent,
    ];

    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer glow
        Container(
          width: width * 1.4,
          height: height * 1.4,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: effectiveGlowColors,
              stops: const [0.1, 0.5, 1.0],
            ),
            shape: BoxShape.circle,
          ),
        ),
        // Inner glow
        Container(
          width: width * 1.2,
          height: height * 1.2,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [
                theme.colorScheme.primary.withOpacity(0.2),
                Colors.transparent,
              ],
              stops: const [0.3, 1.0],
            ),
            shape: BoxShape.circle,
          ),
        ),
        // Logo
        logoWidget,
      ],
    );
  }
}

/// Helper class for responsive dimensions
class ResponsiveDimensions {
  final double width;
  final double height;

  const ResponsiveDimensions({
    required this.width,
    required this.height,
  });
}

/// Device size helper for responsive design
class DeviceSize {
  static bool isTablet(BuildContext context) {
    final size = MediaQuery
        .of(context)
        .size;
    return size.width > 600 || size.height > 900;
  }

  static bool isSmallPhone(BuildContext context) {
    final size = MediaQuery
        .of(context)
        .size;
    return size.width < 350 || size.height < 600;
  }

  static bool isLargePhone(BuildContext context) {
    final size = MediaQuery
        .of(context)
        .size;
    return size.width > 400 && size.height > 700;
  }

  static double getResponsiveLogoSize(BuildContext context) {
    final size = MediaQuery
        .of(context)
        .size;
    final screenWidth = size.width;

    if (isTablet(context)) {
      return screenWidth * 0.20; // 20% for tablets
    } else if (isSmallPhone(context)) {
      return screenWidth * 0.28; // 28% for small phones  
    } else if (isLargePhone(context)) {
      return screenWidth * 0.32; // 32% for large phones
    } else {
      return screenWidth * 0.30; // 30% for standard phones
    }
  }
}