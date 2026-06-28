// cspell:disable
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';
import '../core/logger.dart';
import '../models/audio_fingerprint.dart';

/// ============================================================
/// AUDIO FINGERPRINTING SERVICE - Offline Music Recognition
/// ============================================================
///
/// Responsibilities:
/// - Capture audio samples from microphone
/// - Generate acoustic fingerprints (Chromaprint-like)
/// - Store fingerprints locally for offline processing
/// - Queue recognition requests when online
///
/// Architecture:
/// - Offline-first: Works without network, queues for later
/// - Uses audio FFT analysis for fingerprint generation
/// - Integrates with RecognitionQueueService for batch processing
///
class AudioFingerprintingService {
  static final AudioFingerprintingService _instance =
      AudioFingerprintingService._internal();
  factory AudioFingerprintingService() => _instance;
  AudioFingerprintingService._internal();

  // ── Dependencies ─────────────────────────────────────────
  final _audioRecorder = AudioRecorder();
  final _uuid = const Uuid();

  // ── State ─────────────────────────────────────────────────
  bool _isInitialized = false;
  bool _isRecording = false;
  FingerprintConfig _config = FingerprintConfig.defaultConfig();

  // ── Stream Controllers ───────────────────────────────────
  final _captureProgressController = StreamController<double>.broadcast();
  final _fingerprintReadyController =
      StreamController<AudioFingerprint>.broadcast();

  // ── Public Streams ───────────────────────────────────────
  /// Stream of capture progress (0.0 to 1.0)
  Stream<double> get captureProgress => _captureProgressController.stream;

  /// Stream of completed fingerprints
  Stream<AudioFingerprint> get fingerprintReady =>
      _fingerprintReadyController.stream;

  /// Current configuration
  FingerprintConfig get config => _config;

  /// Whether currently recording
  bool get isRecording => _isRecording;

  // ── Lifecycle ────────────────────────────────────────────

  /// Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Check microphone permission
      final micStatus = await Permission.microphone.request();
      if (!micStatus.isGranted) {
        Logger.warning('Microphone permission not granted for fingerprinting');
        return;
      }

      _isInitialized = true;
      Logger.info('AudioFingerprintingService initialized');
    } catch (e, st) {
      Logger.error('Failed to initialize fingerprinting service', null, e, st);
    }
  }

  /// Dispose and cleanup
  Future<void> dispose() async {
    if (_isRecording) {
      await stopCapture();
    }
    await _audioRecorder.dispose();
    await _captureProgressController.close();
    await _fingerprintReadyController.close();
    _isInitialized = false;
  }

  /// Update configuration
  void setConfig(FingerprintConfig config) {
    _config = config;
    Logger.info(
      'Fingerprint config updated: ${config.captureDurationSeconds}s capture',
    );
  }

  // ── Audio Capture ────────────────────────────────────────

  /// Start capturing audio for fingerprinting
  /// Returns the fingerprint ID for tracking
  Future<String?> startCapture() async {
    if (!_isInitialized) {
      await initialize();
    }

    if (_isRecording) {
      Logger.warning('Already recording, stop current capture first');
      return null;
    }

    try {
      // Check if recording is available
      final isAvailable = await _audioRecorder.hasPermission();
      if (!isAvailable) {
        Logger.error('Microphone permission denied');
        return null;
      }

      _isRecording = true;
      final fingerprintId = _uuid.v4();

      // Configure recording
      const config = RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 44100,
        numChannels: 1,
      );

      // Start recording
      await _audioRecorder.start(
        config,
        path: await _getTempRecordingPath(fingerprintId),
      );

      Logger.info('Started audio capture for fingerprinting: $fingerprintId');

      // Start progress timer
      _startProgressTimer(fingerprintId);

      return fingerprintId;
    } catch (e, st) {
      Logger.error('Failed to start audio capture', null, e, st);
      _isRecording = false;
      return null;
    }
  }

  /// Stop capture and generate fingerprint
  Future<AudioFingerprint?> stopCapture() async {
    if (!_isRecording) {
      Logger.warning('Not currently recording');
      return null;
    }

    try {
      _isRecording = false;

      // Stop recording
      final path = await _audioRecorder.stop();
      if (path == null) {
        Logger.error('Recording stopped but no file path returned');
        return null;
      }

      Logger.info('Audio capture complete: $path');

      // Generate fingerprint from recorded audio
      final fingerprint = await _generateFingerprint(path);

      // Clean up temp file if not saving
      if (!_config.saveAudioFile) {
        await _cleanupTempFile(path);
      }

      if (fingerprint != null) {
        _fingerprintReadyController.add(fingerprint);
      }

      return fingerprint;
    } catch (e, st) {
      Logger.error(
        'Failed to stop capture and generate fingerprint',
        null,
        e,
        st,
      );
      _isRecording = false;
      return null;
    }
  }

  /// Cancel current capture
  Future<void> cancelCapture() async {
    if (!_isRecording) return;

    _isRecording = false;
    final path = await _audioRecorder.stop();
    if (path != null) {
      await _cleanupTempFile(path);
    }
    Logger.info('Audio capture cancelled');
  }

  /// Capture audio for a fixed duration and auto-generate fingerprint
  Future<AudioFingerprint?> captureFixedDuration() async {
    final id = await startCapture();
    if (id == null) return null;

    // Wait for configured duration
    await Future.delayed(Duration(seconds: _config.captureDurationSeconds));

    return stopCapture();
  }

  // ── Fingerprint Generation ───────────────────────────────

  /// Generate acoustic fingerprint from audio file
  /// Uses FFT-based spectral analysis for pattern extraction
  Future<AudioFingerprint?> _generateFingerprint(String audioPath) async {
    try {
      final file = File(audioPath);
      if (!await file.exists()) {
        Logger.error('Audio file not found: $audioPath');
        return null;
      }

      // Read audio data (PCM format expected)
      final audioData = await file.readAsBytes();

      // Extract fingerprint using spectral analysis
      final fingerprintData = await _extractFingerprintData(audioData);

      if (fingerprintData.isEmpty) {
        Logger.warning('Generated empty fingerprint');
        return null;
      }

      final fingerprint = AudioFingerprint(
        id: _uuid.v4(),
        fingerprintData: fingerprintData,
        sampleDuration: _config.captureDurationSeconds.toDouble(),
        capturedAt: DateTime.now(),
        status: FingerprintStatus.pending,
        audioFilePath: _config.saveAudioFile ? audioPath : null,
      );

      Logger.info(
        'Fingerprint generated: ${fingerprint.id} with ${fingerprintData.length} features',
      );
      return fingerprint;
    } catch (e, st) {
      Logger.error('Failed to generate fingerprint', null, e, st);
      return null;
    }
  }

  /// Extract fingerprint data using spectral analysis
  /// Simplified Chromaprint-like algorithm
  Future<List<int>> _extractFingerprintData(Uint8List audioData) async {
    try {
      // Convert bytes to samples (16-bit PCM)
      final samples = _convertBytesToSamples(audioData);

      if (samples.length < 1024) {
        Logger.warning('Audio sample too short for fingerprinting');
        return [];
      }

      // Apply FFT analysis
      final fftData = await _performFFT(samples);

      // Extract sub-bands (simplified spectral analysis)
      final subBands = _extractSubBands(fftData);

      // Quantize to compact fingerprint
      final fingerprint = _quantizeFingerprint(subBands);

      return fingerprint;
    } catch (e, st) {
      Logger.error('Fingerprint extraction failed', null, e, st);
      return [];
    }
  }

  // ── Helper Methods ───────────────────────────────────────

  List<double> _convertBytesToSamples(Uint8List audioData) {
    final samples = <double>[];

    // Convert 16-bit PCM to float samples (-1.0 to 1.0)
    for (int i = 0; i < audioData.length - 1; i += 2) {
      final int16 = (audioData[i + 1] << 8) | audioData[i];
      final sample = int16 >= 32768 ? int16 - 65536 : int16;
      samples.add(sample / 32768.0);
    }

    return samples;
  }

  Future<List<double>> _performFFT(List<double> samples) async {
    // Simplified FFT using method channel to native
    try {
      const platform = MethodChannel('com.mudoo.player/fingerprint');
      final result = await platform.invokeMethod<List<dynamic>>('performFFT', {
        'samples': samples,
      });
      return result?.cast<double>() ?? [];
    } on MissingPluginException {
      // Fallback: use simple spectral analysis
      return _simpleSpectralAnalysis(samples);
    } catch (e) {
      return _simpleSpectralAnalysis(samples);
    }
  }

  List<double> _simpleSpectralAnalysis(List<double> samples) {
    // Simple energy-based analysis per frequency band
    final bands = <double>[];
    final bandSize = samples.length ~/ 16;

    for (int i = 0; i < 16; i++) {
      double energy = 0;
      final start = i * bandSize;
      final end = min(start + bandSize, samples.length);

      for (int j = start; j < end; j++) {
        energy += samples[j] * samples[j];
      }

      bands.add(energy / (end - start));
    }

    return bands;
  }

  List<List<double>> _extractSubBands(List<double> fftData) {
    // Group FFT data into sub-bands
    final subBands = <List<double>>[];
    const framesPerSecond = 5;
    final frameSize = fftData.length ~/ framesPerSecond;

    for (int i = 0; i < framesPerSecond; i++) {
      final start = i * frameSize;
      final end = min(start + frameSize, fftData.length);
      subBands.add(fftData.sublist(start, end));
    }

    return subBands;
  }

  List<int> _quantizeFingerprint(List<List<double>> subBands) {
    // Quantize to compact integer representation
    final fingerprint = <int>[];

    for (final band in subBands) {
      for (int i = 0; i < band.length - 1; i++) {
        // Encode difference between adjacent bands
        final diff = band[i + 1] - band[i];
        final quantized = ((diff * 10) + 128).toInt().clamp(0, 255);
        fingerprint.add(quantized);
      }
    }

    return fingerprint;
  }

  Future<String> _getTempRecordingPath(String id) async {
    final tempDir = await getTemporaryDirectory();
    return '${tempDir.path}/fingerprint_$id.pcm';
  }

  Future<void> _cleanupTempFile(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      // Ignore cleanup errors
    }
  }

  void _startProgressTimer(String fingerprintId) {
    final totalDuration = _config.captureDurationSeconds;
    var elapsed = 0;

    Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!_isRecording || elapsed >= totalDuration * 10) {
        timer.cancel();
        return;
      }

      elapsed++;
      final progress = elapsed / (totalDuration * 10);
      _captureProgressController.add(progress);
    });
  }
}
