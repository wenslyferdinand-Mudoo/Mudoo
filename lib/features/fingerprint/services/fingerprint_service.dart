import 'dart:io';
import 'dart:typed_data';
import '../audio_fingerprint.dart';
import '../fingerprint_repository.dart';
import '../../../utils/logger.dart';

/// High-level audio fingerprint service for Mudoo.
///
/// Workflow:
///   1. User taps "identify" → [captureAndIdentify] records audio / reads file
///   2. Fingerprint is computed offline via [FingerprintEngine]
///   3. Fingerprint is compared against local library for instant match
///   4. If no local match → queued for online recognition when network available
///   5. On network → [processRecognitionQueue] flushes the queue
class FingerprintService {
  final FingerprintRepository _repo;

  FingerprintService({FingerprintRepository? repo})
    : _repo = repo ?? FingerprintRepository();

  // ── Identify from file ─────────────────────────────────────

  /// Fingerprint a local audio file and try to match it.
  Future<IdentifyResult> identifyFile(String filePath) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      return IdentifyResult.error('File not found: $filePath');
    }

    final bytes = await file.readAsBytes();
    final hash = FingerprintEngine.computeFileHash(bytes);

    // Check if already fingerprinted
    final existing = await _repo.getByFileHash(hash);
    if (existing != null && existing.isIdentified) {
      return IdentifyResult.matched(
        title: existing.identifiedTitle ?? '',
        artist: existing.identifiedArtist ?? '',
        album: existing.identifiedAlbum,
      );
    }

    // Compute fingerprint from PCM (simplified: use raw bytes as proxy)
    final samples = _bytesToSamples(bytes);
    final fpData = FingerprintEngine.generateFromPcm(samples, 44100);

    // Save fingerprint
    final fp = AudioFingerprint(
      fileHash: hash,
      fingerprintData: fpData,
      recordedAt: DateTime.now(),
    );
    final fpId = await _repo.saveFingerprint(fp);

    // Try local library match
    final localMatch = await _tryLocalMatch(fpData);
    if (localMatch != null) {
      await _repo.markIdentified(
        fpId,
        title: localMatch.title,
        artist: localMatch.artist,
        album: localMatch.album,
      );
      return IdentifyResult.matched(
        title: localMatch.title,
        artist: localMatch.artist,
        album: localMatch.album,
      );
    }

    // Queue for online recognition
    await _repo.enqueue(
      RecognitionQueueEntry(fingerprintId: fpId, audioClipPath: filePath),
    );

    Logger.info('FingerprintService: queued $filePath for online recognition');
    return IdentifyResult.queued();
  }

  // ── Local matching ─────────────────────────────────────────

  Future<_LocalMatch?> _tryLocalMatch(String fpData) async {
    final unidentified = await _repo.getUnidentified();
    // Compare against all known fingerprints
    for (final existing in unidentified) {
      final score = FingerprintEngine.compare(fpData, existing.fingerprintData);
      if (score > 0.6) {
        return _LocalMatch(
          title: existing.identifiedTitle ?? 'Unknown',
          artist: existing.identifiedArtist ?? 'Unknown',
          album: existing.identifiedAlbum,
        );
      }
    }
    return null;
  }

  // ── Queue processing ───────────────────────────────────────

  /// Process pending recognition queue when network is available.
  /// [recognizer] is an abstract callback — wire your API here.
  Future<int> processRecognitionQueue({
    required Future<Map<String, String>?> Function(String fingerprintData)
    recognizer,
  }) async {
    final pending = await _repo.getPendingQueue();
    int matched = 0;

    for (final entry in pending) {
      if (!entry.canRetry) continue;

      // Get the fingerprint data
      // Note: for simplicity, we skip re-reading here.
      // In production, read from fingerprint_data via fpId.
      await _repo.updateQueueEntry(
        entry.id!,
        status: RecognitionStatus.processing,
        attempts: entry.attempts + 1,
      );

      try {
        // Call external recognizer
        final result = await recognizer(entry.audioClipPath ?? '');
        if (result != null) {
          await _repo.markIdentified(
            entry.fingerprintId,
            title: result['title'] ?? 'Unknown',
            artist: result['artist'] ?? 'Unknown',
            album: result['album'],
          );
          await _repo.updateQueueEntry(
            entry.id!,
            status: RecognitionStatus.identified,
            attempts: entry.attempts + 1,
          );
          matched++;
        } else {
          await _repo.updateQueueEntry(
            entry.id!,
            status: RecognitionStatus.noMatch,
            attempts: entry.attempts + 1,
          );
        }
      } catch (e) {
        await _repo.updateQueueEntry(
          entry.id!,
          status: RecognitionStatus.failed,
          attempts: entry.attempts + 1,
        );
        Logger.warning('FingerprintService: recognition failed — $e');
      }
    }

    Logger.info('FingerprintService: processed queue — $matched matched');
    return matched;
  }

  // ── Helpers ────────────────────────────────────────────────

  /// Simple byte-to-Int16 conversion for fingerprinting.
  Int16List _bytesToSamples(Uint8List bytes) {
    final length = bytes.length ~/ 2;
    final samples = Int16List(length);
    for (int i = 0; i < length; i++) {
      samples[i] = (bytes[i * 2 + 1] << 8) | bytes[i * 2];
    }
    return samples;
  }
}

class _LocalMatch {
  final String title;
  final String artist;
  final String? album;
  const _LocalMatch({required this.title, required this.artist, this.album});
}

/// Result of an identify operation.
class IdentifyResult {
  final bool isMatched;
  final bool isQueued;
  final String? title;
  final String? artist;
  final String? album;
  final String? errorMessage;

  const IdentifyResult._({
    this.isMatched = false,
    this.isQueued = false,
    this.title,
    this.artist,
    this.album,
    this.errorMessage,
  });

  factory IdentifyResult.matched({
    required String title,
    required String artist,
    String? album,
  }) => IdentifyResult._(
    isMatched: true,
    title: title,
    artist: artist,
    album: album,
  );

  factory IdentifyResult.queued() => const IdentifyResult._(isQueued: true);

  factory IdentifyResult.error(String message) =>
      IdentifyResult._(errorMessage: message);
}
