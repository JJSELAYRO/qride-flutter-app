import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../theme/color_schemes.dart';

/// Reusable QRide Logo widget that can be used throughout the app
class QRideLogo extends StatelessWidget {
  final double size;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final bool showShadow;
  final bool showGradient;
  final Color? backgroundColor;

  const QRideLogo({
    super.key,
    this.size = 50,
    this.padding,
    this.borderRadius = 14,
    this.showShadow = true,
    this.showGradient = true,
    this.backgroundColor,
  });

  /// Large logo for splash screens and headersaaaaaaaaaaa
  const QRideLogo.large({
    super.key,
    this.showShadow = true,
    this.showGradient = true,
    this.backgroundColor,
  }) : size = 120,
       padding = const EdgeInsets.all(16),
       borderRadius = 30;

  /// Medium logo for cards and sections
  const QRideLogo.medium({
    super.key,
    this.showShadow = true,
    this.showGradient = true,
    this.backgroundColor,
  }) : size = 80,
       padding = const EdgeInsets.all(12),
       borderRadius = 20;

  /// Small logo for headers and compact spaces
  const QRideLogo.small({
    super.key,
    this.showShadow = false,
    this.showGradient = true,
    this.backgroundColor,
  }) : size = 40,
       padding = const EdgeInsets.all(6),
       borderRadius = 10;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: size,
      height: size,
      padding: padding ?? EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(
        gradient: showGradient ? LinearGradient(
          colors: QRideColors.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ) : null,
        color: !showGradient
            ? (backgroundColor ?? theme.colorScheme.primary)
            : null,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: showShadow ? [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.3),
            blurRadius: size * 0.16,
            offset: Offset(0, size * 0.08),
          ),
        ] : null,
      ),
      child: _buildLogo(context),
    );
  }

  Widget _buildLogo(BuildContext context) {
    // Try PNG first
    return Image.asset(
      'assets/images/qride_logo.png',
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        // Fallback to clean SVG
        return SvgPicture.asset(
          'assets/images/qride_logo_clean.svg',
          width: size * 0.8,
          height: size * 0.8,
          fit: BoxFit.contain,
          placeholderBuilder: (context) => _fallbackIcon(context),
        );
      },
    );
  }

  Widget _fallbackIcon(BuildContext context) {
    return Icon(
      Icons.qr_code_scanner_rounded,
      color: Colors.white,
      size: size * 0.5,
    );
  }
}

/// QRide Logo with text for branding sections
class QRideLogoWithText extends StatelessWidget {
  final double logoSize;
  final double spacing;
  final TextStyle? textStyle;
  final String? subtitle;
  final MainAxisAlignment alignment;
  final bool vertical;

  const QRideLogoWithText({
    super.key,
    this.logoSize = 60,
    this.spacing = 16,
    this.textStyle,
    this.subtitle,
    this.alignment = MainAxisAlignment.center,
    this.vertical = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final logoWidget = QRideLogo(size: logoSize);

    final textWidget = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: vertical
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        ShaderMask(
          shaderCallback: (bounds) => LinearGradient(
            colors: QRideColors.primaryGradient,
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ).createShader(bounds),
          child: Text(
            'QRide',
            style:
                textStyle ??
                theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: logoSize * 0.4,
                  letterSpacing: 1.5,
                  color: Colors.white,
                ),
        ),
        ),
        if (subtitle != null) ...[
          SizedBox(height: spacing * 0.3),
          Text(
            subtitle!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );

    if (vertical) {
      return Column(
        mainAxisAlignment: alignment,
        children: [
          logoWidget,
          SizedBox(height: spacing),
          textWidget,
        ],
      );
    } else {
      return Row(
        mainAxisAlignment: alignment,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          logoWidget,
          SizedBox(width: spacing),
          textWidget,
        ],
      );
    }
  }
}