import 'dart:developer' as developer;

/// Simple logger utility for Mudoo.
class Logger {
  static const String _appName = 'Mudoo';

  static void debug(String message) {
    developer.log(sanitize(message), name: '$_appName/DEBUG');
  }

  static void info(String message) {
    developer.log(sanitize(message), name: '$_appName/INFO');
  }

  static void warning(String message) {
    developer.log(sanitize(message), name: '$_appName/WARNING');
  }

  static void error(String message, {Object? error, StackTrace? stackTrace}) {
    final sanitizedMsg = sanitize(message);
    final sanitizedErr = error != null ? sanitize(error.toString()) : null;

    developer.log(
      sanitizedMsg,
      name: '$_appName/ERROR',
      error: sanitizedErr,
    );

    if (stackTrace != null) {
      developer.log(
        sanitize(stackTrace.toString()),
        name: '$_appName/STACKTRACE',
      );
    }
  }

  static void workflow(String workflowName, String action) {
    developer.log(sanitize('$action: $workflowName'), name: '$_appName/WORKFLOW');
  }

  static void state(String stateName, {double? confidence}) {
    final msg = confidence != null
        ? 'State: $stateName (${(confidence * 100).toStringAsFixed(1)}%)'
        : 'State: $stateName';
    developer.log(sanitize(msg), name: '$_appName/STATE');
  }

  /// Sanitizer to redact private user information from logs.
  static String sanitize(String input) {
    if (input.isEmpty) return input;

    // 1. Email Redaction
    final emailRegex = RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}');
    input = input.replaceAll(emailRegex, '[REDACTED_EMAIL]');

    // 2. Sensitive folder / absolute paths (Unix and Windows)
    final unixAbsoluteRegex = RegExp(r'\/(?:Users|home|var|usr|data|storage|app_flutter|covers|cache|temp)\/[a-zA-Z0-9._\s-]+(?:\/[a-zA-Z0-9._\s-]+)*\/?');
    final winAbsoluteRegex = RegExp(r'[a-zA-Z]:\\(?:Users|Program Files|AppData|Local|Temp|Music)\\[a-zA-Z0-9._\s-]+(?:\\[a-zA-Z0-9._\s-]+)*\\?');
    input = input.replaceAll(unixAbsoluteRegex, '[REDACTED_PATH]');
    input = input.replaceAll(winAbsoluteRegex, '[REDACTED_PATH]');

    // 3. File paths with specific media/database extensions (Unix and Windows)
    final unixFileRegex = RegExp(r'\/(?:[a-zA-Z0-9._\s-]+\/)+[a-zA-Z0-9._\s-]+\.(?:mp3|flac|m4a|wav|ogg|db|sqlite|txt|json|png|jpg|jpeg)');
    final winFileRegex = RegExp(r'[a-zA-Z]:\\(?:[a-zA-Z0-9._\s-]+\\)+[a-zA-Z0-9._\s-]+\.(?:mp3|flac|m4a|wav|ogg|db|sqlite|txt|json|png|jpg|jpeg)');
    input = input.replaceAll(unixFileRegex, '[REDACTED_PATH]');
    input = input.replaceAll(winFileRegex, '[REDACTED_PATH]');

    // 4. File name alone with music/database extension
    final fileExtRegex = RegExp(r'\b[a-zA-Z0-9._-]+\.(?:mp3|flac|m4a|wav|ogg|db|sqlite)\b');
    input = input.replaceAll(fileExtRegex, '[REDACTED_FILE]');

    // 5. Authentication keys / tokens / passwords
    final authRegex = RegExp(r'(?:bearer|token|jwt|auth|api_key|apiKey|secret|password)\s*[:=]\s*[a-zA-Z0-9._~%+-]+', caseSensitive: false);
    input = input.replaceAll(authRegex, '[REDACTED_AUTH]');

    // 6. Generic hex strings of length 32+ (which could be hash, token, secret)
    final hexRegex = RegExp(r'\b[a-fA-F0-9]{32,}\b');
    input = input.replaceAll(hexRegex, '[REDACTED_HEX]');

    // 7. Track titles, playlist names, AI and user specific log prefixes
    final prefixPatterns = {
      RegExp(r'(Track inserted/updated:\s*)(.*)', caseSensitive: false): '[REDACTED_TITLE]',
      RegExp(r'(Track added to recently played:\s*)(.*)', caseSensitive: false): '[REDACTED_TITLE]',
      RegExp(r'(Track added to favorites:\s*)(.*)', caseSensitive: false): '[REDACTED_TITLE]',
      RegExp(r'(Track removed from favorites:\s*)(.*)', caseSensitive: false): '[REDACTED_TITLE]',
      RegExp(r'(Play count incremented for track:\s*)(.*)', caseSensitive: false): '[REDACTED_ID_OR_TITLE]',
      RegExp(r'(Analytics:\s*song_played\s*-\s*)(.*)', caseSensitive: false): '[REDACTED_TITLE]',
      RegExp(r'(Playlist created:\s*)(.*)', caseSensitive: false): '[REDACTED_PLAYLIST]',
      RegExp(r'(Track added to playlist:\s*)(.*)', caseSensitive: false): '[REDACTED_ID]',
      RegExp(r'(UserProfile persisted:\s*)(.*)', caseSensitive: false): '[REDACTED_USER_ID]',
      RegExp(r'(Started audio capture for fingerprinting:\s*)(.*)', caseSensitive: false): '[REDACTED_ID]',
      RegExp(r'(Audio capture complete:\s*)(.*)', caseSensitive: false): '[REDACTED_PATH]',
      RegExp(r'(Backup created:\s*)(.*)', caseSensitive: false): '[REDACTED_PATH]',
      RegExp(r'(ID3 parse error:\s*)(.*)', caseSensitive: false): '[REDACTED_ERROR]',
      RegExp(r'(Utilisateur connecté:\s*)(.*)', caseSensitive: false): '[REDACTED_EMAIL]',
      RegExp(r'(Nouvel utilisateur créé:\s*)(.*)', caseSensitive: false): '[REDACTED_EMAIL]',
      RegExp(r'(Utilisateur déconnecté:\s*)(.*)', caseSensitive: false): '[REDACTED_EMAIL]',
      RegExp(r'(Error scanning\s+)(.*)', caseSensitive: false): '[REDACTED_PATH]',
      RegExp(r'(AIEnrichmentService: Gemma timeout for\s*)(.*)', caseSensitive: false): '[REDACTED_TITLE]',
      RegExp(r'(AIEnrichmentService\.analyzeTrack\(\s*)([^)]+)\):', caseSensitive: false): '[REDACTED_TITLE]):',
    };

    for (final entry in prefixPatterns.entries) {
      input = input.replaceAllMapped(entry.key, (match) {
        return '${match.group(1)}${entry.value}';
      });
    }

    // 8. AI/Prompt/Gemma/Inference detection
    final lowerInput = input.toLowerCase();
    if (lowerInput.contains('prompt') ||
        lowerInput.contains('infer') ||
        lowerInput.contains('gemma') ||
        lowerInput.contains('recommend similar') ||
        lowerInput.contains('classify the music') ||
        lowerInput.contains('respond only with a single json')) {
      final colonIndex = input.indexOf(':');
      if (colonIndex != -1 && colonIndex < input.length - 1) {
        input = '${input.substring(0, colonIndex + 1)} [REDACTED_AI_CONTENT]';
      } else {
        input = '[REDACTED_AI_CONTENT]';
      }
    }

    return input;
  }
}
