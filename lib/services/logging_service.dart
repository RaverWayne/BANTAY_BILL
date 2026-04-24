import 'package:flutter/foundation.dart';

class LoggingService {
  // Singleton pattern for global access
  static final LoggingService _instance = LoggingService._internal();
  factory LoggingService() => _instance;
  LoggingService._internal();

  // Log levels
  // ignore: constant_identifier_names
  static const String _LEVEL_INFO = 'INFO';
  // ignore: constant_identifier_names
  static const String _LEVEL_WARNING = 'WARNING';
  // ignore: constant_identifier_names
  static const String _LEVEL_ERROR = 'ERROR';
  // ignore: constant_identifier_names
  static const String _LEVEL_DEBUG = 'DEBUG';

  // Info logs - for general information
  static void info(String message, {String source = 'General'}) {
    if (kDebugMode) {
      print('[$_LEVEL_INFO][$source] $message');
    }

  }

  // Warning logs - for unexpected but recoverable issues
  static void warning(String message, {String source = 'General', dynamic error}) {
    if (kDebugMode) {
      print('[$_LEVEL_WARNING][$source] $message');
      if (error != null) print('  └─ Details: $error');
    }

  }

  // Error logs - for exceptions and failures
  static void error(String message, {
    String source = 'General',
    dynamic error,
    StackTrace? stackTrace,
  }) {
    if (kDebugMode) {
      print('[$_LEVEL_ERROR][$source] $message');
      if (error != null) print('  └─ Error: $error');
      if (stackTrace != null) print('  └─ Stack trace: $stackTrace');
    }

  }

  // Debug logs - for development only
  static void debug(String message, {String source = 'General'}) {
    if (kDebugMode) {
      print('[$_LEVEL_DEBUG][$source] $message');
    }
  }

  // Instance methods for when you want to use a specific logger instance
  void i(String message, {String source = 'General'}) => info(message, source: source);
  void w(String message, {String source = 'General', dynamic error}) => warning(message, source: source, error: error);
  void e(String message, {String source = 'General', dynamic error, StackTrace? stackTrace}) => 
      error(message, source: source, error: error, stackTrace: stackTrace);
  void d(String message, {String source = 'General'}) => debug(message, source: source);
}