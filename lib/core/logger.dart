import 'package:flutter/foundation.dart';

/// Utilitaire de logging pour remplacer les print()
class Logger {
  static void debug(String message, [String? tag]) {
    if (kDebugMode) {
      final logMessage = tag != null ? '[$tag] $message' : message;
      debugPrint(logMessage);
    }
  }

  static void info(String message, [String? tag]) {
    if (kDebugMode) {
      final logMessage = tag != null ? '[$tag] $message' : message;
      debugPrint('ℹ️ $logMessage');
    }
  }

  static void warning(String message, [String? tag]) {
    if (kDebugMode) {
      final logMessage = tag != null ? '[$tag] $message' : message;
      debugPrint('⚠️ $logMessage');
    }
  }

  static void error(String message, [String? tag, Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      final logMessage = tag != null ? '[$tag] $message' : message;
      debugPrint('❌ $logMessage');
      if (error != null) {
        debugPrint('Error: $error');
      }
      if (stackTrace != null) {
        debugPrint('StackTrace: $stackTrace');
      }
    }
  }
}
