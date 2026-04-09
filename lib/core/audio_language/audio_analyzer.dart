// cspell:disable
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:path_provider/path_provider.dart';
import '../logger.dart';

// NOTE: FFmpeg désactivé - package ffmpeg_kit_flutter discontinu
// Pour réactiver la conversion audio, utiliser une alternative comme:
// - just_audio avec export (si supporté)
// - flutter_sound
// - ou implémentation native platform channel

/// ============================================================
/// AUDIO ANALYZER — Feature Extraction for Language Detection
/// ============================================================
/// Extracts audio features from any audio file:
/// - Converts to mono WAV 16kHz (required for ML models)
/// - Extracts 5-10 second vocal segments
/// - Computes MFCC coefficients
/// - Generates spectrogram data
/// ============================================================

class AudioFeatures {
  final String sourcePath;
  final String processedPath;
  final List<List<double>> mfccFrames;
  final List<double> energyProfile;
  final double durationSeconds;
  final bool hasVoiceActivity;

  AudioFeatures({
    required this.sourcePath,
    required this.processedPath,
    required this.mfccFrames,
    required this.energyProfile,
    required this.durationSeconds,
    required this.hasVoiceActivity,
  });

  List<double> get averageMfcc {
    if (mfccFrames.isEmpty) return List.filled(13, 0.0);
    final sum = List<double>.filled(13, 0.0);
    for (final frame in mfccFrames) {
      for (var i = 0; i < frame.length && i < 13; i++) {
        sum[i] += frame[i];
      }
    }
    return sum.map((s) => s / mfccFrames.length).toList();
  }
}

class AudioAnalyzer {
  static AudioAnalyzer? _instance;
  factory AudioAnalyzer() => _instance ??= AudioAnalyzer._();
  AudioAnalyzer._();

  bool _initialized = false;
  String? _tempDir;

  Future<void> initialize() async {
    if (_initialized) return;
    final dir = await getTemporaryDirectory();
    _tempDir = '${dir.path}/audio_analysis';
    final tempDir = Directory(_tempDir!);
    if (!await tempDir.exists()) {
      await tempDir.create(recursive: true);
    }
    _initialized = true;
    Logger.info('AudioAnalyzer initialized', 'AudioAnalyzer');
  }

  Future<AudioFeatures?> extractFeatures(
    String audioPath, {
    int maxAnalysisSeconds = 30,
  }) async {
    if (!_initialized) await initialize();

    try {
      final processedPath = await _preprocessAudio(
        audioPath,
        maxDurationSeconds: maxAnalysisSeconds,
      );
      if (processedPath == null) return null;

      final rawFeatures = await _extractRawFeatures(processedPath);
      if (rawFeatures == null) return null;

      final mfccFrames = _computeMFCC(
        rawFeatures.samples,
        rawFeatures.sampleRate,
      );
      final hasVoice = _detectVoiceActivity(rawFeatures.energyProfile);

      return AudioFeatures(
        sourcePath: audioPath,
        processedPath: processedPath,
        mfccFrames: mfccFrames,
        energyProfile: rawFeatures.energyProfile,
        durationSeconds: rawFeatures.durationSeconds,
        hasVoiceActivity: hasVoice,
      );
    } catch (e, st) {
      Logger.error('Feature extraction failed', 'AudioAnalyzer', e, st);
      return null;
    }
  }

  Future<String?> _preprocessAudio(
    String inputPath, {
    required int maxDurationSeconds,
  }) async {
    // NOTE: FFmpeg désactivé - conversion audio non disponible
    // Retourne le fichier seulement si c'est déjà un WAV 16kHz mono
    // ou null pour les autres formats (MP3, FLAC, M4A, etc.)

    final lowerPath = inputPath.toLowerCase();
    if (lowerPath.endsWith('.wav')) {
      // Pour les fichiers WAV, on suppose qu'ils sont déjà au bon format
      // ou on pourrait ajouter une validation d'en-tête WAV ici
      Logger.info(
        'Using WAV file directly (FFmpeg disabled): $inputPath',
        'AudioAnalyzer',
      );
      return inputPath;
    }

    // Formats non-WAV non supportés sans FFmpeg
    Logger.warning(
      'Audio format not supported without FFmpeg: $inputPath. '
          'Only WAV files are supported for language detection.',
      'AudioAnalyzer',
    );
    return null;
  }

  Future<_RawFeatures?> _extractRawFeatures(String wavPath) async {
    try {
      final file = File(wavPath);
      final bytes = await file.readAsBytes();
      if (bytes.length < 44) return null;

      final sampleRate = _bytesToInt32(bytes, 24);
      const dataOffset = 44;
      final samples = <double>[];
      final energyValues = <double>[];

      const frameSize = 512;
      var frameEnergy = 0.0;
      var frameCount = 0;

      for (var i = dataOffset; i < bytes.length - 1; i += 2) {
        final sample = _bytesToInt16(bytes, i) / 32768.0;
        samples.add(sample);
        frameEnergy += sample * sample;
        frameCount++;

        if (frameCount >= frameSize) {
          energyValues.add(math.sqrt(frameEnergy / frameSize));
          frameEnergy = 0.0;
          frameCount = 0;
        }
      }

      final durationSeconds = samples.length / sampleRate;
      return _RawFeatures(
        samples: samples,
        sampleRate: sampleRate,
        energyProfile: energyValues,
        durationSeconds: durationSeconds,
      );
    } catch (e) {
      return null;
    }
  }

  List<List<double>> _computeMFCC(List<double> samples, int sampleRate) {
    const numCoefficients = 13;
    const frameSize = 512;
    const hopSize = 256;
    final mfccFrames = <List<double>>[];

    for (var start = 0; start < samples.length - frameSize; start += hopSize) {
      final frame = samples.sublist(start, start + frameSize);
      final windowed = _applyHammingWindow(frame);
      final spectrum = _computeSpectrum(windowed);
      final melEnergies = _applyMelFilterbank(spectrum, sampleRate, 26);
      final logEnergies = melEnergies.map((e) => math.log(e + 1e-10)).toList();
      final mfcc = _computeDCT(logEnergies, numCoefficients);
      mfccFrames.add(mfcc);
    }
    return mfccFrames;
  }

  List<double> _applyHammingWindow(List<double> frame) {
    final n = frame.length;
    return List.generate(
      n,
      (i) => frame[i] * (0.54 - 0.46 * math.cos(2 * math.pi * i / (n - 1))),
    );
  }

  List<double> _computeSpectrum(List<double> frame) {
    final n = frame.length;
    final magnitudes = <double>[];
    for (var k = 0; k < n ~/ 2; k++) {
      var real = 0.0;
      var imag = 0.0;
      for (var t = 0; t < n; t++) {
        final angle = -2 * math.pi * k * t / n;
        real += frame[t] * math.cos(angle);
        imag += frame[t] * math.sin(angle);
      }
      magnitudes.add(math.sqrt(real * real + imag * imag));
    }
    return magnitudes;
  }

  List<double> _applyMelFilterbank(
    List<double> spectrum,
    int sampleRate,
    int numFilters,
  ) {
    final minMel = _hzToMel(0);
    final maxMel = _hzToMel(sampleRate / 2);
    final melStep = (maxMel - minMel) / (numFilters + 1);
    final energies = <double>[];

    for (var i = 0; i < numFilters; i++) {
      final centerMel = minMel + melStep * (i + 1);
      final leftMel = minMel + melStep * i;
      final rightMel = minMel + melStep * (i + 2);

      var energy = 0.0;
      for (var j = 0; j < spectrum.length; j++) {
        final freq = j * sampleRate / (spectrum.length * 2);
        final mel = _hzToMel(freq);

        double weight = 0.0;
        if (mel >= leftMel && mel <= centerMel) {
          weight = (mel - leftMel) / (centerMel - leftMel);
        } else if (mel > centerMel && mel <= rightMel) {
          weight = (rightMel - mel) / (rightMel - centerMel);
        }

        energy += spectrum[j] * weight;
      }
      energies.add(energy);
    }
    return energies;
  }

  double _hzToMel(double hz) => 2595 * math.log(1 + hz / 700);

  List<double> _computeDCT(List<double> input, int numCoefficients) {
    final output = <double>[];

    for (var k = 0; k < numCoefficients; k++) {
      var sum = 0.0;
      for (var i = 0; i < input.length; i++) {
        sum += input[i] * math.cos(math.pi * k * (i + 0.5) / input.length);
      }
      output.add(sum);
    }
    return output;
  }

  bool _detectVoiceActivity(List<double> energyProfile) {
    if (energyProfile.isEmpty) return false;
    final avgEnergy =
        energyProfile.reduce((a, b) => a + b) / energyProfile.length;
    return avgEnergy > 0.01;
  }

  int _bytesToInt16(List<int> bytes, int offset) {
    return bytes[offset] | (bytes[offset + 1] << 8);
  }

  int _bytesToInt32(List<int> bytes, int offset) {
    return bytes[offset] |
        (bytes[offset + 1] << 8) |
        (bytes[offset + 2] << 16) |
        (bytes[offset + 3] << 24);
  }

  // ignore: unused_element
  String _hashPath(String path) => path.hashCode.toString();

  Future<void> cleanup() async {
    if (_tempDir != null) {
      final dir = Directory(_tempDir!);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    }
  }
}

class _RawFeatures {
  final List<double> samples;
  final int sampleRate;
  final List<double> energyProfile;
  final double durationSeconds;

  _RawFeatures({
    required this.samples,
    required this.sampleRate,
    required this.energyProfile,
    required this.durationSeconds,
  });
}
