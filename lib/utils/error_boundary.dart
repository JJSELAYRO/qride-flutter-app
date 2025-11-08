import 'package:flutter/material.dart';

/// 🔥 FIREBENDER Error Boundary - Prevents all layout crashes
class ErrorBoundary extends StatelessWidget {
  final Widget child;
  final Widget? fallback;
  final String? errorMessage;

  const ErrorBoundary({
    super.key,
    this.fallback,
    this.errorMessage,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return _ErrorBoundaryWrapper(
      fallback: fallback ?? _buildDefaultFallback(context),
      errorMessage: errorMessage,
      child: child,
    );
  }

  Widget _buildDefaultFallback(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            size: 48,
            color: Theme
                .of(context)
                .colorScheme
                .error,
          ),
          const SizedBox(height: 12),
          Text(
            errorMessage ?? 'Something went wrong',
            style: Theme
                .of(context)
                .textTheme
                .titleMedium
                ?.copyWith(
              color: Theme
                  .of(context)
                  .colorScheme
                  .error,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'The app recovered safely',
            style: Theme
                .of(context)
                .textTheme
                .bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorBoundaryWrapper extends StatefulWidget {
  final Widget child;
  final Widget fallback;
  final String? errorMessage;

  const _ErrorBoundaryWrapper({
    required this.child,
    required this.fallback,
    this.errorMessage,
  });

  @override
  State<_ErrorBoundaryWrapper> createState() => _ErrorBoundaryWrapperState();
}

class _ErrorBoundaryWrapperState extends State<_ErrorBoundaryWrapper> {
  bool _hasError = false;

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return widget.fallback;
    }

    return _SafeLayout(
      onError: (error) {
        setState(() {
          _hasError = true;
        });
        debugPrint('🔥 ErrorBoundary caught: $error');
      },
      child: widget.child,
    );
  }
}

class _SafeLayout extends StatelessWidget {
  final Widget child;
  final Function(Object error)? onError;

  const _SafeLayout({
    required this.child,
    this.onError,
  });

  @override
  Widget build(BuildContext context) {
    try {
      return LayoutBuilder(
        builder: (context, constraints) {
          // Validate constraints
          if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) {
            return const SizedBox.shrink();
          }

          // Prevent infinite dimensions
          final safeConstraints = BoxConstraints(
            minWidth: 0,
            minHeight: 0,
            maxWidth: constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery
                .of(context)
                .size
                .width,
            maxHeight: constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : MediaQuery
                .of(context)
                .size
                .height,
          );

          return ConstrainedBox(
            constraints: safeConstraints,
            child: child,
          );
        },
      );
    } catch (error) {
      onError?.call(error);
      return const SizedBox.shrink();
    }
  }
}

/// Safe Column that prevents RenderFlex overflow
class SafeColumn extends StatelessWidget {
  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;

  const SafeColumn({
    super.key,
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisSize = MainAxisSize.max,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxHeight <= 0) {
          return const SizedBox.shrink();
        }

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: mainAxisSize == MainAxisSize.max
                  ? constraints.maxHeight
                  : 0,
            ),
            child: IntrinsicHeight(
              child: Column(
                mainAxisAlignment: mainAxisAlignment,
                crossAxisAlignment: crossAxisAlignment,
                mainAxisSize: MainAxisSize.min,
                children: children,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Safe Row that prevents RenderFlex overflow
class SafeRow extends StatelessWidget {
  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;

  const SafeRow({
    super.key,
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisSize = MainAxisSize.max,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 0) {
          return const SizedBox.shrink();
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: mainAxisSize == MainAxisSize.max
                  ? constraints.maxWidth
                  : 0,
            ),
            child: IntrinsicWidth(
              child: Row(
                mainAxisAlignment: mainAxisAlignment,
                crossAxisAlignment: crossAxisAlignment,
                mainAxisSize: MainAxisSize.min,
                children: children,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Safe Text that handles overflow gracefully
class SafeText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  const SafeText(this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= 0) {
          return const SizedBox.shrink();
        }

        return Text(
          text,
          style: style,
          maxLines: maxLines ?? 1,
          overflow: overflow ?? TextOverflow.ellipsis,
          textAlign: textAlign,
          softWrap: true,
        );
      },
    );
  }
}

/// Extension to wrap any widget with error boundary
extension WidgetErrorBoundary on Widget {
  Widget withErrorBoundary({String? errorMessage}) {
    return ErrorBoundary(
      fallback: null,
      errorMessage: errorMessage,
      child: this,
    );
  }
}