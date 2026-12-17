import 'dart:developer' as developer;

/// Simple logger utility for Mudoo.
class Logger {
  static const String _appName = 'Mudoo';

  static void debug(String message) {
    developer.log(message, name: '$_appName/DEBUG');
  }

  static void info(String message) {
    developer.log(message, name: '$_appName/INFO');
  }

  static void warning(String message) {
    developer.log(message, name: '$_appName/WARNING');
  }

  static void error(String message, {Object? error, StackTrace? stackTrace}) {
    developer.log(
      message,
      name: '$_appName/ERROR',
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void workflow(String workflowName, String action) {
    developer.log('$action: $workflowName', name: '$_appName/WORKFLOW');
  }

  static void state(String stateName, {double? confidence}) {
    final msg = confidence != null
        ? 'State: $stateName (${(confidence * 100).toStringAsFixed(1)}%)'
        : 'State: $stateName';
    developer.log(msg, name: '$_appName/STATE');
  }
}
