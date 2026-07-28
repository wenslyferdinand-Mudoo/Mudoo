import 'dart:developer' as developer;
import 'package:meta/meta.dart';

/// Simple logger utility for Mudoo.
class Logger {
  static const String _appName = 'Mudoo';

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

  static void debug(String message) {
    developer.log(_sanitize(message), name: '$_appName/DEBUG');
  }

  static void info(String message) {
    developer.log(_sanitize(message), name: '$_appName/INFO');
  }

  static void warning(String message) {
    developer.log(_sanitize(message), name: '$_appName/WARNING');
  }

  static void error(String message, {Object? error, StackTrace? stackTrace}) {
    final sanitizedMsg = _sanitize(message);
    final sanitizedError = error != null ? _sanitize(error.toString()) : null;
    final sanitizedSt = stackTrace != null ? StackTrace.fromString(_sanitize(stackTrace.toString())) : null;
    developer.log(
      sanitizedMsg,
      name: '$_appName/ERROR',
      error: sanitizedError,
      stackTrace: sanitizedSt,
    );
  }

  static void workflow(String workflowName, String action) {
    developer.log('${_sanitize(action)}: ${_sanitize(workflowName)}', name: '$_appName/WORKFLOW');
  }

  static void state(String stateName, {double? confidence}) {
    final sanitizedState = _sanitize(stateName);
    final msg = confidence != null
        ? 'State: $sanitizedState (${(confidence * 100).toStringAsFixed(1)}%)'
        : 'State: $sanitizedState';
    developer.log(msg, name: '$_appName/STATE');
  }
}
