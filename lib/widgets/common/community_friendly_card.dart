import 'package:flutter/material.dart';
import '../../theme/qride_theme.dart';

/// 🎨 Community-Friendly Card Widget
/// Designed for all age groups with accessibility and usability in mind
class CommunityFriendlyCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final double elevation;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool isHighlighted;
  final Widget? leading;
  final Widget? trailing;
  final String? title;
  final String? subtitle;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;

  const CommunityFriendlyCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 16,
    this.elevation = 2,
    this.onTap,
    this.semanticLabel,
    this.isHighlighted = false,
    this.leading,
    this.trailing,
    this.title,
    this.subtitle,
    this.titleStyle,
    this.subtitleStyle,
  });

  /// Large card for important actions (seniors-friendly)
  const CommunityFriendlyCard.large({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderColor,
    this.onTap,
    this.semanticLabel,
    this.isHighlighted = false,
    this.leading,
    this.trailing,
    this.title,
    this.subtitle,
    this.titleStyle,
    this.subtitleStyle,
  })
      : padding = const EdgeInsets.all(24),
        margin = const EdgeInsets.all(16),
        borderRadius = 20,
        elevation = 4;

  /// Compact card for secondary actions (youth-friendly)
  const CommunityFriendlyCard.compact({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderColor,
    this.onTap,
    this.semanticLabel,
    this.isHighlighted = false,
    this.leading,
    this.trailing,
    this.title,
    this.subtitle,
    this.titleStyle,
    this.subtitleStyle,
  })
      : padding = const EdgeInsets.all(16),
        margin = const EdgeInsets.all(8),
        borderRadius = 12,
        elevation = 1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardChild = _buildCardContent(context, theme);

    Widget card = Container(
      margin: margin ?? const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.cardColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: isHighlighted
              ? QRideColors.primaryBlue.withOpacity(0.3)
              : (borderColor ?? theme.colorScheme.outline.withOpacity(0.2)),
          width: isHighlighted ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isHighlighted
                ? QRideColors.primaryBlue.withOpacity(0.15)
                : theme.colorScheme.shadow.withOpacity(0.08),
            blurRadius: elevation * 3,
            offset: Offset(0, elevation),
            spreadRadius: isHighlighted ? 1 : 0,
          ),
        ],
      ),
      child: cardChild,
    );

    if (onTap != null) {
      card = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          splashColor: QRideColors.primaryBlue.withOpacity(0.1),
          highlightColor: QRideColors.primaryBlue.withOpacity(0.05),
          child: card,
        ),
      );
    }

    if (semanticLabel != null) {
      card = Semantics(
        label: semanticLabel,
        button: onTap != null,
        child: card,
      );
    }

    return card;
  }

  Widget _buildCardContent(BuildContext context, ThemeData theme) {
    if (title != null || subtitle != null || leading != null ||
        trailing != null) {
      return _buildStructuredContent(context, theme);
    }

    return Padding(
      padding: padding ?? const EdgeInsets.all(16),
      child: child,
    );
  }

  Widget _buildStructuredContent(BuildContext context, ThemeData theme) {
    return Padding(
      padding: padding ?? const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (leading != null || title != null || trailing != null) ...[
            Row(
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: 16),
                ],
                if (title != null) ...[
                  Expanded(
                    child: Text(
                      title!,
                      style: titleStyle ?? theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
                if (trailing != null) ...[
                  const SizedBox(width: 16),
                  trailing!,
                ],
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: subtitleStyle ?? theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 16),
          ],
          child,
        ],
      ),
    );
  }
}

/// 🎨 Community Action Card - For important actions with large touch targets
class CommunityActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color? iconColor;
  final Color? backgroundColor;
  final Gradient? gradient;
  final VoidCallback? onTap;
  final String? badge;
  final bool isEnabled;

  const CommunityActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.iconColor,
    this.backgroundColor,
    this.gradient,
    this.onTap,
    this.badge,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBackgroundColor = backgroundColor ?? theme.cardColor;
    final effectiveIconColor = iconColor ?? theme.colorScheme.primary;

    return CommunityFriendlyCard.large(
      onTap: isEnabled ? onTap : null,
      semanticLabel: '$title. $description. ${isEnabled
          ? 'Double tap to activate.'
          : 'Disabled.'}',
      backgroundColor: gradient != null ? null : effectiveBackgroundColor,
      isHighlighted: onTap != null && isEnabled,
      child: Container(
        decoration: gradient != null
            ? BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
        )
            : null,
        padding: gradient != null ? const EdgeInsets.all(20) : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon with background
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: gradient != null
                    ? Colors.white.withOpacity(0.2)
                    : effectiveIconColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Stack(
                children: [
                  Center(
                    child: Icon(
                      icon,
                      size: 36,
                      color: gradient != null
                          ? Colors.white
                          : effectiveIconColor,
                    ),
                  ),
                  if (badge != null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: QRideColors.error,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 20,
                          minHeight: 20,
                        ),
                        child: Text(
                          badge!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Title
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: gradient != null
                    ? Colors.white
                    : theme.colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 8),

            // Description
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: gradient != null
                    ? Colors.white.withOpacity(0.9)
                    : theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),

            if (!isEnabled) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Coming Soon',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 🎨 Community Info Card - For displaying information with good readability
class CommunityInfoCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? content;
  final IconData? icon;
  final Color? iconColor;
  final Color? backgroundColor;
  final InfoCardType type;
  final VoidCallback? onTap;
  final List<Widget>? actions;

  const CommunityInfoCard({
    super.key,
    required this.title,
    this.subtitle,
    this.content,
    this.icon,
    this.iconColor,
    this.backgroundColor,
    this.type = InfoCardType.neutral,
    this.onTap,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = _getTypeColors(theme);

    return CommunityFriendlyCard(
      backgroundColor: backgroundColor ?? colors.backgroundColor,
      borderColor: colors.borderColor,
      onTap: onTap,
      semanticLabel: '$title. ${subtitle ?? ''}',
      leading: icon != null
          ? Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: colors.iconBackgroundColor,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: iconColor ?? colors.iconColor,
          size: 24,
        ),
      )
          : null,
      title: title,
      subtitle: subtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (content != null) ...[
            content!,
            if (actions != null) const SizedBox(height: 16),
          ],
          if (actions != null) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: actions!,
            ),
          ],
        ],
      ),
    );
  }

  _TypeColors _getTypeColors(ThemeData theme) {
    switch (type) {
      case InfoCardType.success:
        return _TypeColors(
          backgroundColor: QRideColors.success.withOpacity(0.1),
          borderColor: QRideColors.success.withOpacity(0.3),
          iconColor: QRideColors.success,
          iconBackgroundColor: QRideColors.success.withOpacity(0.2),
        );
      case InfoCardType.warning:
        return _TypeColors(
          backgroundColor: QRideColors.warning.withOpacity(0.1),
          borderColor: QRideColors.warning.withOpacity(0.3),
          iconColor: QRideColors.warning,
          iconBackgroundColor: QRideColors.warning.withOpacity(0.2),
        );
      case InfoCardType.error:
        return _TypeColors(
          backgroundColor: QRideColors.error.withOpacity(0.1),
          borderColor: QRideColors.error.withOpacity(0.3),
          iconColor: QRideColors.error,
          iconBackgroundColor: QRideColors.error.withOpacity(0.2),
        );
      case InfoCardType.info:
        return _TypeColors(
          backgroundColor: QRideColors.info.withOpacity(0.1),
          borderColor: QRideColors.info.withOpacity(0.3),
          iconColor: QRideColors.info,
          iconBackgroundColor: QRideColors.info.withOpacity(0.2),
        );
      case InfoCardType.neutral:
        return _TypeColors(
          backgroundColor: theme.cardColor,
          borderColor: theme.colorScheme.outline.withOpacity(0.2),
          iconColor: theme.colorScheme.primary,
          iconBackgroundColor: theme.colorScheme.primary.withOpacity(0.1),
        );
    }
  }
}

class _TypeColors {
  final Color backgroundColor;
  final Color borderColor;
  final Color iconColor;
  final Color iconBackgroundColor;

  _TypeColors({
    required this.backgroundColor,
    required this.borderColor,
    required this.iconColor,
    required this.iconBackgroundColor,
  });
}

enum InfoCardType {
  neutral,
  success,
  warning,
  error,
  info,
}

/// 🎨 Community Button - Large, accessible buttons for all age groups
class CommunityButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Gradient? gradient;
  final ButtonSize size;
  final bool isLoading;
  final String? loadingText;

  const CommunityButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.gradient,
    this.size = ButtonSize.large,
    this.isLoading = false,
    this.loadingText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttonHeight = _getButtonHeight();
    final buttonPadding = _getButtonPadding();
    final fontSize = _getFontSize();

    Widget button = Container(
      height: buttonHeight,
      decoration: gradient != null
          ? BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: (backgroundColor ?? theme.colorScheme.primary).withOpacity(
                0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      )
          : null,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: gradient != null
              ? Colors.transparent
              : backgroundColor,
          foregroundColor: foregroundColor,
          shadowColor: Colors.transparent,
          elevation: 0,
          padding: buttonPadding,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          minimumSize: Size(double.infinity, buttonHeight),
        ),
        child: isLoading
            ? Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  foregroundColor ?? Colors.white,
                ),
              ),
            ),
            if (loadingText != null) ...[
              const SizedBox(width: 12),
              Text(
                loadingText!,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: fontSize + 4),
              const SizedBox(width: 12),
            ],
            Text(
              text,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      label: text,
      button: true,
      enabled: onPressed != null && !isLoading,
      child: button,
    );
  }

  double _getButtonHeight() {
    switch (size) {
      case ButtonSize.small:
        return 48;
      case ButtonSize.medium:
        return 56;
      case ButtonSize.large:
        return 64;
      case ButtonSize.extraLarge:
        return 72;
    }
  }

  EdgeInsetsGeometry _getButtonPadding() {
    switch (size) {
      case ButtonSize.small:
        return const EdgeInsets.symmetric(horizontal: 20, vertical: 12);
      case ButtonSize.medium:
        return const EdgeInsets.symmetric(horizontal: 24, vertical: 16);
      case ButtonSize.large:
        return const EdgeInsets.symmetric(horizontal: 28, vertical: 18);
      case ButtonSize.extraLarge:
        return const EdgeInsets.symmetric(horizontal: 32, vertical: 20);
    }
  }

  double _getFontSize() {
    switch (size) {
      case ButtonSize.small:
        return 14;
      case ButtonSize.medium:
        return 16;
      case ButtonSize.large:
        return 18;
      case ButtonSize.extraLarge:
        return 20;
    }
  }
}

enum ButtonSize {
  small,
  medium,
  large,
  extraLarge,
}