// cspell:disable
// =====================================================
// MUSIC RECOGNITION API - Abstract Interface
// Mudoo Architecture
// =====================================================

import '../models/audio_fingerprint.dart';

/// Abstract interface for music recognition services
///
/// Implementations:
/// - AcoustIdApi: Uses AcoustID service (free, open source)
/// - AudDApi: Commercial recognition service
/// - CustomApi: Proprietary backend service
///
/// Architecture:
/// - Pure abstract interface for dependency injection
/// - Offline-first: implementations handle their own retry logic
/// - Results standardized to RecognitionResult format
///
abstract class MusicRecognitionApi {
  /// API name/identifier
  String get apiName;

  /// Whether the API is available (has credentials, network reachable)
  Future<bool> isAvailable();

  /// Submit fingerprint for recognition
  /// Returns null if not identified or error
  Future<RecognitionResult?> recognize(AudioFingerprint fingerprint);

  /// Submit multiple fingerprints for batch recognition
  /// More efficient than individual calls
  Future<List<RecognitionResult?>> recognizeBatch(
    List<AudioFingerprint> fingerprints,
  );

  /// Get API status and quota info
  Future<ApiStatus> getStatus();
}

/// API status and quota information
class ApiStatus {
  final bool isAvailable;
  final int? remainingRequests;
  final DateTime? resetTime;
  final String? errorMessage;
  final Map<String, dynamic>? rawData;

  const ApiStatus({
    required this.isAvailable,
    this.remainingRequests,
    this.resetTime,
    this.errorMessage,
    this.rawData,
  });
}

/// AcoustID API implementation placeholder
/// Free, open-source music fingerprinting service
class AcoustIdApi implements MusicRecognitionApi {
  @override
  String get apiName => 'AcoustID';

  final String? _apiKey;

  AcoustIdApi({String? apiKey}) : _apiKey = apiKey;

  @override
  Future<bool> isAvailable() async {
    // Check if API key is configured
    if (_apiKey == null || _apiKey.isEmpty) return false;

    // Check network connectivity
    // TODO: Implement connectivity check
    return true;
  }

  @override
  Future<RecognitionResult?> recognize(AudioFingerprint fingerprint) async {
    if (!await isAvailable()) return null;

    try {
      // TODO: Implement AcoustID API call
      // 1. Convert fingerprint to AcoustID format
      // 2. Submit to api.acoustid.org
      // 3. Parse response and map to RecognitionResult

      // Placeholder implementation
      return null;
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<RecognitionResult?>> recognizeBatch(
    List<AudioFingerprint> fingerprints,
  ) async {
    // AcoustID doesn't support true batching, so we process sequentially
    final results = <RecognitionResult?>[];
    for (final fp in fingerprints) {
      results.add(await recognize(fp));
    }
    return results;
  }

  @override
  Future<ApiStatus> getStatus() async {
    if (_apiKey == null || _apiKey.isEmpty) {
      return const ApiStatus(
        isAvailable: false,
        errorMessage: 'API key not configured',
      );
    }
    return const ApiStatus(isAvailable: true, remainingRequests: null);
  }
}

/// Composite API that tries multiple services in order
/// Falls back to next service if primary fails
class CompositeRecognitionApi implements MusicRecognitionApi {
  @override
  String get apiName => 'Composite';

  final List<MusicRecognitionApi> _apis;

  CompositeRecognitionApi(this._apis);

  @override
  Future<bool> isAvailable() async {
    for (final api in _apis) {
      if (await api.isAvailable()) return true;
    }
    return false;
  }

  @override
  Future<RecognitionResult?> recognize(AudioFingerprint fingerprint) async {
    for (final api in _apis) {
      if (!await api.isAvailable()) continue;

      try {
        final result = await api.recognize(fingerprint);
        if (result != null && result.confidence > 0.5) {
          return result;
        }
      } catch (e) {
        // Try next API
        continue;
      }
    }
    return null;
  }

  @override
  Future<List<RecognitionResult?>> recognizeBatch(
    List<AudioFingerprint> fingerprints,
  ) async {
    final results = <RecognitionResult?>[];

    for (final fp in fingerprints) {
      results.add(await recognize(fp));
    }
    return results;
  }

  @override
  Future<ApiStatus> getStatus() async {
    for (final api in _apis) {
      final status = await api.getStatus();
      if (status.isAvailable) return status;
    }
    return const ApiStatus(
      isAvailable: false,
      errorMessage: 'No recognition APIs available',
    );
  }
}
