// cspell:disable
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../services/database_service.dart';
import '../../models/audio_track.dart';
import '../logger.dart';

/// ============================================================
/// LANGUAGE REPOSITORY — Database Operations for Language Data
/// ============================================================
/// Manages language classification in the database:
/// - Update track language after detection
/// - Query tracks by language
/// - Get language distribution statistics
/// ============================================================


/// Narrow persistence contract used by language classification.
/// This keeps rule-engine tests independent from platform database plugins.
abstract interface class LanguageRepositoryDatabase {
  Future<void> initialize();
  Future<void> updateTrackLanguage(String trackId, String language, double confidence);
  Future<List<AudioTrack>> getTracksByLanguage(String language, {int limit = 100});
  Future<List<AudioTrack>> getTracksWithUnknownLanguage({int limit = 100});
  Future<List<AudioTrack>> getTracksPendingLanguageAnalysis({int limit = 50});
  Future<List<AudioTrack>> getAllTracks({int? limit, int? offset});
  Future<void> updateTrackField(String trackId, String field, dynamic value);
  Future<void> resetAllLanguages();
}

class _DatabaseServiceLanguageAdapter implements LanguageRepositoryDatabase {
  _DatabaseServiceLanguageAdapter(this._service);

  final DatabaseService _service;

  @override
  Future<void> initialize() => _service.initialize();

  @override
  Future<void> updateTrackLanguage(String trackId, String language, double confidence) =>
      _service.updateTrackLanguage(trackId, language, confidence);

  @override
  Future<List<AudioTrack>> getTracksByLanguage(String language, {int limit = 100}) =>
      _service.getTracksByLanguage(language, limit: limit);

  @override
  Future<List<AudioTrack>> getTracksWithUnknownLanguage({int limit = 100}) =>
      _service.getTracksWithUnknownLanguage(limit: limit);

  @override
  Future<List<AudioTrack>> getTracksPendingLanguageAnalysis({int limit = 50}) =>
      _service.getTracksPendingLanguageAnalysis(limit: limit);

  @override
  Future<List<AudioTrack>> getAllTracks({int? limit, int? offset}) =>
      _service.getAllTracks(limit: limit, offset: offset);

  @override
  Future<void> updateTrackField(String trackId, String field, dynamic value) =>
      _service.updateTrackField(trackId, field, value);

  @override
  Future<void> resetAllLanguages() => _service.resetAllLanguages();
}

class LanguageRepository {
  static final LanguageRepository _instance = LanguageRepository._();
  factory LanguageRepository() => _instance;
  LanguageRepository._()
    : _db = _DatabaseServiceLanguageAdapter(DatabaseService());

  @visibleForTesting
  LanguageRepository.forTesting(LanguageRepositoryDatabase database)
    : _db = database;

  final LanguageRepositoryDatabase _db;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    await _db.initialize();
    _initialized = true;
    Logger.info('LanguageRepository initialized', 'LanguageRepository');
  }

  /// Update track with detected language
  Future<void> updateTrackLanguage(
    String trackId, {
    required String language,
    required double confidence,
  }) async {
    if (!_initialized) await initialize();

    try {
      await _db.updateTrackLanguage(trackId, language, confidence);
      Logger.info(
        'Updated language for track $trackId: $language ($confidence)',
        'LanguageRepository',
      );
    } catch (e, st) {
      Logger.error(
        'Failed to update track language',
        'LanguageRepository',
        e,
        st,
      );
    }
  }

  /// Get tracks by language
  Future<List<AudioTrack>> getTracksByLanguage(String language) async {
    if (!_initialized) await initialize();

    try {
      return await _db!.getTracksByLanguage(language);
    } catch (e, st) {
      Logger.error(
        'Failed to get tracks by language',
        'LanguageRepository',
        e,
        st,
      );
      return [];
    }
  }

  /// Get tracks with unknown language (for batch analysis)
  Future<List<AudioTrack>> getTracksWithUnknownLanguage({
    int limit = 100,
  }) async {
    if (!_initialized) await initialize();

    try {
      return await _db!.getTracksWithUnknownLanguage(limit: limit);
    } catch (e, st) {
      Logger.error(
        'Failed to get tracks with unknown language',
        'LanguageRepository',
        e,
        st,
      );
      return [];
    }
  }

  /// Get tracks pending language analysis
  Future<List<AudioTrack>> getPendingLanguageAnalysis({int limit = 50}) async {
    if (!_initialized) await initialize();

    try {
      return await _db!.getTracksPendingLanguageAnalysis(limit: limit);
    } catch (e, st) {
      Logger.error('Failed to get pending tracks', 'LanguageRepository', e, st);
      return [];
    }
  }

  /// Get language distribution across library
  Future<Map<String, int>> getLanguageDistribution() async {
    if (!_initialized) await initialize();

    try {
      final tracks = await _db!.getAllTracks();
      final distribution = <String, int>{};

      for (final track in tracks) {
        final lang = track.language ?? 'unknown';
        distribution[lang] = (distribution[lang] ?? 0) + 1;
      }

      return distribution;
    } catch (e, st) {
      Logger.error(
        'Failed to get language distribution',
        'LanguageRepository',
        e,
        st,
      );
      return {'unknown': 0};
    }
  }

  /// Get statistics for language analysis
  Future<LanguageStats> getLanguageStats() async {
    if (!_initialized) await initialize();

    try {
      final tracks = await _db!.getAllTracks();
      var analyzed = 0;
      var unknown = 0;
      var highConfidence = 0;

      for (final track in tracks) {
        if (track.language != null && track.language != 'unknown') {
          analyzed++;
          if (track.languageConfidence != null &&
              track.languageConfidence! >= 0.65) {
            highConfidence++;
          }
        } else {
          unknown++;
        }
      }

      return LanguageStats(
        totalTracks: tracks.length,
        analyzedTracks: analyzed,
        unknownTracks: unknown,
        highConfidenceTracks: highConfidence,
        analysisProgress: tracks.isEmpty ? 0.0 : analyzed / tracks.length,
      );
    } catch (e, st) {
      Logger.error('Failed to get language stats', 'LanguageRepository', e, st);
      return LanguageStats.empty();
    }
  }

  /// Mark track for re-analysis
  Future<void> markForReanalysis(String trackId) async {
    if (!_initialized) await initialize();

    try {
      await _db!.updateTrackField(trackId, 'language', null);
      await _db!.updateTrackField(trackId, 'languageConfidence', null);
      Logger.info('Marked track $trackId for reanalysis', 'LanguageRepository');
    } catch (e, st) {
      Logger.error(
        'Failed to mark track for reanalysis',
        'LanguageRepository',
        e,
        st,
      );
    }
  }

  /// Reset all language data (use with caution)
  Future<void> resetAllLanguages() async {
    if (!_initialized) await initialize();

    try {
      await _db!.resetAllLanguages();
      Logger.info('Reset all language data', 'LanguageRepository');
    } catch (e, st) {
      Logger.error('Failed to reset languages', 'LanguageRepository', e, st);
    }
  }

  bool get isInitialized => _initialized;
}

/// Language analysis statistics
class LanguageStats {
  final int totalTracks;
  final int analyzedTracks;
  final int unknownTracks;
  final int highConfidenceTracks;
  final double analysisProgress;

  LanguageStats({
    required this.totalTracks,
    required this.analyzedTracks,
    required this.unknownTracks,
    required this.highConfidenceTracks,
    required this.analysisProgress,
  });

  factory LanguageStats.empty() {
    return LanguageStats(
      totalTracks: 0,
      analyzedTracks: 0,
      unknownTracks: 0,
      highConfidenceTracks: 0,
      analysisProgress: 0.0,
    );
  }

  double get analyzedPercentage =>
      totalTracks > 0 ? (analyzedTracks / totalTracks) * 100 : 0.0;
  double get highConfidencePercentage =>
      analyzedTracks > 0 ? (highConfidenceTracks / analyzedTracks) * 100 : 0.0;
}
