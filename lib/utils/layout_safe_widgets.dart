import 'package:flutter/material.dart';

/// 🛡️ Layout Safe Widgets - Prevents overflow issues across all screen sizes
/// This utility provides responsive widgets that automatically adjust to prevent layout overflow
class LayoutSafeWidgets {

  /// Safe responsive container that prevents overflow
  static Widget safeContainer({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    Color? color,
    Decoration? decoration,
    BoxConstraints? constraints,
    double? width,
    double? height,
    AlignmentGeometry? alignment,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          Container(
            width: width?.clamp(0.0, constraints.maxWidth),
            height: height?.clamp(0.0, constraints.maxHeight),
            padding: padding,
            margin: margin,
            color: color,
            decoration: decoration,
            alignment: alignment,
            constraints: constraints,
            child: child,
          ),
    );
  }

  /// Safe responsive row that prevents horizontal overflow
  static Widget safeRow({
    required List<Widget> children,
    MainAxisAlignment mainAxisAlignment = MainAxisAlignment.start,
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center,
    MainAxisSize mainAxisSize = MainAxisSize.max,
    TextDirection? textDirection,
    VerticalDirection verticalDirection = VerticalDirection.down,
    TextBaseline? textBaseline,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // If content would overflow, use a scrollable row or wrap
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: IntrinsicHeight(
              child: Row(
                mainAxisAlignment: mainAxisAlignment,
                crossAxisAlignment: crossAxisAlignment,
                mainAxisSize: mainAxisSize,
                textDirection: textDirection,
                verticalDirection: verticalDirection,
                textBaseline: textBaseline,
                children: children,
              ),
            ),
          ),
        );
      },
    );
  }

  /// Safe responsive column that prevents vertical overflow
  static Widget safeColumn({
    required List<Widget> children,
    MainAxisAlignment mainAxisAlignment = MainAxisAlignment.start,
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center,
    MainAxisSize mainAxisSize = MainAxisSize.max,
    TextDirection? textDirection,
    VerticalDirection verticalDirection = VerticalDirection.down,
    TextBaseline? textBaseline,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicWidth(
              child: Column(
                mainAxisAlignment: mainAxisAlignment,
                crossAxisAlignment: crossAxisAlignment,
                mainAxisSize: mainAxisSize,
                textDirection: textDirection,
                verticalDirection: verticalDirection,
                textBaseline: textBaseline,
                children: children,
              ),
            ),
          ),
        );
      },
    );
  }

  /// Safe responsive text that adjusts font size to prevent overflow
  static Widget safeText(String text, {
    TextStyle? style,
    StrutStyle? strutStyle,
    TextAlign? textAlign,
    TextDirection? textDirection,
    Locale? locale,
    bool? softWrap,
    TextOverflow? overflow,
    double? textScaleFactor,
    int? maxLines,
    String? semanticsLabel,
    TextWidthBasis? textWidthBasis,
    TextHeightBehavior? textHeightBehavior,
    Color? selectionColor,
    double minFontSize = 8.0,
    double maxFontSize = 100.0,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: 1,
              maxWidth: constraints.maxWidth,
            ),
            child: Text(
              text,
              style: style,
              strutStyle: strutStyle,
              textAlign: textAlign,
              textDirection: textDirection,
              locale: locale,
              softWrap: softWrap ?? true,
              overflow: overflow ?? TextOverflow.ellipsis,
              textScaleFactor: textScaleFactor,
              maxLines: maxLines,
              semanticsLabel: semanticsLabel,
              textWidthBasis: textWidthBasis,
              textHeightBehavior: textHeightBehavior,
              selectionColor: selectionColor,
            ),
          ),
        );
      },
    );
  }

  /// Safe responsive card that adapts to screen size
  static Widget safeCard({
    required Widget child,
    Color? color,
    double? elevation,
    Color? shadowColor,
    Color? surfaceTintColor,
    ShapeBorder? shape,
    bool borderOnForeground = true,
    EdgeInsetsGeometry? margin,
    Clip? clipBehavior,
    bool semanticContainer = true,
    double maxWidth = double.infinity,
    double maxHeight = double.infinity,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: maxWidth.clamp(0.0, constraints.maxWidth),
              maxHeight: maxHeight.clamp(0.0, constraints.maxHeight),
            ),
            child: Card(
              color: color,
              elevation: elevation,
              shadowColor: shadowColor,
              surfaceTintColor: surfaceTintColor,
              shape: shape,
              borderOnForeground: borderOnForeground,
              margin: margin,
              clipBehavior: clipBehavior,
              semanticContainer: semanticContainer,
              child: child,
            ),
          ),
    );
  }

  /// Safe responsive button that adapts to screen size
  static Widget safeButton({
    required Widget child,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ValueChanged<bool>? onHover,
    ValueChanged<bool>? onFocusChange,
    ButtonStyle? style,
    bool autofocus = false,
    Clip clipBehavior = Clip.none,
    FocusNode? focusNode,
    bool isSemanticButton = true,
    double minWidth = 48.0,
    double maxWidth = double.infinity,
    double minHeight = 36.0,
    double maxHeight = double.infinity,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: minWidth.clamp(0.0, constraints.maxWidth),
              maxWidth: maxWidth.clamp(minWidth, constraints.maxWidth),
              minHeight: minHeight.clamp(0.0, constraints.maxHeight),
            ),
            child: ElevatedButton(
              onPressed: onPressed,
              onLongPress: onLongPress,
              onHover: onHover,
              onFocusChange: onFocusChange,
              style: style,
              autofocus: autofocus,
              clipBehavior: clipBehavior,
              focusNode: focusNode,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: child,
              ),
            ),
          ),
    );
  }

  /// Safe responsive padding that adjusts to screen size
  static Widget safePadding({
    required Widget child,
    required EdgeInsetsGeometry padding,
    double maxPaddingPercent = 0.1, // Max 10% of screen space for padding
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxPadding = constraints.biggest.shortestSide * maxPaddingPercent;

        EdgeInsets safePadding;
        if (padding is EdgeInsets) {
          safePadding = EdgeInsets.fromLTRB(
            padding.left.clamp(0.0, maxPadding),
            padding.top.clamp(0.0, maxPadding),
            padding.right.clamp(0.0, maxPadding),
            padding.bottom.clamp(0.0, maxPadding),
          );
        } else {
          safePadding = padding.resolve(TextDirection.ltr);
          safePadding = EdgeInsets.fromLTRB(
            safePadding.left.clamp(0.0, maxPadding),
            safePadding.top.clamp(0.0, maxPadding),
            safePadding.right.clamp(0.0, maxPadding),
            safePadding.bottom.clamp(0.0, maxPadding),
          );
        }

        return Padding(
          padding: safePadding,
          child: child,
        );
      },
    );
  }

  /// Safe responsive dialog that fits screen size
  static Widget safeDialog({
    required Widget child,
    String? title,
    List<Widget>? actions,
    EdgeInsetsGeometry? titlePadding,
    EdgeInsetsGeometry? contentPadding,
    EdgeInsetsGeometry? actionsPadding,
    double maxWidthPercent = 0.9,
    double maxHeightPercent = 0.8,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth * maxWidthPercent;
        final maxHeight = constraints.maxHeight * maxHeightPercent;

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          ),
          child: AlertDialog(
            title: title != null ? safeText(title) : null,
            content: SingleChildScrollView(child: child),
            actions: actions,
            titlePadding: titlePadding,
            contentPadding: contentPadding,
            actionsPadding: actionsPadding,
          ),
        );
      },
    );
  }

  /// Safe responsive list tile
  static Widget safeListTile({
    Widget? leading,
    Widget? title,
    Widget? subtitle,
    Widget? trailing,
    bool isThreeLine = false,
    bool? dense,
    VisualDensity? visualDensity,
    ShapeBorder? shape,
    ListTileStyle? style,
    Color? selectedColor,
    Color? iconColor,
    Color? textColor,
    EdgeInsetsGeometry? contentPadding,
    bool enabled = true,
    GestureTapCallback? onTap,
    GestureLongPressCallback? onLongPress,
    ValueChanged<bool>? onFocusChange,
    MouseCursor? mouseCursor,
    bool selected = false,
    Color? focusColor,
    Color? hoverColor,
    Color? splashColor,
    FocusNode? focusNode,
    bool autofocus = false,
    Color? tileColor,
    Color? selectedTileColor,
    bool? enableFeedback,
    double? horizontalTitleGap,
    double? minVerticalPadding,
    double? minLeadingWidth,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth),
          child: ListTile(
            leading: leading != null
                ? ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.15, // Max 15% for leading
              ),
              child: leading,
            )
                : null,
            title: title != null
                ? ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.6, // Max 60% for title
              ),
              child: title,
            )
                : null,
            subtitle: subtitle,
            trailing: trailing != null
                ? ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.15, // Max 15% for trailing
              ),
              child: trailing,
            )
                : null,
            isThreeLine: isThreeLine,
            dense: dense,
            visualDensity: visualDensity,
            shape: shape,
            style: style,
            selectedColor: selectedColor,
            iconColor: iconColor,
            textColor: textColor,
            contentPadding: contentPadding,
            enabled: enabled,
            onTap: onTap,
            onLongPress: onLongPress,
            onFocusChange: onFocusChange,
            mouseCursor: mouseCursor,
            selected: selected,
            focusColor: focusColor,
            hoverColor: hoverColor,
            splashColor: splashColor,
            focusNode: focusNode,
            autofocus: autofocus,
            tileColor: tileColor,
            selectedTileColor: selectedTileColor,
            enableFeedback: enableFeedback,
            horizontalTitleGap: horizontalTitleGap,
            minVerticalPadding: minVerticalPadding,
            minLeadingWidth: minLeadingWidth,
          ),
        );
      },
    );
  }

  /// Check if device is tablet/large screen
  static bool isTablet(BuildContext context) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    return screenWidth >= 768;
  }

  /// Check if device is phone/small screen
  static bool isPhone(BuildContext context) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    return screenWidth < 768;
  }

  /// Get responsive font size based on screen size
  static double getResponsiveFontSize(BuildContext context,
      double baseFontSize) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final screenHeight = MediaQuery
        .of(context)
        .size
        .height;
    final shortestSide = screenWidth < screenHeight
        ? screenWidth
        : screenHeight;

    // Scale font size based on shortest side
    final scaleFactor = (shortestSide / 360).clamp(0.8, 1.5); // Base on 360dp
    return (baseFontSize * scaleFactor).clamp(10.0, 30.0);
  }

  /// Get responsive spacing based on screen size
  static double getResponsiveSpacing(BuildContext context, double baseSpacing) {
    final screenWidth = MediaQuery
        .of(context)
        .size
        .width;
    final scaleFactor = (screenWidth / 360).clamp(0.8, 1.2);
    return baseSpacing * scaleFactor;
  }
}

/// Extension for easy responsive sizing
extension ResponsiveSize on num {
  /// Convert to responsive width
  double w(BuildContext context) =>
      this * MediaQuery
          .of(context)
          .size
          .width / 360;

  /// Convert to responsive height  
  double h(BuildContext context) =>
      this * MediaQuery
          .of(context)
          .size
          .height / 640;

  /// Convert to responsive size based on shortest side
  double r(BuildContext context) {
    final size = MediaQuery
        .of(context)
        .size;
    final shortestSide = size.width < size.height ? size.width : size.height;
    return this * shortestSide / 360;
  }
}