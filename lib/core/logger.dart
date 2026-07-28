import 'package:flutter/foundation.dart';

/// Utilitaire de logging pour remplacer les print()
class Logger {
  static String _sanitize(String msg) {
    var s = msg;
    // Redact emails
    s = s.replaceAll(RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}'), '[EMAIL]');
    // Redact absolute/relative file paths and DB paths (e.g., /path/to/file or windows C:\path\...)
    s = s.replaceAll(RegExp(r'(?:\/[a-zA-Z0-9_.-]+){2,}'), '[PATH]');
    s = s.replaceAll(RegExp(r'[a-zA-Z]:\\(?:[a-zA-Z0-9_.-]+\\)*[a-zA-Z0-9_.-]+'), '[PATH]');
    // Redact specific files/databases
    s = s.replaceAll(RegExp(r'[a-zA-Z0-9_.-]+\.(?:db|sqlite|mp3|m4a|flac|wav|png|jpg|jpeg|webm|json)'), '[FILE]');
    // Redact potential tokens / secrets / API keys
    s = s.replaceAll(RegExp(r'(?:api_key|apikey|token|secret|auth|bearer|credential|password)\s*[:=]\s*[a-zA-Z0-9_.-]+', caseSensitive: false), '[REDACTED_CREDENTIALS]');
    // Redact song/playlist names/AI/Search terms following keywords
    s = s.replaceAllMapped(RegExp(r'(?:cover for|track|song|playlist|queued|found|analyzeTrack|prompt|answer|response|gemma|search|query)\s*[:=]?\s*.+', caseSensitive: false), (match) {
      final parts = match.group(0)!.split(RegExp(r'\s+'));
      if (parts.isNotEmpty) {
        return '${parts[0]} [REDACTED_DATA]';
      }
      return '[REDACTED_DATA]';
    });
    // Redact common UUIDs / device identifiers / user IDs (hex patterns of 8+ chars)
    s = s.replaceAll(RegExp(r'\b[0-9a-fA-F]{8,}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}\b'), '[REDACTED_ID]');
    s = s.replaceAll(RegExp(r'\buid_[a-fA-F0-9]{4,16}\b'), '[REDACTED_ID]');
    return s;
  }

  @visibleForTesting
  static String sanitizeForTesting(String msg) => _sanitize(msg);

  static void debug(String message, [String? tag]) {
    if (kDebugMode) {
      final logMessage = tag != null ? '[$tag] ${_sanitize(message)}' : _sanitize(message);
      debugPrint(logMessage);
    }
  }

  static void info(String message, [String? tag]) {
    if (kDebugMode) {
      final logMessage = tag != null ? '[$tag] ${_sanitize(message)}' : _sanitize(message);
      debugPrint('ℹ️ $logMessage');
    }
  }

  static void warning(String message, [String? tag]) {
    if (kDebugMode) {
      final logMessage = tag != null ? '[$tag] ${_sanitize(message)}' : _sanitize(message);
      debugPrint('⚠️ $logMessage');
    }
  }

  static void error(String message, [String? tag, Object? error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      final logMessage = tag != null ? '[$tag] ${_sanitize(message)}' : _sanitize(message);
      debugPrint('❌ $logMessage');
      if (error != null) {
        debugPrint('Error: ${_sanitize(error.toString())}');
      }
      if (stackTrace != null) {
        debugPrint('StackTrace:\n${_sanitize(stackTrace.toString())}');
      }
    }
  }
}
