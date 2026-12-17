/// ============================================
/// CORE - ERRORS & EXCEPTIONS
/// ============================================
/// Gestion centralisée des erreurs Mudoo
library;

/// Exception de base pour Mudoo
class MudooException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;
  final StackTrace? stackTrace;

  const MudooException(
    this.message, {
    this.code,
    this.originalError,
    this.stackTrace,
  });

  @override
  String toString() => 'MudooException [$code]: $message';
}

/// Erreurs audio
class AudioException extends MudooException {
  const AudioException(
    super.message, {
    String? code,
    super.originalError,
    super.stackTrace,
  }) : super(code: code ?? 'AUDIO_ERROR');
}

/// Erreurs de permission
class PermissionException extends MudooException {
  const PermissionException(
    super.message, {
    String? code,
    super.originalError,
    super.stackTrace,
  }) : super(code: code ?? 'PERMISSION_ERROR');
}

/// Erreurs de base de données
class DatabaseException extends MudooException {
  const DatabaseException(
    super.message, {
    String? code,
    super.originalError,
    super.stackTrace,
  }) : super(code: code ?? 'DB_ERROR');
}

/// Erreurs de scan média
class MediaScanException extends MudooException {
  const MediaScanException(
    super.message, {
    String? code,
    super.originalError,
    super.stackTrace,
  }) : super(code: code ?? 'SCAN_ERROR');
}

/// Helper pour gérer les erreurs
class ErrorHandler {
  /// Log et wrap une erreur
  static MudooException handleError(
    dynamic error,
    StackTrace? stackTrace, {
    String context = '',
  }) {
    if (error is MudooException) {
      return error;
    }

    // Détecter le type d'erreur
    final errorString = error.toString().toLowerCase();

    if (errorString.contains('permission') ||
        errorString.contains('denied') ||
        errorString.contains('access')) {
      return PermissionException(
        context.isNotEmpty ? '$context: ${error.toString()}' : error.toString(),
        originalError: error,
        stackTrace: stackTrace,
      );
    }

    if (errorString.contains('database') ||
        errorString.contains('sql') ||
        errorString.contains('sqlite')) {
      return DatabaseException(
        context.isNotEmpty ? '$context: ${error.toString()}' : error.toString(),
        originalError: error,
        stackTrace: stackTrace,
      );
    }

    if (errorString.contains('audio') ||
        errorString.contains('player') ||
        errorString.contains('playback')) {
      return AudioException(
        context.isNotEmpty ? '$context: ${error.toString()}' : error.toString(),
        originalError: error,
        stackTrace: stackTrace,
      );
    }

    return MudooException(
      context.isNotEmpty ? '$context: ${error.toString()}' : error.toString(),
      code: 'UNKNOWN_ERROR',
      originalError: error,
      stackTrace: stackTrace,
    );
  }
}
