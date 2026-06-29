// cspell:disable
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:audio_decoder/audio_decoder.dart';
import '../audio_fingerprint.dart';

/// Worker class for background audio processing.
class AudioProcessor {
  /// Extract PCM samples and generate a fingerprint for an audio file.
  /// Runs in a background isolate to avoid blocking the UI.
  static Future<String?> fingerprintFile(String filePath) async {
    return compute(_fingerprintFileIsolate, filePath);
  }

  /// Internal isolate function for fingerprinting.
  static Future<String?> _fingerprintFileIsolate(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;

      final inputBytes = await file.readAsBytes();
      final ext = filePath.split('.').last.toLowerCase();

      // Trim to first 30 seconds for efficiency
      final trimmedBytes = await AudioDecoder.trimAudioBytes(
        inputBytes,
        formatHint: ext,
        start: Duration.zero,
        end: const Duration(seconds: 30),
      );

      // Convert to raw PCM (WAV headerless)
      final pcmBytes = await AudioDecoder.convertToWavBytes(
        trimmedBytes,
        formatHint: ext,
        includeHeader: false,
      );

      final samples = Int16List.view(pcmBytes.buffer);

      // Generate fingerprint
      return FingerprintEngine.generateFromPcm(samples, 44100);
    } catch (e) {
      // In isolate, we can't easily use the main Logger, but we'll try or just return null
      return null;
    }
  }

  /// Bulk fingerprinting using an isolate pool or sequential compute.
  static Future<Map<String, String>> fingerprintBatch(List<String> filePaths) async {
    final results = <String, String>{};
    for (final path in filePaths) {
      final fp = await fingerprintFile(path);
      if (fp != null) {
        results[path] = fp;
      }
    }
    return results;
  }
}
