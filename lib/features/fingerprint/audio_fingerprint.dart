// cspell:disable
import 'dart:convert';
import 'dart:typed_data';
import 'dart:math' as math;

/// Status of a recognition attempt.
enum RecognitionStatus { pending, processing, identified, failed, noMatch }

/// Stored audio fingerprint record.
class AudioFingerprint {
  final int? id;
  final String? songId; // Null until identified
  final String fileHash; // SHA-256 of file bytes
  final String fingerprintData; // JSON-encoded landmark map
  final DateTime recordedAt;
  final bool isIdentified;
  final String? identifiedTitle;
  final String? identifiedArtist;
  final String? identifiedAlbum;

  const AudioFingerprint({
    this.id,
    this.songId,
    required this.fileHash,
    required this.fingerprintData,
    required this.recordedAt,
    this.isIdentified = false,
    this.identifiedTitle,
    this.identifiedArtist,
    this.identifiedAlbum,
  });

  Map<String, dynamic> toMap() => {
    'song_id': songId,
    'file_hash': fileHash,
    'fingerprint_data': fingerprintData,
    'recorded_at': recordedAt.millisecondsSinceEpoch,
    'is_identified': isIdentified ? 1 : 0,
    'identified_title': identifiedTitle,
    'identified_artist': identifiedArtist,
    'identified_album': identifiedAlbum,
  };

  factory AudioFingerprint.fromMap(Map<String, dynamic> m) => AudioFingerprint(
    id: m['id'] as int?,
    songId: m['song_id'] as String?,
    fileHash: m['file_hash'] as String,
    fingerprintData: m['fingerprint_data'] as String,
    recordedAt: DateTime.fromMillisecondsSinceEpoch(m['recorded_at'] as int),
    isIdentified: (m['is_identified'] as int? ?? 0) == 1,
    identifiedTitle: m['identified_title'] as String?,
    identifiedArtist: m['identified_artist'] as String?,
    identifiedAlbum: m['identified_album'] as String?,
  );
}

/// Recognition queue entry.
class RecognitionQueueEntry {
  final int? id;
  final int fingerprintId;
  final String? audioClipPath;
  final int attempts;
  final DateTime? lastAttempt;
  final RecognitionStatus status;

  const RecognitionQueueEntry({
    this.id,
    required this.fingerprintId,
    this.audioClipPath,
    this.attempts = 0,
    this.lastAttempt,
    this.status = RecognitionStatus.pending,
  });

  bool get canRetry => attempts < 3 && status != RecognitionStatus.identified;

  Map<String, dynamic> toMap() => {
    'fingerprint_id': fingerprintId,
    'audio_clip_path': audioClipPath,
    'attempts': attempts,
    'last_attempt': lastAttempt?.millisecondsSinceEpoch,
    'status': status.name,
  };

  factory RecognitionQueueEntry.fromMap(Map<String, dynamic> m) =>
      RecognitionQueueEntry(
        id: m['id'] as int?,
        fingerprintId: m['fingerprint_id'] as int,
        audioClipPath: m['audio_clip_path'] as String?,
        attempts: m['attempts'] as int? ?? 0,
        lastAttempt: m['last_attempt'] != null
            ? DateTime.fromMillisecondsSinceEpoch(m['last_attempt'] as int)
            : null,
        status: RecognitionStatus.values.firstWhere(
          (s) => s.name == m['status'],
          orElse: () => RecognitionStatus.pending,
        ),
      );
}

/// Lightweight audio fingerprinting engine using spectral peak landmarks.
///
/// Algorithm (Shazam-inspired, runs fully offline):
/// 1. Convert PCM samples → frequency-domain magnitude spectrum (simplified FFT)
/// 2. Extract local maximum peaks per time frame (anchor points)
/// 3. Pair each anchor with nearby peaks → constellation map
/// 4. Hash each pair: (f1, f2, Δt) → 32-bit integer key
/// 5. Store landmark map as JSON for offline lookup and deferred online matching
class FingerprintEngine {
  static const int _frameSize = 1024;
  static const int _hopSize = 512;
  static const int _peaksPerFrame = 5;
  static const int _fanOut = 10; // Pairs per anchor

  /// Generate a fingerprint from raw 16-bit PCM samples.
  /// [sampleRate]: typically 44100 or 22050.
  ///
  /// Returns a JSON string suitable for storage and comparison.
  static String generateFromPcm(Int16List samples, int sampleRate) {
    final frames = _splitFrames(samples);
    final peaks = <List<int>>[];

    for (int fi = 0; fi < frames.length; fi++) {
      final magnitudes = _simplifiedDft(frames[fi]);
      final framePeaks = _extractPeaks(magnitudes, fi);
      peaks.addAll(framePeaks);
    }

    final landmarks = <String, int>{};
    for (int i = 0; i < peaks.length; i++) {
      for (int j = i + 1; j < math.min(i + _fanOut, peaks.length); j++) {
        final f1 = peaks[i][0]; // Frequency bin of anchor
        final f2 = peaks[j][0]; // Frequency bin of target
        final dt = peaks[j][1] - peaks[i][1]; // Time delta in frames
        if (dt <= 0 || dt > 200) continue;

        // Hash: combine f1, f2, dt into unique key
        final key = '${f1}_${f2}_$dt';
        landmarks[key] = peaks[i][1]; // Store anchor time offset
      }
    }

    return jsonEncode(landmarks);
  }

  /// Compare two fingerprint JSON strings.
  /// Returns a match score 0.0–1.0.
  static double compare(String fp1Json, String fp2Json) {
    final Map<String, dynamic> m1 = jsonDecode(fp1Json) as Map<String, dynamic>;
    final Map<String, dynamic> m2 = jsonDecode(fp2Json) as Map<String, dynamic>;
    if (m1.isEmpty || m2.isEmpty) return 0.0;

    int matches = 0;
    for (final key in m1.keys) {
      if (m2.containsKey(key)) matches++;
    }
    final maxKeys = math.max(m1.length, m2.length);
    return maxKeys > 0 ? matches / maxKeys : 0.0;
  }

  /// Compute a fast SHA-256-like hash from file bytes for deduplication.
  /// Uses FNV-1a 64-bit (no crypto dependency needed for fingerprinting).
  static String computeFileHash(Uint8List bytes) {
    // FNV-1a 32-bit — fits in Dart int, fast, no crypto dependency
    const fnvOffset32 = 2166136261;
    const fnvPrime32 = 16777619;
    var hash = fnvOffset32;
    // Sample every 64 bytes to stay fast on large audio files
    for (int i = 0; i < bytes.length; i += 64) {
      hash ^= bytes[i];
      hash = (hash * fnvPrime32) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  // ── Private helpers ─────────────────────────────────────────

  static List<Int16List> _splitFrames(Int16List samples) {
    final frames = <Int16List>[];
    int offset = 0;
    while (offset + _frameSize <= samples.length) {
      frames.add(samples.sublist(offset, offset + _frameSize));
      offset += _hopSize;
    }
    return frames;
  }

  /// Simplified magnitude spectrum using DFT (not full FFT — lightweight).
  static List<double> _simplifiedDft(Int16List frame) {
    const bins = 64; // Coarse frequency resolution
    final mags = List<double>.filled(bins, 0);
    final n = frame.length;

    for (int k = 0; k < bins; k++) {
      double real = 0, imag = 0;
      // Step over samples to stay O(N) per bin rather than O(N²)
      final step = n ~/ bins;
      for (int ni = 0; ni < n; ni += step) {
        final angle = -2 * math.pi * k * ni / n;
        real += frame[ni] * math.cos(angle);
        imag += frame[ni] * math.sin(angle);
      }
      mags[k] = math.sqrt(real * real + imag * imag);
    }
    return mags;
  }

  /// Extract top [_peaksPerFrame] frequency peaks from a magnitude spectrum.
  static List<List<int>> _extractPeaks(List<double> mags, int frameIndex) {
    final indexed = List.generate(mags.length, (i) => [i, mags[i]]);
    indexed.sort((a, b) => (b[1] as double).compareTo(a[1] as double));
    return indexed
        .take(_peaksPerFrame)
        .map((e) => [e[0] as int, frameIndex])
        .toList();
  }
}
