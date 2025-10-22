import 'package:flutter/foundation.dart';

/// Centralized logging utility for the application
class AppLogger {
  static bool _initialized = false;
  static LogLevel _minLevel = LogLevel.debug;

  /// Initialize the logger
  static void init({LogLevel minLevel = LogLevel.debug}) {
    _initialized = true;
    _minLevel = minLevel;
    info('AppLogger initialized with level: ${minLevel.name}');
  }

  /// Log debug message
  static void debug(String message, [dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.debug, message, error, stackTrace);
  }

  /// Log info message
  static void info(String message, [dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.info, message, error, stackTrace);
  }

  /// Log warning message
  static void warning(String message, [dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.warning, message, error, stackTrace);
  }

  /// Log error message
  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.error, message, error, stackTrace);
  }

  /// Internal logging method
  static void _log(
    LogLevel level,
    String message,
    dynamic error,
    StackTrace? stackTrace,
  ) {
    if (!_initialized) {
      init();
    }

    if (level.index < _minLevel.index) {
      return;
    }

    final String timestamp = DateTime.now().toIso8601String();
    final String levelStr = level.name.toUpperCase().padRight(7);
    final String logMessage = '[$timestamp] $levelStr: $message';

    if (kDebugMode) {
      // ignore: avoid_print
      print(logMessage);

      if (error != null) {
        // ignore: avoid_print
        print('  Error: $error');
      }

      if (stackTrace != null) {
        // ignore: avoid_print
        print('  StackTrace: $stackTrace');
      }
    }

    // In production, you could send logs to a remote service
    // e.g., Firebase Crashlytics, Sentry, etc.
  }
}

/// Log levels
enum LogLevel {
  debug,
  info,
  warning,
  error,
}
