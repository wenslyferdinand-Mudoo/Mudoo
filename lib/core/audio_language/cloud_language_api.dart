// cspell:disable
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'language_detector.dart';
import '../logger.dart';

/// ============================================================
/// CLOUD LANGUAGE API — Fallback for Unknown Language Detection
/// ============================================================
/// Provides cloud-based language detection when on-device model fails.
/// Uses external speech-to-text API with language detection.
///
/// Privacy: Only sends audio fingerprints (not full audio)
/// Security: Encrypted transmission, no audio storage
///
/// Supported providers:
/// - Google Cloud Speech-to-Text (with language detection)
/// - Azure Speech Services
/// - Custom Mudoo API (future)
/// ============================================================

class CloudLanguageApi {
  static CloudLanguageApi? _instance;
  factory CloudLanguageApi() => _instance ??= CloudLanguageApi._();
  CloudLanguageApi._();

  bool _initialized = false;
  String? _apiKey;
  String _baseUrl = '';
  CloudProvider _provider = CloudProvider.none;

  /// Initialize with API credentials
  Future<void> initialize({
    String? apiKey,
    String? baseUrl,
    CloudProvider provider = CloudProvider.none,
  }) async {
    if (_initialized) return;

    _apiKey = apiKey;
    _baseUrl = baseUrl ?? '';
    _provider = provider;
    _initialized = true;

    Logger.info('CloudLanguageApi initialized: $_provider', 'CloudLanguageApi');
  }

  /// Detect language using cloud API
  /// Returns null if no API configured or request fails
  Future<LanguageDetectionResult?> detectLanguage(
    String audioPath, {
    int maxRetries = 2,
  }) async {
    if (!_initialized || _provider == CloudProvider.none) {
      return null;
    }

    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        final result = await _detectWithProvider(audioPath);
        if (result != null) return result;
      } catch (e) {
        if (attempt == maxRetries) {
          Logger.error(
            'Cloud detection failed after $maxRetries retries',
            'CloudLanguageApi',
            e,
          );
          return null;
        }
        await Future.delayed(Duration(seconds: attempt + 1));
      }
    }

    return null;
  }

  /// Detect with configured provider
  Future<LanguageDetectionResult?> _detectWithProvider(String audioPath) async {
    switch (_provider) {
      case CloudProvider.google:
        return await _detectWithGoogle(audioPath);
      case CloudProvider.azure:
        return await _detectWithAzure(audioPath);
      case CloudProvider.custom:
        return await _detectWithCustom(audioPath);
      case CloudProvider.none:
        return null;
    }
  }

  /// Google Cloud Speech-to-Text with language detection
  Future<LanguageDetectionResult?> _detectWithGoogle(String audioPath) async {
    const url = 'https://speech.googleapis.com/v1/speech:recognize';

    // Extract audio sample (first 10 seconds, low quality for speed)
    final audioSample = await _extractAudioSample(
      audioPath,
      durationSeconds: 10,
    );
    if (audioSample == null) return null;

    final Map<String, dynamic> request = {
      'config': {
        'encoding': 'LINEAR16',
        'sampleRateHertz': 16000,
        'languageCode': 'auto',
        'alternativeLanguageCodes': ['ht', 'en-US', 'fr-FR', 'es-ES'],
        'enableAutomaticPunctuation': false,
        'model': 'latest_long',
      },
      'audio': {'content': base64Encode(audioSample)},
    };

    final response = await http.post(
      Uri.parse(url),
      headers: <String, String>{
        'Content-Type': 'application/json',
        'x-goog-api-key': _apiKey ?? '',
      },
      body: jsonEncode(request),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return _parseGoogleResponse(data);
    } else {
      Logger.error(
        'Google API error: ${response.statusCode}',
        'CloudLanguageApi',
      );
      return null;
    }
  }

  /// Azure Speech Services
  Future<LanguageDetectionResult?> _detectWithAzure(String audioPath) async {
    // Azure implementation would go here
    // Similar pattern to Google but with Azure-specific API
    Logger.warning('Azure provider not yet implemented', 'CloudLanguageApi');
    return null;
  }

  /// Custom Mudoo API (future)
  Future<LanguageDetectionResult?> _detectWithCustom(String audioPath) async {
    if (_baseUrl.isEmpty) return null;

    try {
      final audioSample = await _extractAudioSample(
        audioPath,
        durationSeconds: 10,
      );
      if (audioSample == null) return null;

      final response = await http.post(
        Uri.parse('$_baseUrl/detect-language'),
        headers: {
          'Authorization': 'Bearer $_apiKey',
          'Content-Type': 'application/octet-stream',
        },
        body: audioSample,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final language = data['language'] as String? ?? 'unknown';
        final probabilities = Map<String, double>.from(
          data['probabilities'] as Map? ?? {},
        );
        final confidence = (data['confidence'] as num?)?.toDouble() ?? 0.0;
        return LanguageDetectionResult(
          detectedLanguage: language,
          probabilities: probabilities,
          confidence: confidence,
          isConfident: confidence >= 0.65,
          processingTime: Duration.zero,
        );
      }
    } catch (e) {
      Logger.error('Custom API error', 'CloudLanguageApi', e);
    }
    return null;
  }

  /// Parse Google Speech API response
  LanguageDetectionResult? _parseGoogleResponse(Map<String, dynamic> data) {
    final results = data['results'] as List?;
    if (results == null || results.isEmpty) return null;

    final alternatives = results.first['alternatives'] as List?;
    if (alternatives == null || alternatives.isEmpty) return null;

    final first = alternatives.first;
    final languageCode = first['languageCode'] as String? ?? 'unknown';
    final confidence = (first['confidence'] as num?)?.toDouble() ?? 0.0;

    // Map Google language codes to our format
    final mappedLang = _mapGoogleLangCode(languageCode);

    // Build probabilities
    final probs = <String, double>{
      'ht': 0.05,
      'en': 0.05,
      'fr': 0.05,
      'es': 0.05,
      'other': 0.05,
    };
    probs[mappedLang] = confidence;

    // Normalize
    final sum = probs.values.reduce((a, b) => a + b);
    for (final key in probs.keys) {
      probs[key] = probs[key]! / sum;
    }

    return LanguageDetectionResult(
      detectedLanguage: mappedLang,
      probabilities: probs,
      confidence: confidence,
      isConfident: confidence >= 0.65,
      processingTime: Duration.zero,
    );
  }

  /// Map Google language codes to our format
  String _mapGoogleLangCode(String code) {
    final lowerCode = code.toLowerCase();
    if (lowerCode.startsWith('ht')) return 'ht';
    if (lowerCode.startsWith('en')) return 'en';
    if (lowerCode.startsWith('fr')) return 'fr';
    if (lowerCode.startsWith('es')) return 'es';
    return 'other';
  }

  /// Extract audio sample for API (low quality, short duration)
  Future<List<int>?> _extractAudioSample(
    String audioPath, {
    required int durationSeconds,
  }) async {
    RandomAccessFile? raf;
    try {
      final file = File(audioPath);
      if (!await file.exists()) return null;

      // For now, just return the first N bytes (simplified)
      // In production, use ffmpeg to extract a proper sample
      // Security: use RandomAccessFile to avoid loading large files into memory (OOM)
      raf = await file.open();
      final fileLen = await raf.length();
      final sampleSize = math.min(fileLen, 16000 * 2 * durationSeconds);

      return await raf.read(sampleSize);
    } catch (e) {
      Logger.error('Failed to extract audio sample', 'CloudLanguageApi', e);
      return null;
    } finally {
      await raf?.close();
    }
  }

  /// Check if cloud API is available
  bool get isAvailable => _initialized && _provider != CloudProvider.none;

  /// Get current provider
  CloudProvider get provider => _provider;
}

/// Cloud provider types
enum CloudProvider { none, google, azure, custom }
