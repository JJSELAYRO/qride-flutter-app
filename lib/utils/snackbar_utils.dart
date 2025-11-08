import 'package:flutter/material.dart';
import '../theme/color_schemes.dart';

/// 🔥 NEW: Safe SnackBar utilities to prevent off-screen presentation errors
class SnackBarUtils {
  /// Shows a safe SnackBar with proper context checking and error handling
  static void showSafe(BuildContext context,
      String message, {
        bool isSuccess = true,
        Duration duration = const Duration(seconds: 3),
        String? actionLabel,
        VoidCallback? onActionPressed,
      }) {
    if (!_isContextValid(context)) return;

    // Capture context-dependent values before async gap
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    // Use a small delay to ensure the UI is stable
    Future.delayed(const Duration(milliseconds: 100), () {
      try {
        // Clear any existing SnackBars first
        scaffoldMessenger.clearSnackBars();

        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: isSuccess
                ? QRideColors.successLight
                : colorScheme.error,
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Changed from floating to fixed
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
            duration: duration,
            action: actionLabel != null && onActionPressed != null
                ? SnackBarAction(
              label: actionLabel,
              textColor: Colors.white,
              onPressed: onActionPressed,
            )
                : null,
          ),
        );
      } catch (e) {
        debugPrint('⚠️ SnackBarUtils: Error showing SnackBar: $e');
        // Fallback: Just print the message if SnackBar fails
        debugPrint('ℹ️ SnackBarUtils: Message: $message');
      }
    });
  }

  /// Shows a success SnackBar
  static void showSuccess(BuildContext context,
      String message, {
        Duration duration = const Duration(seconds: 3),
      }) {
    showSafe(context, message, isSuccess: true, duration: duration);
  }

  /// Shows an error SnackBar
  static void showError(BuildContext context,
      String message, {
        Duration duration = const Duration(seconds: 4),
        String? actionLabel,
        VoidCallback? onActionPressed,
      }) {
    showSafe(
      context,
      message,
      isSuccess: false,
      duration: duration,
      actionLabel: actionLabel,
      onActionPressed: onActionPressed,
    );
  }

  /// Shows an informational SnackBar
  static void showInfo(BuildContext context,
      String message, {
        Duration duration = const Duration(seconds: 3),
      }) {
    if (!_isContextValid(context)) return;

    // Capture context-dependent values before async gap
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    Future.delayed(const Duration(milliseconds: 100), () {
      try {
        scaffoldMessenger.clearSnackBars();

        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: colorScheme.primary,
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Changed from floating to fixed
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
            duration: duration,
          ),
        );
      } catch (e) {
        debugPrint('⚠️ SnackBarUtils: Error showing info SnackBar: $e');
        debugPrint('ℹ️ SnackBarUtils: Info: $message');
      }
    });
  }

  /// Shows a warning SnackBar
  static void showWarning(BuildContext context,
      String message, {
        Duration duration = const Duration(seconds: 4),
      }) {
    if (!_isContextValid(context)) return;

    final scaffoldMessenger = ScaffoldMessenger.of(context);

    Future.delayed(const Duration(milliseconds: 100), () {
      try {
        scaffoldMessenger.clearSnackBars();

        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.orange.shade600,
            behavior: SnackBarBehavior.fixed,
            // 🔥 FIX: Changed from floating to fixed
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
            duration: duration,
          ),
        );
      } catch (e) {
        debugPrint('⚠️ SnackBarUtils: Error showing warning SnackBar: $e');
        debugPrint('⚠️ SnackBarUtils: Warning: $message');
      }
    });
  }

  /// Checks if the context is valid for SnackBar operations
  static bool _isContextValid(BuildContext context) {
    try {
      // Check if the widget is still mounted
      if (context is StatefulWidget) {
        return true; // Can't check mounted state directly
      }

      // Try to access the ScaffoldMessenger - if it throws, context is invalid
      ScaffoldMessenger.of(context);
      return true;
    } catch (e) {
      debugPrint('⚠️ SnackBarUtils: Invalid context for SnackBar: $e');
      return false;
    }
  }

  /// Clears all SnackBars safely
  static void clearAll(BuildContext context) {
    if (!_isContextValid(context)) return;

    try {
      ScaffoldMessenger.of(context).clearSnackBars();
    } catch (e) {
      debugPrint('⚠️ SnackBarUtils: Error clearing SnackBars: $e');
    }
  }
}