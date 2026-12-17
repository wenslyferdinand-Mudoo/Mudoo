// cspell:disable
import 'dart:async';
// import 'dart:io';  // DÉSACTIVÉ - plus utilisé sans TFLite
// import 'package:tflite_flutter/tflite_flutter.dart';  // DÉSACTIVÉ - Dépendances natives lourdes
import 'audio_analyzer.dart';
import 'confidence_engine.dart';
import '../logger.dart';

// NOTE: TensorFlow Lite désactivé - tflite_flutter a des dépendances natives lourdes
// La détection de langue utilise uniquement l'heuristique (fallback) basée sur:
// - Les patterns de chemins de fichiers (noms de dossiers/fichiers)
// - Les caractéristiques audio de base (MFCC sans modèle ML)
// Pour réactiver TFLite, utiliser: tflite_flutter ou tflite_flutter_helper

/// ============================================================
/// LANGUAGE DETECTOR — AI-Based Audio Language Detection
/// ============================================================
/// Uses TensorFlow Lite model for on-device language detection.
/// Supports: Haitian Creole (ht), English (en), French (fr), Spanish (es)
///
/// Model Input: MFCC features (13 coefficients x 100 frames)
/// Model Output: Language probabilities [ht, en, fr, es, other]
/// ============================================================

/// Language detection result
class LanguageDetectionResult {
  final String detectedLanguage;
  final Map<String, double> probabilities;
  final double confidence;
  final bool isConfident;
  final Duration processingTime;

  LanguageDetectionResult({
    required this.detectedLanguage,
    required this.probabilities,
    required this.confidence,
    required this.isConfident,
    required this.processingTime,
  });

  factory LanguageDetectionResult.unknown() {
    return LanguageDetectionResult(
      detectedLanguage: 'unknown',
      probabilities: {'ht': 0.0, 'en': 0.0, 'fr': 0.0, 'es': 0.0, 'other': 1.0},
      confidence: 0.0,
      isConfident: false,
      processingTime: Duration.zero,
    );
  }

  Map<String, dynamic> toJson() => {
    'language': detectedLanguage,
    'confidence': confidence,
    'probabilities': probabilities,
    'isConfident': isConfident,
  };
}

class LanguageDetector {
  static LanguageDetector? _instance;
  factory LanguageDetector() => _instance ??= LanguageDetector._();
  LanguageDetector._();

  //   Interpreter? _interpreter;  // DÉSACTIVÉ - TFLite non disponible
  final _analyzer = AudioAnalyzer();
  final _confidenceEngine = ConfidenceEngine();
  bool _initialized = false;

  /// Supported languages with display names
  static const Map<String, String> languageNames = {
    'ht': 'Kreyòl',
    'en': 'English',
    'fr': 'Français',
    'es': 'Español',
    'other': 'Other',
    'unknown': 'Unknown',
  };

  /// Language codes in model output order (conservé pour référence)
  /// NOTE: Non utilisé sans TFLite
  // ignore: unused_field
  static const List<String> _modelOutputOrder = [
    'ht',
    'en',
    'fr',
    'es',
    'other',
  ];

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      await _analyzer.initialize();
      await _loadModel();
      _initialized = true;
      Logger.info('LanguageDetector initialized', 'LanguageDetector');
    } catch (e, st) {
      Logger.error(
        'LanguageDetector initialization failed',
        'LanguageDetector',
        e,
        st,
      );
      _initialized = false;
    }
  }

  /// Load TFLite model from assets
  /// NOTE: Désactivé - TFLite non disponible sans tflite_flutter
  Future<void> _loadModel() async {
    // TFLite désactivé - utilise uniquement l'heuristique
    Logger.info(
      'TFLite model loading skipped (package disabled), using heuristic detection',
      'LanguageDetector',
    );
    // L'heuristique dans _runInference sera utilisée automatiquement
    // car _interpreter est toujours null
  }

  /// Detect language from audio file
  /// Returns [LanguageDetectionResult] with detected language and confidence
  Future<LanguageDetectionResult> detectLanguage(String audioPath) async {
    if (!_initialized) await initialize();

    final stopwatch = Stopwatch()..start();

    try {
      // Step 1: Extract audio features
      final features = await _analyzer.extractFeatures(
        audioPath,
        maxAnalysisSeconds: 30,
      );

      if (features == null) {
        Logger.warning(
          'Failed to extract features from $audioPath',
          'LanguageDetector',
        );
        return LanguageDetectionResult.unknown();
      }

      // Step 2: Check for voice activity
      if (!features.hasVoiceActivity) {
        Logger.info(
          'No voice activity detected in $audioPath',
          'LanguageDetector',
        );
        return LanguageDetectionResult.unknown();
      }

      // Step 3: Run inference
      final probabilities = await _runInference(features);

      // Step 4: Apply confidence scoring
      final scoredResult = _confidenceEngine.score(
        probabilities,
        features: features,
      );

      stopwatch.stop();

      return LanguageDetectionResult(
        detectedLanguage: scoredResult['language'] as String,
        probabilities: probabilities,
        confidence: scoredResult['confidence'] as double,
        isConfident: scoredResult['isConfident'] as bool,
        processingTime: stopwatch.elapsed,
      );
    } catch (e, st) {
      Logger.error('Language detection failed', 'LanguageDetector', e, st);
      return LanguageDetectionResult.unknown();
    }
  }

  /// Run TFLite model inference
  /// NOTE: Désactivé - utilise uniquement l'heuristique
  Future<Map<String, double>> _runInference(AudioFeatures features) async {
    // TFLite désactivé - utilise l'heuristique basée sur le chemin
    // et les caractéristiques audio de base
    return _heuristicDetection(features);
  }

  /// Prepare MFCC data for model input
  /// NOTE: Désactivé - non utilisé sans TFLite
  /// Gardé pour compatibilité future si TFLite est réactivé
  // ignore: unused_element
  List<List<List<List<double>>>> _prepareMfccInput(
    List<List<double>> mfccFrames, {
    required int targetFrames,
  }) {
    const numCoefficients = 13;

    // Normalize frame count
    List<List<double>> normalizedFrames;
    if (mfccFrames.length >= targetFrames) {
      // Take center segment
      final start = (mfccFrames.length - targetFrames) ~/ 2;
      normalizedFrames = mfccFrames.sublist(start, start + targetFrames);
    } else {
      // Pad with zeros
      normalizedFrames = [...mfccFrames];
      while (normalizedFrames.length < targetFrames) {
        normalizedFrames.add(List.filled(numCoefficients, 0.0));
      }
    }

    // Reshape to [1, targetFrames, numCoefficients, 1] for CNN input
    final input = List.filled(
      1,
      normalizedFrames.map((frame) {
        // Ensure 13 coefficients per frame
        final paddedFrame = frame.length >= numCoefficients
            ? frame.sublist(0, numCoefficients)
            : [...frame, ...List.filled(numCoefficients - frame.length, 0.0)];
        // Each coefficient is wrapped in a list for 4D tensor
        return paddedFrame.map((coeff) => [coeff]).toList();
      }).toList(),
    );

    return input;
  }

  /// Heuristic fallback when model unavailable
  /// Uses file path patterns and audio characteristics
  Map<String, double> _heuristicDetection(AudioFeatures features) {
    final path = features.sourcePath.toLowerCase();
    final probs = <String, double>{
      'ht': 0.1,
      'en': 0.1,
      'fr': 0.1,
      'es': 0.1,
      'other': 0.6,
    };

    // Path-based heuristics
    if (path.contains('kreyol') ||
        path.contains('ayisyen') ||
        path.contains('haiti') ||
        path.contains('compas') ||
        path.contains('zouk')) {
      probs['ht'] = 0.6;
      probs['other'] = 0.2;
    } else if (path.contains('francais') ||
        path.contains('français') ||
        path.contains('french') ||
        path.contains('variété')) {
      probs['fr'] = 0.6;
      probs['other'] = 0.2;
    } else if (path.contains('english') ||
        path.contains('pop') ||
        path.contains('rock') ||
        path.contains('hip hop')) {
      probs['en'] = 0.5;
      probs['other'] = 0.3;
    } else if (path.contains('espanol') ||
        path.contains('español') ||
        path.contains('spanish') ||
        path.contains('latino') ||
        path.contains('reggaeton') ||
        path.contains('salsa')) {
      probs['es'] = 0.6;
      probs['other'] = 0.2;
    }

    // Audio characteristic heuristics could be added here
    // e.g., rhythm patterns, spectral features

    return probs;
  }

  /// Batch detect languages for multiple files
  /// Processes in parallel with concurrency limit
  Future<Map<String, LanguageDetectionResult>> detectLanguagesBatch(
    List<String> audioPaths, {
    int maxConcurrency = 3,
  }) async {
    final results = <String, LanguageDetectionResult>{};
    final semaphore = _Semaphore(maxConcurrency);

    await Future.wait(
      audioPaths.map((path) async {
        await semaphore.acquire();
        try {
          results[path] = await detectLanguage(path);
        } finally {
          semaphore.release();
        }
      }),
    );

    return results;
  }

  bool get isInitialized => _initialized;
  bool get hasModel => false; // TFLite désactivé - toujours false

  Future<void> dispose() async {
    // _interpreter?.close();  // DÉSACTIVÉ
    // _interpreter = null;    // DÉSACTIVÉ
    _initialized = false;
  }
}

/// Simple semaphore for concurrency control
class _Semaphore {
  final int maxCount;
  int _count = 0;
  final _waiters = <Completer<void>>[];

  _Semaphore(this.maxCount);

  Future<void> acquire() async {
    if (_count < maxCount) {
      _count++;
      return;
    }
    final completer = Completer<void>();
    _waiters.add(completer);
    await completer.future;
  }

  void release() {
    if (_waiters.isNotEmpty) {
      final completer = _waiters.removeAt(0);
      completer.complete();
    } else {
      _count--;
    }
  }
}
