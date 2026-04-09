// cspell:disable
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

  final MudooDatabase _database = MudooDatabase();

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
    final db = await _database.database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert('lyrics', {
      'track_id': trackId,
      'source': source,
      'is_synced': isSynced ? 1 : 0,
      'plain_text': isSynced ? null : lyrics,
      'synced_data': isSynced ? lyrics : null,
      'language': language,
      'date_fetched': now,
      'last_modified': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Get lyrics for a track
  Future<TrackLyrics?> getLyrics(String trackId) async {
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

    return TrackLyrics(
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
  }

  /// Parse LRC format lyrics
  List<LyricsLine> _parseLrc(String lrcData) {
    final lines = <LyricsLine>[];
    for (final line in lrcData.split('\n')) {
      if (line.trim().isEmpty) continue;
      lines.add(LyricsLine.fromLrc(line));
    }
    lines.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return lines;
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
}
