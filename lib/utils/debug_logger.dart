import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

/// Debug logging utility that respects Flutter best practices
/// Replaces print() statements with proper logging
class DebugLogger {
  static const String _tag = 'QRide';

  /// Log debug information (only in debug mode)
  static void debug(String message, [String? tag]) {
    if (kDebugMode) {
      developer.log(
        message,
        name: tag ?? _tag,
        level: 500, // Debug level
      );
    }
  }

  /// Log information
  static void info(String message, [String? tag]) {
    developer.log(
      message,
      name: tag ?? _tag,
      level: 800, // Info level
    );
  }

  /// Log warnings
  static void warning(String message, [String? tag]) {
    developer.log(
      message,
      name: tag ?? _tag,
      level: 900, // Warning level
    );
  }

  /// Log errors
  static void error(String message,
      [String? tag, Object? error, StackTrace? stackTrace]) {
    developer.log(
      message,
      name: tag ?? _tag,
      level: 1000, // Error level
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Log verbose information (only in debug mode)
  static void verbose(String message, [String? tag]) {
    if (kDebugMode) {
      developer.log(
        message,
        name: tag ?? _tag,
        level: 300, // Verbose level
      );
    }
  }

  /// Format a section header for logs
  static String section(String title) {
    return '\n🔍 $title\n';
  }

  /// Format a success message
  static String success(String message) {
    return '✅ $message';
  }

  /// Format a warning message
  static String warn(String message) {
    return '⚠️ $message';
  }

  /// Format an error message
  static String fail(String message) {
    return '❌ $message';
  }

  /// Format an info message
  static String infoMsg(String message) {
    return 'ℹ️ $message';
  }
}