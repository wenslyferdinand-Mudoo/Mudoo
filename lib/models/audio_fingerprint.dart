// cspell:disable
// =====================================================
// AUDIO FINGERPRINT MODEL - Offline Music Recognition
// Mudoo Architecture
// =====================================================

/// Represents an audio fingerprint for music identification
/// Supports offline capture and deferred recognition
class AudioFingerprint {
  /// Unique identifier for this fingerprint record
  final String id;

  /// The raw fingerprint data (e.g., chromaprint signature)
  final List<int> fingerprintData;

  /// Duration of the captured audio sample (in seconds)
  final double sampleDuration;

  /// Timestamp when the fingerprint was captured
  final DateTime capturedAt;

  /// Recognition status
  final FingerprintStatus status;

  /// Recognition result (if successfully identified)
  final RecognitionResult? result;

  /// Number of recognition attempts
  final int attemptCount;

  /// Last recognition attempt timestamp
  final DateTime? lastAttemptAt;

  /// Error message from last failed attempt
  final String? lastError;

  /// File path if the audio was saved (for retry purposes)
  final String? audioFilePath;

  const AudioFingerprint({
    required this.id,
    required this.fingerprintData,
    required this.sampleDuration,
    required this.capturedAt,
    this.status = FingerprintStatus.pending,
    this.result,
    this.attemptCount = 0,
    this.lastAttemptAt,
    this.lastError,
    this.audioFilePath,
  });

  /// Create a copy with modified fields
  AudioFingerprint copyWith({
    String? id,
    List<int>? fingerprintData,
    double? sampleDuration,
    DateTime? capturedAt,
    FingerprintStatus? status,
    RecognitionResult? result,
    int? attemptCount,
    DateTime? lastAttemptAt,
    String? lastError,
    String? audioFilePath,
  }) {
    return AudioFingerprint(
      id: id ?? this.id,
      fingerprintData: fingerprintData ?? this.fingerprintData,
      sampleDuration: sampleDuration ?? this.sampleDuration,
      capturedAt: capturedAt ?? this.capturedAt,
      status: status ?? this.status,
      result: result ?? this.result,
      attemptCount: attemptCount ?? this.attemptCount,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
      lastError: lastError ?? this.lastError,
      audioFilePath: audioFilePath ?? this.audioFilePath,
    );
  }

  /// Convert to database map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fingerprintData': fingerprintData.join(','),
      'sampleDuration': sampleDuration,
      'capturedAt': capturedAt.toIso8601String(),
      'status': status.index,
      'result': result?.toMap(),
      'attemptCount': attemptCount,
      'lastAttemptAt': lastAttemptAt?.toIso8601String(),
      'lastError': lastError,
      'audioFilePath': audioFilePath,
    };
  }

  /// Create from database map
  factory AudioFingerprint.fromMap(Map<String, dynamic> map) {
    return AudioFingerprint(
      id: map['id'] as String,
      fingerprintData: (map['fingerprintData'] as String)
          .split(',')
          .where((s) => s.isNotEmpty)
          .map((s) => int.tryParse(s) ?? 0)
          .toList(),
      sampleDuration: map['sampleDuration'] as double,
      capturedAt: DateTime.parse(map['capturedAt'] as String),
      status: FingerprintStatus.values[map['status'] as int],
      result: map['result'] != null
          ? RecognitionResult.fromMap(map['result'] as Map<String, dynamic>)
          : null,
      attemptCount: map['attemptCount'] as int? ?? 0,
      lastAttemptAt: map['lastAttemptAt'] != null
          ? DateTime.parse(map['lastAttemptAt'] as String)
          : null,
      lastError: map['lastError'] as String?,
      audioFilePath: map['audioFilePath'] as String?,
    );
  }
}

/// Recognition status for fingerprint
enum FingerprintStatus {
  pending, // Waiting for recognition
  processing, // Currently being processed
  identified, // Successfully matched
  failed, // Recognition failed (will retry)
  permanentFailure, // Max retries reached
  cancelled, // User cancelled
}

/// Recognition result containing song metadata
class RecognitionResult {
  final String trackId;
  final String title;
  final String artist;
  final String? album;
  final String? albumArtUrl;
  final String? albumArtPath;
  final String? lyrics;
  final int? year;
  final String? genre;
  final double confidence; // 0.0 to 1.0
  final String? externalUrl;
  final Map<String, dynamic>? rawData;

  const RecognitionResult({
    required this.trackId,
    required this.title,
    required this.artist,
    this.album,
    this.albumArtUrl,
    this.albumArtPath,
    this.lyrics,
    this.year,
    this.genre,
    required this.confidence,
    this.externalUrl,
    this.rawData,
  });

  Map<String, dynamic> toMap() {
    return {
      'trackId': trackId,
      'title': title,
      'artist': artist,
      'album': album,
      'albumArtUrl': albumArtUrl,
      'albumArtPath': albumArtPath,
      'lyrics': lyrics,
      'year': year,
      'genre': genre,
      'confidence': confidence,
      'externalUrl': externalUrl,
      'rawData': rawData,
    };
  }

  factory RecognitionResult.fromMap(Map<String, dynamic> map) {
    return RecognitionResult(
      trackId: map['trackId'] as String,
      title: map['title'] as String,
      artist: map['artist'] as String,
      album: map['album'] as String?,
      albumArtUrl: map['albumArtUrl'] as String?,
      albumArtPath: map['albumArtPath'] as String?,
      lyrics: map['lyrics'] as String?,
      year: map['year'] as int?,
      genre: map['genre'] as String?,
      confidence: map['confidence'] as double,
      externalUrl: map['externalUrl'] as String?,
      rawData: map['rawData'] as Map<String, dynamic>?,
    );
  }
}

/// Configuration for fingerprinting
class FingerprintConfig {
  /// Duration of audio to capture (in seconds)
  final int captureDurationSeconds;

  /// Sample rate for recording
  final int sampleRate;

  /// Maximum number of retry attempts
  final int maxRetryAttempts;

  /// Delay between retry attempts (in minutes)
  final int retryDelayMinutes;

  /// Whether to save audio file for debugging/retry
  final bool saveAudioFile;

  /// Minimum confidence threshold for accepting recognition
  final double minConfidenceThreshold;

  const FingerprintConfig({
    this.captureDurationSeconds = 10,
    this.sampleRate = 44100,
    this.maxRetryAttempts = 5,
    this.retryDelayMinutes = 30,
    this.saveAudioFile = false,
    this.minConfidenceThreshold = 0.7,
  });

  factory FingerprintConfig.defaultConfig() => const FingerprintConfig();
}
