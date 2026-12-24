// cspell:disable
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/database/database_service.dart';
import '../../models/audio_track.dart';

/// Result of a single transactional batch of library-track upserts.
class TrackUpsertResult {
  final int inserted;
  final int updated;

  const TrackUpsertResult({required this.inserted, required this.updated});

  int get processed => inserted + updated;
}

/// Persists scanner metadata into MudooDatabase without replacing track rows.
///
/// The repository is deliberately not wired to either scanner yet. It is an
/// independently testable persistence boundary; scanner integration is gated
/// on the repository and Android SQLite acceptance tests.
class TrackPersistenceRepository {
  final Future<Database> Function() _databaseProvider;
  final Future<String> Function(String path) _fileHasher;

  TrackPersistenceRepository({
    Future<Database> Function()? databaseProvider,
    Future<String> Function(String path)? fileHasher,
  }) : _databaseProvider =
           databaseProvider ?? (() => MudooDatabase().database),
       _fileHasher = fileHasher ?? _sha256File;

  /// Inserts or updates all tracks atomically.
  ///
  /// Existing row IDs and relationships are retained by resolving an
  /// existing row by its unique path before considering the scanner ID.
  /// User-owned counters, favorites, ratings and mood fields are never part
  /// of the scanner update map. When has_user_edits is set, scanner metadata
  /// fields are preserved as well.
  ///
  /// File hashes are SHA-256 over the complete file stream. A missing or
  /// unreadable file aborts preparation before any database write begins.
  Future<TrackUpsertResult> upsertAll(List<AudioTrack> tracks) async {
    if (tracks.isEmpty) {
      return const TrackUpsertResult(inserted: 0, updated: 0);
    }

    final seenPaths = <String>{};
    for (final track in tracks) {
      if (track.id.isEmpty || track.path.isEmpty) {
        throw ArgumentError('Track id and path must not be empty.');
      }
      if (!seenPaths.add(track.path)) {
        throw ArgumentError('Duplicate track path in batch: ${track.path}');
      }
    }

    // Do file I/O and hashing before opening the write transaction.
    final prepared = <_PreparedTrack>[];
    for (final track in tracks) {
      final file = File(track.path);
      if (!await file.exists()) {
        throw FileSystemException('Audio file does not exist', track.path);
      }
      final fileSize = await file.length();
      final fileHash = await _fileHasher(track.path);
      if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(fileHash)) {
        throw StateError('File hasher must return a lowercase SHA-256 digest.');
      }
      prepared.add(
        _PreparedTrack(
          track: track,
          fileSize: fileSize,
          fileHash: fileHash,
          format: _extensionOf(track.path),
        ),
      );
    }

    final db = await _databaseProvider();
    return db.transaction((txn) async {
      var inserted = 0;
      var updated = 0;

      for (final item in prepared) {
        final byPath = await txn.query(
          'tracks',
          columns: ['id', 'path', 'has_user_edits'],
          where: 'path = ?',
          whereArgs: [item.track.path],
          limit: 1,
        );
        final byIncomingId = await txn.query(
          'tracks',
          columns: ['id', 'path'],
          where: 'id = ?',
          whereArgs: [item.track.id],
          limit: 1,
        );

        if (byPath.isNotEmpty) {
          final existing = byPath.single;
          final persistedId = existing['id'] as String;

          if (byIncomingId.isNotEmpty &&
              byIncomingId.single['id'] != persistedId) {
            throw StateError(
              'Incoming track ID is already owned by another file: ${item.track.id}',
            );
          }

          final hasUserEdits = (existing['has_user_edits'] as int? ?? 0) == 1;
          final updates = _updateRow(
            item,
            hasUserEdits: hasUserEdits,
          );
          final currentRows = await txn.query(
            'tracks',
            columns: updates.keys.toList(),
            where: 'id = ?',
            whereArgs: [persistedId],
            limit: 1,
          );
          final current = currentRows.single;
          final changed = <String, Object?>{};
          for (final entry in updates.entries) {
            if (entry.key == 'indexed_at' ||
                current[entry.key] != entry.value) {
              changed[entry.key] = entry.value;
            }
          }

          final hasBusinessChanges = changed.keys.any(
            (key) => key != 'indexed_at' && key != 'index_status',
          );
          if (hasBusinessChanges) {
            changed['date_modified'] = DateTime.now().millisecondsSinceEpoch;
          }

          if (changed.isNotEmpty) {
            await txn.update(
              'tracks',
              changed,
              where: 'id = ?',
              whereArgs: [persistedId],
            );
          }
          updated++;
          continue;
        }

        if (byIncomingId.isNotEmpty) {
          final existingPath = byIncomingId.single['path'] as String;
          throw StateError(
            'Track ID ${item.track.id} is already associated with $existingPath; '
            'refusing to change identity implicitly.',
          );
        }

        await txn.insert('tracks', _insertRow(item));
        inserted++;
      }

      return TrackUpsertResult(inserted: inserted, updated: updated);
    });
  }

  Map<String, Object?> _insertRow(_PreparedTrack item) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return {
      'id': item.track.id,
      'path': item.track.path,
      ..._metadataRow(item),
      'file_size': item.fileSize,
      'file_hash': item.fileHash,
      'date_added': now,
      'date_modified': now,
      'indexed_at': now,
      'index_status': 'indexed',
      'media_type': 'music',
      'has_user_edits': 0,
    };
  }

  Map<String, Object?> _updateRow(
    _PreparedTrack item, {
    required bool hasUserEdits,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return {
      'file_hash': item.fileHash,
      'file_size': item.fileSize,
      'indexed_at': now,
      'index_status': 'indexed',
      if (!hasUserEdits) ..._metadataRow(item),
    };
  }

  Map<String, Object?> _metadataRow(_PreparedTrack item) {
    final track = item.track;
    return {
      'title': track.title,
      'artist': track.artist,
      'album': track.album,
      'album_artist': track.albumArtist,
      'genre': track.genre,
      'composer': track.composer,
      'year': track.year,
      'track_number': track.trackNumber,
      'duration_ms': track.durationMs,
      'bitrate': track.bitrate,
      'sample_rate': track.sampleRate,
      'format': item.format,
      'cover_art_path': track.albumArtPath,
      'has_embedded_art': track.hasEmbeddedArt ? 1 : 0,
    };
  }

  static String? _extensionOf(String path) {
    final separator = path.lastIndexOf('.');
    if (separator < 0 || separator < path.lastIndexOf(Platform.pathSeparator)) {
      return null;
    }
    return path.substring(separator + 1).toLowerCase();
  }

  static Future<String> _sha256File(String path) async {
    final file = File(path);
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }
}

class _PreparedTrack {
  final AudioTrack track;
  final int fileSize;
  final String fileHash;
  final String? format;

  const _PreparedTrack({
    required this.track,
    required this.fileSize,
    required this.fileHash,
    required this.format,
  });
}
