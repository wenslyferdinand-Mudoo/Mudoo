// cspell:disable
// =====================================================
// MUSIC RECOGNITION API - Abstract Interface
// Mudoo Architecture
// =====================================================

import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;

import '../core/logger.dart';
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

/// AcoustID API implementation.
///
/// Free, open-source music fingerprinting service (https://acoustid.org).
///
/// OFFLINE-FIRST CONTRACT
/// ----------------------
/// This connector is OPTIONAL and used ONLY when the device has a working
/// internet connection AND a configured AcoustID API key. Every public method
/// fails gracefully (returns `null` / unavailable status) so that the offline
/// fingerprint capture + retry queue keeps working without any change.
///
/// FINGERPRINT FORMAT NOTE
/// -----------------------
/// AcoustID expects a **Chromaprint** fingerprint (URL-safe base64). The bytes
/// stored in [AudioFingerprint.fingerprintData] are forwarded as-is — this is
/// correct if your local capture pipeline produces Chromaprint signatures. If
/// the local fingerprint is a custom FFT signature, lookups will return no
/// match (the network round-trip still works and is logged).
class AcoustIdApi implements MusicRecognitionApi {
  @override
  String get apiName => 'AcoustID';

  static const String _host = 'api.acoustid.org';
  static const String _lookupPath = '/v2/lookup';
  static const Duration _timeout = Duration(seconds: 10);
  static const Duration _connectivityProbeTimeout = Duration(seconds: 3);

  final String? _apiKey;
  final http.Client _client;
  final Connectivity _connectivity;

  AcoustIdApi({String? apiKey, http.Client? client, Connectivity? connectivity})
    : _apiKey = (apiKey != null && apiKey.isNotEmpty)
          ? apiKey
          : (const String.fromEnvironment('MUDOO_ACOUSTID_KEY').isNotEmpty
                ? const String.fromEnvironment('MUDOO_ACOUSTID_KEY')
                : null),
      _client = client ?? http.Client(),
      _connectivity = connectivity ?? Connectivity();

  @override
  Future<bool> isAvailable() async {
    if (_apiKey == null || _apiKey.isEmpty) return false;
    try {
      final result = await _connectivity.checkConnectivity().timeout(
        _connectivityProbeTimeout,
      );
      // connectivity_plus 6.x returns List<ConnectivityResult>.
      return result.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<RecognitionResult?> recognize(AudioFingerprint fingerprint) async {
    if (!await isAvailable()) return null;

    try {
      final encodedFp = _encodeFingerprint(fingerprint.fingerprintData);
      if (encodedFp.isEmpty) return null;

      final uri = Uri.https(_host, _lookupPath);

      final response = await _client
          .post(
            uri,
            headers: <String, String>{
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: <String, String>{
              'client': _apiKey!,
              'format': 'json',
              'duration': fingerprint.sampleDuration.round().toString(),
              'fingerprint': encodedFp,
              'meta': 'recordings+releasegroups+compress',
            },
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        Logger.warning(
          'AcoustID: HTTP ${response.statusCode} — ${response.reasonPhrase}',
        );
        return null;
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      if (body['status'] != 'ok') {
        Logger.warning('AcoustID: error response — ${body['error']}');
        return null;
      }

      return _parseFirstResult(body, trackId: fingerprint.id);
    } on TimeoutException catch (_) {
      Logger.warning('AcoustID: request timeout');
      return null;
    } catch (e, st) {
      Logger.error('AcoustID: recognize failed', null, e, st);
      return null;
    }
  }

  @override
  Future<List<RecognitionResult?>> recognizeBatch(
    List<AudioFingerprint> fingerprints,
  ) async {
    // AcoustID doesn't support true batching, so we process sequentially.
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
    if (!await isAvailable()) {
      return const ApiStatus(
        isAvailable: false,
        errorMessage: 'No network connectivity',
      );
    }
    return const ApiStatus(isAvailable: true);
  }

  // ── Helpers ────────────────────────────────────────────────

  /// Encode raw fingerprint bytes to AcoustID-compatible URL-safe base64
  /// (without padding). Returns empty string if the input is empty.
  String _encodeFingerprint(List<int> data) {
    if (data.isEmpty) return '';
    final encoded = base64UrlEncode(data);
    // AcoustID's reference client strips `=` padding.
    return encoded.replaceAll('=', '');
  }

  /// Parse the first usable recording from an AcoustID JSON payload.
  /// AcoustID may return multiple results; we pick the highest-scoring
  /// recording. Returns `null` if no recording metadata is present.
  RecognitionResult? _parseFirstResult(
    Map<String, dynamic> body, {
    required String trackId,
  }) {
    final results = body['results'] as List<dynamic>?;
    if (results == null || results.isEmpty) return null;

    final sorted = [...results]
      ..sort((a, b) {
        final sa = (a as Map<String, dynamic>)['score'] as num? ?? 0;
        final sb = (b as Map<String, dynamic>)['score'] as num? ?? 0;
        return sb.compareTo(sa);
      });

    for (final raw in sorted) {
      final result = raw as Map<String, dynamic>;
      final score = (result['score'] as num?)?.toDouble() ?? 0.0;
      final recordings = result['recordings'] as List<dynamic>?;
      if (recordings == null || recordings.isEmpty) continue;

      final rec = recordings.first as Map<String, dynamic>;
      final title = rec['title'] as String?;
      if (title == null || title.isEmpty) continue;

      final artists = rec['artists'] as List<dynamic>?;
      final artistName = artists != null && artists.isNotEmpty
          ? (artists.first as Map<String, dynamic>)['name'] as String? ??
                'Unknown Artist'
          : 'Unknown Artist';

      final releaseGroups = rec['releasegroups'] as List<dynamic>?;
      String? album;
      int? year;
      if (releaseGroups != null && releaseGroups.isNotEmpty) {
        final rg = releaseGroups.first as Map<String, dynamic>;
        album = rg['title'] as String?;
        final yearStr = rg['year'];
        year = yearStr is int ? yearStr : int.tryParse('$yearStr');
      }

      return RecognitionResult(
        trackId: trackId,
        title: title,
        artist: artistName,
        album: album,
        year: year,
        confidence: score.clamp(0.0, 1.0),
        externalUrl: 'https://musicbrainz.org/recording/${rec['id']}',
        rawData: result,
      );
    }

    return null;
  }

  /// Release the underlying HTTP client. Call when the API is no longer used.
  void dispose() => _client.close();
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
