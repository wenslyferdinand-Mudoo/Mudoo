/// ============================================
/// CORE - ERRORS & EXCEPTIONS
/// ============================================
/// Gestion centralisée des erreurs Mudoo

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
    String message, {
    String? code,
    dynamic originalError,
    StackTrace? stackTrace,
  }) : super(
          message,
          code: code ?? 'AUDIO_ERROR',
          originalError: originalError,
          stackTrace: stackTrace,
        );
}

/// Erreurs de permission
class PermissionException extends MudooException {
  const PermissionException(
    String message, {
    String? code,
    dynamic originalError,
    StackTrace? stackTrace,
  }) : super(
          message,
          code: code ?? 'PERMISSION_ERROR',
          originalError: originalError,
          stackTrace: stackTrace,
        );
}

/// Erreurs de base de données
class DatabaseException extends MudooException {
  const DatabaseException(
    String message, {
    String? code,
    dynamic originalError,
    StackTrace? stackTrace,
  }) : super(
          message,
          code: code ?? 'DB_ERROR',
          originalError: originalError,
          stackTrace: stackTrace,
        );
}

/// Erreurs de scan média
class MediaScanException extends MudooException {
  const MediaScanException(
    String message, {
    String? code,
    dynamic originalError,
    StackTrace? stackTrace,
  }) : super(
          message,
          code: code ?? 'SCAN_ERROR',
          originalError: originalError,
          stackTrace: stackTrace,
        );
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
