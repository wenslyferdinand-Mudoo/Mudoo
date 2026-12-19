// cspell:disable
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart';
import '../database/database_service.dart';

/// =====================================================
/// LYRICS SERVICE
/// Offline lyrics storage and display
/// Supports both synced (LRC) and static lyrics
/// =====================================================

/// Lyrics line model
class LyricsLine {
  final Duration timestamp;
  final String text;

  LyricsLine({required this.timestamp, required this.text});

  factory LyricsLine.fromLrc(String lrcLine) {
    final match = RegExp(r'\[(\d+):(\d+\.?\d*)\](.*)').firstMatch(lrcLine);
    if (match != null) {
      final minutes = int.parse(match.group(1)!);
      final seconds = double.parse(match.group(2)!);
      final text = match.group(3)!.trim();
      return LyricsLine(
        timestamp: Duration(
          minutes: minutes,
          seconds: seconds.floor(),
          milliseconds: ((seconds - seconds.floor()) * 1000).round(),
        ),
        text: text,
      );
    }
    return LyricsLine(timestamp: Duration.zero, text: lrcLine);
  }
}

/// Lyrics data model
class TrackLyrics {
  final String trackId;
  final String source;
  final bool isSynced;
  final List<LyricsLine>? syncedLines;
  final String? plainText;
  final String? language;
  final DateTime dateFetched;

  TrackLyrics({
    required this.trackId,
    required this.source,
    required this.isSynced,
    this.syncedLines,
    this.plainText,
    this.language,
    required this.dateFetched,
  });

  /// Get lyrics line for current position
  LyricsLine? getLineForPosition(Duration position) {
    if (!isSynced || syncedLines == null) return null;

    for (int i = syncedLines!.length - 1; i >= 0; i--) {
      if (syncedLines![i].timestamp <= position) {
        return syncedLines![i];
      }
    }
    return null;
  }

  /// Get current line index for karaoke highlighting
  int getCurrentLineIndex(Duration position) {
    if (!isSynced || syncedLines == null) return -1;

    for (int i = syncedLines!.length - 1; i >= 0; i--) {
      if (syncedLines![i].timestamp <= position) {
        return i;
      }
    }
    return -1;
  }

  /// Get next line index
  int getNextLineIndex(Duration position) {
    final current = getCurrentLineIndex(position);
    if (current < 0) return 0;
    if (current >= syncedLines!.length - 1) return -1;
    return current + 1;
  }
}

/// =====================================================
/// OFFLINE LYRICS SERVICE
/// =====================================================
class LyricsService {
  static final LyricsService _instance = LyricsService._internal();
  factory LyricsService() => _instance;
  LyricsService._internal();

  final MudooDatabase _database = MudooDatabase.instance;
  static const Duration _cacheTtl = Duration(days: 7);

  // ── Cache mémoire — évite les requêtes SQLite répétées pour le même morceau ──
  final Map<String, TrackLyrics> _memoryCache = {};

  // ── Déduplication — partage la même Future si même morceau déjà en cours ──
  final Map<String, Future<TrackLyrics?>> _pendingFetches = {};

  /// =====================================================
  /// LYRICS STORAGE
  /// =====================================================

  /// Save lyrics for a track
  Future<void> saveLyrics({
    required String trackId,
    required String lyrics,
    bool isSynced = false,
    String source = 'manual',
    String? language,
  }) async {
    _memoryCache.remove(trackId); // invalidate cache on write
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final normalized = _normalizeLyricsPayload(
      lyrics,
      declaredSynced: isSynced,
    );

    await db.insert('lyrics', {
      'track_id': trackId,
      'source': source,
      'is_synced': normalized.isSynced ? 1 : 0,
      'plain_text': normalized.isSynced ? null : normalized.content,
      'synced_data': normalized.isSynced ? normalized.content : null,
      'language': language,
      'date_fetched': now,
      'last_modified': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<TrackLyrics?> getLyricsWithFallback({
    required String trackId,
    required String title,
    required String artist,
    String? embeddedLyrics,
  }) {
    // 1. Cache mémoire instantané
    final mem = _memoryCache[trackId];
    if (mem != null && !_isCacheStale(mem)) return Future.value(mem);

    // 2. Déduplication : réutilise la même Future si déjà en vol
    if (_pendingFetches.containsKey(trackId)) return _pendingFetches[trackId]!;

    // 3. Lance et enregistre la Future
    final future = _fetchAndCache(
      trackId: trackId,
      title: title,
      artist: artist,
      embeddedLyrics: embeddedLyrics,
    ).whenComplete(() => _pendingFetches.remove(trackId));
    _pendingFetches[trackId] = future;
    return future;
  }

  Future<TrackLyrics?> _fetchAndCache({
    required String trackId,
    required String title,
    required String artist,
    String? embeddedLyrics,
  }) async {
    // 1. SQLite (fraîche)
    final cached = await getLyrics(trackId);
    if (cached != null && !_isCacheStale(cached)) return cached;

    // 2. Paroles embarquées dans le fichier audio
    final embedded = embeddedLyrics?.trim() ?? '';
    if (embedded.isNotEmpty) {
      final normalized = _normalizeLyricsPayload(embedded, declaredSynced: false);
      await saveLyrics(
        trackId: trackId,
        lyrics: normalized.content,
        isSynced: normalized.isSynced,
        source: 'embedded',
      );
      return getLyrics(trackId);
    }

    // 3. Providers réseau en parallèle (max 3 s chacun)
    final networkResult = await _fetchFromNetworkParallel(trackId, title, artist);
    if (networkResult != null) return networkResult;

    return cached; // stale cache en dernier recours
  }

  // ───────────────────────────────────────────────────────
  // PROVIDERS RÉSEAU — parallèles, timeout 3 s chacun
  // ───────────────────────────────────────────────────────

  /// Lance les 3 providers en parallèle et retourne le premier résultat non-null.
  Future<TrackLyrics?> _fetchFromNetworkParallel(
    String trackId, String title, String artist,
  ) async {
    final results = await Future.wait([
      _safeProvider(() => _fetchFromLrcLib(trackId, title, artist)),
      _safeProvider(() => _fetchFromGenius(trackId, title, artist)),
      _safeProvider(() => _fetchFromMusixmatch(trackId, title, artist)),
    ]);
    return results.firstWhere((r) => r != null, orElse: () => null);
  }

  /// Wrapper : timeout 3 s + capture toute exception.
  Future<TrackLyrics?> _safeProvider(
    Future<TrackLyrics?> Function() provider,
  ) async {
    try {
      return await provider().timeout(const Duration(seconds: 3));
    } catch (_) {
      return null;
    }
  }

  /// Provider 1 : LRCLib (gratuit, sans clé API)
  Future<TrackLyrics?> _fetchFromLrcLib(
    String trackId, String title, String artist,
  ) async {
    final uri = Uri.https('lrclib.net', '/api/get', {
      'track_name': title,
      'artist_name': artist,
    });
    final response = await http.get(
      uri,
      headers: const {'User-Agent': 'Mudoo/1.0 (music player)'},
    );
    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final synced = (data['syncedLyrics'] as String?)?.trim() ?? '';
    final plain = (data['plainLyrics'] as String?)?.trim() ?? '';
    final content = synced.isNotEmpty ? synced : plain;
    if (content.isEmpty) return null;
    await saveLyrics(
      trackId: trackId,
      lyrics: content,
      isSynced: synced.isNotEmpty,
      source: 'lrclib',
    );
    return getLyrics(trackId);
  }

  /// Provider 2 : Genius (nécessite GENIUS_API_KEY)
  Future<TrackLyrics?> _fetchFromGenius(
    String trackId, String title, String artist,
  ) async {
    // TODO: ajouter une clé Genius via flutter_dotenv ou const String.fromEnvironment
    return null;
  }

  /// Provider 3 : Musixmatch (nécessite MUSIXMATCH_API_KEY)
  Future<TrackLyrics?> _fetchFromMusixmatch(
    String trackId, String title, String artist,
  ) async {
    // TODO: ajouter une clé Musixmatch via flutter_dotenv ou const String.fromEnvironment
    return null;
  }

  /// Get lyrics for a track
  Future<TrackLyrics?> getLyrics(String trackId) async {
    // Cache mémoire en premier
    if (_memoryCache.containsKey(trackId)) return _memoryCache[trackId];

    final db = await _database.database;
    final results = await db.query(
      'lyrics',
      where: 'track_id = ?',
      whereArgs: [trackId],
      limit: 1,
    );

    if (results.isEmpty) return null;

    final data = results.first;
    final isSynced = (data['is_synced'] as int) == 1;

    final lyrics = TrackLyrics(
      trackId: trackId,
      source: data['source'] as String,
      isSynced: isSynced,
      syncedLines: isSynced ? _parseLrc(data['synced_data'] as String) : null,
      plainText: isSynced ? null : data['plain_text'] as String?,
      language: data['language'] as String?,
      dateFetched: DateTime.fromMillisecondsSinceEpoch(
        data['date_fetched'] as int,
      ),
    );
    _memoryCache[trackId] = lyrics;
    return lyrics;
  }

  /// Parse LRC format lyrics
  List<LyricsLine> _parseLrc(String lrcData) {
    final lines = <LyricsLine>[];
    final normalized = _normalizeLrcTimestamps(lrcData);
    for (final rawLine in normalized.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      lines.add(LyricsLine.fromLrc(line));
    }
    lines.removeWhere((line) => line.text.isEmpty);
    lines.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return lines;
  }

  String displayText(TrackLyrics lyrics) {
    if (lyrics.isSynced && lyrics.syncedLines != null) {
      return lyrics.syncedLines!
          .map((line) => line.text.trim())
          .where((line) => line.isNotEmpty)
          .join('\n');
    }
    return lyrics.plainText?.trim() ?? '';
  }

  /// Convert plain text to LRC format with estimated timestamps
  String convertToLrc(String plainText, int durationSeconds) {
    final lines = plainText
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return '';

    final interval = durationSeconds / lines.length;
    final lrcLines = <String>[];

    for (int i = 0; i < lines.length; i++) {
      final seconds = (i * interval).round();
      final minutes = seconds ~/ 60;
      final secs = seconds % 60;
      lrcLines.add(
        '[${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}.00]${lines[i]}',
      );
    }

    return lrcLines.join('\n');
  }

  /// Delete lyrics
  Future<void> deleteLyrics(String trackId) async {
    final db = await _database.database;
    await db.delete('lyrics', where: 'track_id = ?', whereArgs: [trackId]);
  }

  /// Check if track has lyrics
  Future<bool> hasLyrics(String trackId) async {
    final lyrics = await getLyrics(trackId);
    return lyrics != null;
  }

  /// Get all tracks with lyrics
  Future<List<String>> getTracksWithLyrics() async {
    final db = await _database.database;
    final results = await db.query('lyrics', columns: ['track_id']);
    return results.map((r) => r['track_id'] as String).toList();
  }

  bool _isCacheStale(TrackLyrics lyrics) {
    final age = DateTime.now().difference(lyrics.dateFetched);
    return age > _cacheTtl;
  }

  _NormalizedLyrics _normalizeLyricsPayload(
    String rawLyrics, {
    required bool declaredSynced,
  }) {
    final cleaned = rawLyrics.replaceAll('\r\n', '\n').trim();
    if (cleaned.isEmpty) {
      return const _NormalizedLyrics(content: '', isSynced: false);
    }

    final shouldTreatAsSynced =
        declaredSynced || _containsTimestampTags(cleaned);
    if (!shouldTreatAsSynced) {
      return _NormalizedLyrics(content: cleaned, isSynced: false);
    }

    final normalized = _normalizeLrcTimestamps(cleaned);
    if (normalized.isEmpty) {
      return _NormalizedLyrics(content: cleaned, isSynced: false);
    }

    return _NormalizedLyrics(content: normalized, isSynced: true);
  }

  bool _containsTimestampTags(String text) {
    return RegExp(r'\[\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?\]').hasMatch(text);
  }

  String _normalizeLrcTimestamps(String lrcData) {
    final normalizedLines = <_NormalizedTimedLine>[];
    final timestampRegex = RegExp(r'\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]');

    for (final raw in lrcData.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final matches = timestampRegex.allMatches(line).toList();
      if (matches.isEmpty) continue;
      final text = line.replaceAll(timestampRegex, '').trim();
      if (text.isEmpty) continue;

      for (final match in matches) {
        final minutes = int.tryParse(match.group(1) ?? '0') ?? 0;
        final seconds = int.tryParse(match.group(2) ?? '0') ?? 0;
        final fraction = match.group(3);
        final milliseconds = _normalizeFractionToMs(fraction);
        final timestampMs = (minutes * 60 + seconds) * 1000 + milliseconds;
        normalizedLines.add(
          _NormalizedTimedLine(timestampMs: timestampMs, text: text),
        );
      }
    }

    normalizedLines.sort((a, b) => a.timestampMs.compareTo(b.timestampMs));
    if (normalizedLines.isEmpty) return '';

    final seen = <String>{};
    final output = <String>[];
    for (final line in normalizedLines) {
      final key = '${line.timestampMs}-${line.text}';
      if (!seen.add(key)) continue;
      output.add('[${_formatLrcTimestamp(line.timestampMs)}]${line.text}');
    }
    return output.join('\n');
  }

  int _normalizeFractionToMs(String? fraction) {
    if (fraction == null || fraction.isEmpty) return 0;
    if (fraction.length == 1) {
      final parsed = int.tryParse(fraction) ?? 0;
      return parsed.clamp(0, 9) * 100;
    }
    if (fraction.length == 2) {
      return (int.tryParse(fraction) ?? 0).clamp(0, 99) * 10;
    }
    return (int.tryParse(fraction.substring(0, 3)) ?? 0).clamp(0, 999);
  }

  String _formatLrcTimestamp(int timestampMs) {
    final minutes = timestampMs ~/ 60000;
    final seconds = (timestampMs % 60000) ~/ 1000;
    final milliseconds = timestampMs % 1000;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}.${milliseconds.toString().padLeft(3, '0')}';
  }
}

class _NormalizedLyrics {
  final String content;
  final bool isSynced;

  const _NormalizedLyrics({required this.content, required this.isSynced});
}

class _NormalizedTimedLine {
  final int timestampMs;
  final String text;

  const _NormalizedTimedLine({required this.timestampMs, required this.text});
}
