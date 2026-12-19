// cspell:disable
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import '../database/database_service.dart';

/// Fingerprint data model
class AudioFingerprint {
  final int id;
  final String? recordingPath;
  final List<double> spectralData;
  final int sampleRate;
  final int durationMs;
  final DateTime recordedAt;
  bool isProcessed;
  String? resultTrackId;
  double? confidence;
  Map<String, dynamic>? resultMetadata;
  DateTime? processedAt;

  AudioFingerprint({
    required this.id,
    this.recordingPath,
    required this.spectralData,
    required this.sampleRate,
    required this.durationMs,
    required this.recordedAt,
    this.isProcessed = false,
    this.resultTrackId,
    this.confidence,
    this.resultMetadata,
    this.processedAt,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'recording_path': recordingPath,
    'fingerprint_data': spectralData.join(','),
    'sample_rate': sampleRate,
    'duration_ms': durationMs,
    'recorded_at': recordedAt.millisecondsSinceEpoch,
    'is_processed': isProcessed ? 1 : 0,
    'result_track_id': resultTrackId,
    'confidence': confidence,
    'result_metadata': resultMetadata != null
        ? jsonEncode(resultMetadata)
        : null,
    'processed_at': processedAt?.millisecondsSinceEpoch,
  };
}

/// =====================================================
/// OFFLINE AUDIO IDENTIFICATION SERVICE
/// =====================================================
class AudioFingerprintService {
  static final AudioFingerprintService _instance =
      AudioFingerprintService._internal();
  factory AudioFingerprintService() => _instance;
  AudioFingerprintService._internal();

  final MudooDatabase _database = MudooDatabase.instance;
  final _resultController = StreamController<FingerprintResult>.broadcast();
  bool _isInitialized = false;

  /// Stream of identification results
  Stream<FingerprintResult> get resultStream => _resultController.stream;

  /// Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;
    _isInitialized = true;

    // Process any pending fingerprints
    await _processPendingFingerprints();
  }

  /// =====================================================
  /// FINGERPRINT GENERATION
  /// =====================================================

  /// Generate fingerprint from audio samples
  ///
  /// This is a simplified spectral fingerprint using FFT bins
  /// Real implementation would use Chromaprint or similar
  Future<List<double>> generateFingerprint(
    Uint8List audioSamples,
    int sampleRate,
  ) async {
    // Convert bytes to samples (assuming 16-bit PCM)
    final samples = <double>[];
    for (int i = 0; i < audioSamples.length; i += 2) {
      if (i + 1 < audioSamples.length) {
        final sample = (audioSamples[i + 1] << 8) | audioSamples[i];
        samples.add((sample - 32768) / 32768.0); // Normalize to -1.0 to 1.0
      }
    }

    // Divide into chunks and extract spectral features
    const chunkSize = 4096;
    const hopSize = 2048;
    final fingerprint = <double>[];

    for (int start = 0; start < samples.length - chunkSize; start += hopSize) {
      final chunk = samples.sublist(start, start + chunkSize);
      final features = _extractSpectralFeatures(chunk, sampleRate);
      fingerprint.addAll(features);
    }

    return fingerprint;
  }

  /// Extract spectral features from audio chunk
  List<double> _extractSpectralFeatures(List<double> samples, int sampleRate) {
    // Simplified spectral analysis
    // Real implementation would use proper FFT

    final windowSize = samples.length;
    final magnitudes = <double>[];

    // Apply Hann window
    final windowed = List<double>.filled(windowSize, 0);
    for (int i = 0; i < windowSize; i++) {
      final hann = 0.5 * (1 - cos(2 * pi * i / (windowSize - 1)));
      windowed[i] = samples[i] * hann;
    }

    // Simple energy bands (simplified FFT bins)
    const numBands = 16;
    final bandSize = windowSize ~/ numBands;

    for (int band = 0; band < numBands; band++) {
      double energy = 0;
      final start = band * bandSize;
      final end = min(start + bandSize, windowSize);

      for (int i = start; i < end; i++) {
        energy += windowed[i] * windowed[i];
      }

      magnitudes.add(sqrt(energy / (end - start)));
    }

    // Normalize
    final maxVal = magnitudes.reduce(max);
    if (maxVal > 0) {
      return magnitudes.map((m) => m / maxVal).toList();
    }

    return magnitudes;
  }

  /// =====================================================
  /// FINGERPRINT MATCHING
  /// =====================================================

  /// Compare two fingerprints and return similarity score
  double compareFingerprints(List<double> fp1, List<double> fp2) {
    if (fp1.isEmpty || fp2.isEmpty) return 0.0;

    // Normalize to same length
    final minLen = min(fp1.length, fp2.length);
    final s1 = fp1.sublist(0, minLen);
    final s2 = fp2.sublist(0, minLen);

    // Cosine similarity
    double dot = 0;
    double norm1 = 0;
    double norm2 = 0;

    for (int i = 0; i < minLen; i++) {
      dot += s1[i] * s2[i];
      norm1 += s1[i] * s1[i];
      norm2 += s2[i] * s2[i];
    }

    if (norm1 == 0 || norm2 == 0) return 0.0;
    return dot / (sqrt(norm1) * sqrt(norm2));
  }

  /// Find best match in local library
  Future<FingerprintMatch?> findLocalMatch(
    List<double> fingerprint, {
    double threshold = 0.7,
  }) async {
    final db = await _database.database;
    final tracks = await db.query('tracks', where: 'fingerprint IS NOT NULL');

    FingerprintMatch? bestMatch;
    double bestScore = threshold;

    for (final track in tracks) {
      final fpString = track['fingerprint'] as String?;
      if (fpString == null) continue;

      final storedFp = fpString.split(',').map(double.parse).toList();
      final score = compareFingerprints(fingerprint, storedFp);

      if (score > bestScore) {
        bestScore = score;
        bestMatch = FingerprintMatch(
          trackId: track['id'] as String,
          title: track['title'] as String,
          artist: track['artist'] as String,
          confidence: score,
        );
      }
    }

    return bestMatch;
  }

  /// =====================================================
  /// QUEUE MANAGEMENT
  /// =====================================================

  /// Queue a fingerprint for identification
  Future<int> queueFingerprint({
    String? recordingPath,
    required List<double> spectralData,
    required int sampleRate,
    required int durationMs,
  }) async {
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;

    final id = await db.insert('audio_fingerprints', {
      'recording_path': recordingPath,
      'fingerprint_data': spectralData.join(','),
      'sample_rate': sampleRate,
      'duration_ms': durationMs,
      'recorded_at': now,
      'is_processed': 0,
    });

    // Try to process immediately
    _processFingerprint(id, spectralData);

    return id;
  }

  /// Get all unprocessed fingerprints
  Future<List<Map<String, dynamic>>> getPendingFingerprints() async {
    final db = await _database.database;
    return await db.query(
      'audio_fingerprints',
      where: 'is_processed = 0',
      orderBy: 'recorded_at',
    );
  }

  /// Process all pending fingerprints
  Future<void> _processPendingFingerprints() async {
    final pending = await getPendingFingerprints();

    for (final fp in pending) {
      final id = fp['id'] as int;
      final data = (fp['fingerprint_data'] as String)
          .split(',')
          .map(double.parse)
          .toList();
      await _processFingerprint(id, data);
    }
  }

  /// Process a single fingerprint
  Future<void> _processFingerprint(int id, List<double> fingerprint) async {
    final db = await _database.database;

    // Try local match first
    final localMatch = await findLocalMatch(fingerprint);

    if (localMatch != null) {
      // Found in local library
      await db.update(
        'audio_fingerprints',
        {
          'is_processed': 1,
          'result_track_id': localMatch.trackId,
          'confidence': localMatch.confidence,
          'result_metadata': jsonEncode({
            'title': localMatch.title,
            'artist': localMatch.artist,
            'source': 'local',
          }),
          'processed_at': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      _resultController.add(
        FingerprintResult(
          fingerprintId: id,
          status: FingerprintStatus.identifiedLocal,
          trackId: localMatch.trackId,
          title: localMatch.title,
          artist: localMatch.artist,
          confidence: localMatch.confidence,
        ),
      );
    } else {
      // Not found locally - mark for online lookup (when available)
      await db.update(
        'audio_fingerprints',
        {
          'is_processed': 0, // Keep unprocessed for online lookup
          'result_metadata': jsonEncode({'status': 'pending_online'}),
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      _resultController.add(
        FingerprintResult(
          fingerprintId: id,
          status: FingerprintStatus.pendingOnline,
        ),
      );
    }
  }

  /// Mark fingerprint for online processing
  /// Call this when internet becomes available
  Future<void> processPendingOnline() async {
    final db = await _database.database;
    final pending = await db.query(
      'audio_fingerprints',
      where: 'is_processed = 0 AND result_metadata LIKE ?',
      whereArgs: ['%pending_online%'],
    );

    for (final fp in pending) {
      final id = fp['id'] as int;
      // Here you would call an external API like AcoustID
      // For now, just mark as unidentified
      await db.update(
        'audio_fingerprints',
        {
          'is_processed': 1,
          'result_metadata': jsonEncode({'status': 'unidentified'}),
          'processed_at': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    }
  }

  /// Store fingerprint for a track in the library
  Future<void> storeTrackFingerprint(
    String trackId,
    List<double> fingerprint,
  ) async {
    await _database.updateTrack(trackId, {
      'fingerprint': fingerprint.join(','),
      'is_identified': 1,
    });
  }

  void dispose() {
    _resultController.close();
  }
}

/// =====================================================
/// SUPPORTING MODELS
/// =====================================================

enum FingerprintStatus {
  identifiedLocal,
  identifiedOnline,
  pendingOnline,
  unidentified,
  error,
}

class FingerprintMatch {
  final String trackId;
  final String? title;
  final String? artist;
  final double confidence;

  FingerprintMatch({
    required this.trackId,
    this.title,
    this.artist,
    required this.confidence,
  });
}

class FingerprintResult {
  final int fingerprintId;
  final FingerprintStatus status;
  final String? trackId;
  final String? title;
  final String? artist;
  final double? confidence;
  final String? error;

  FingerprintResult({
    required this.fingerprintId,
    required this.status,
    this.trackId,
    this.title,
    this.artist,
    this.confidence,
    this.error,
  });
}
