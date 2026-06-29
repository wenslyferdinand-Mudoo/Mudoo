// cspell:disable
import 'dart:async';
import '../database/database_service.dart';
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

class LanguageRepository {
  static LanguageRepository? _instance;
  factory LanguageRepository() => _instance ??= LanguageRepository._();
  LanguageRepository._();

  MudooDatabase? _db;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _db = MudooDatabase();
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
      await _db!.updateTrack(trackId, {
        'language': language,
        'language_confidence': confidence,
      });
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
      final results = await (await _db!.database).query(
        'tracks',
        where: 'language = ?',
        whereArgs: [language],
      );
      return results.map((m) => _mapToAudioTrack(m)).toList();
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
      final results = await (await _db!.database).query(
        'tracks',
        where: 'language IS NULL OR language = ?',
        whereArgs: ['unknown'],
        limit: limit,
      );
      return results.map((m) => _mapToAudioTrack(m)).toList();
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
      final results = await (await _db!.database).query(
        'tracks',
        where: 'language IS NULL OR language = ? OR language_confidence < ?',
        whereArgs: ['unknown', 0.65],
        limit: limit,
      );
      return results.map((m) => _mapToAudioTrack(m)).toList();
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
        final lang = track['language'] as String? ?? 'unknown';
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
        final lang = track['language'] as String?;
        final confidence = track['language_confidence'] as double?;

        if (lang != null && lang != 'unknown') {
          analyzed++;
          if (confidence != null && confidence >= 0.65) {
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
      await _db!.updateTrack(trackId, {
        'language': null,
        'language_confidence': null,
      });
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
      final db = await _db!.database;
      await db.update('tracks', {
        'language': null,
        'language_confidence': 0.0,
      });
      Logger.info('Reset all language data', 'LanguageRepository');
    } catch (e, st) {
      Logger.error('Failed to reset languages', 'LanguageRepository', e, st);
    }
  }

  AudioTrack _mapToAudioTrack(Map<String, dynamic> m) {
    return AudioTrack(
      id: m['id'] as String,
      path: m['path'] as String,
      title: m['title'] as String,
      artist: m['artist'] as String,
      album: m['album'] as String? ?? 'Unknown Album',
      durationMs: m['duration_ms'] as int,
      genre: m['genre'] as String?,
      language: m['language'] as String?,
      languageConfidence: (m['language_confidence'] as num?)?.toDouble(),
    );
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
