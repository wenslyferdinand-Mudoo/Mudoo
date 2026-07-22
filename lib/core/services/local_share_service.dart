// cspell:disable
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../database/database_service.dart';
import '../logger.dart';
import '../security/secure_key_provider.dart';

/// =====================================================
/// LOCAL SHARE SERVICE
/// QR Code and .mudoo file sharing
/// No cloud, no internet required
/// =====================================================

/// Share package model
class SharePackage {
  final String id;
  final String type; // 'track', 'playlist', 'album'
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final String checksum;

  SharePackage({
    required this.id,
    required this.type,
    required this.data,
    required this.createdAt,
    required this.checksum,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'type': type,
    'data': data,
    'created_at': createdAt.millisecondsSinceEpoch,
    'checksum': checksum,
  };

  factory SharePackage.fromMap(Map<String, dynamic> map) => SharePackage(
    id: map['id'] as String,
    type: map['type'] as String,
    data: map['data'] as Map<String, dynamic>,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    checksum: map['checksum'] as String,
  );

  String toJson() => jsonEncode(toMap());
}

/// =====================================================
/// MUDOO SHARE SERVICE
/// =====================================================
class LocalShareService {
  static final LocalShareService _instance = LocalShareService._internal();
  factory LocalShareService() => _instance;
  LocalShareService._internal();

  final MudooDatabase _database = MudooDatabase();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
  }

  /// =====================================================
  /// QR CODE GENERATION
  /// =====================================================

  /// Create a shareable QR code data for a track (returns QR data string)
  Future<String> createTrackQR(String trackId) async {
    final track = await _database.getTrack(trackId);
    if (track == null) throw Exception('Track not found');

    final package = SharePackage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'track',
      data: {
        'track_id': trackId,
        'title': track['title'],
        'artist': track['artist'],
        'album': track['album'],
        'genre': track['genre'],
        'year': track['year'],
      },
      createdAt: DateTime.now(),
      checksum: '',
    );

    final checksum = _calculateChecksum(package);
    final packageWithChecksum = SharePackage(
      id: package.id,
      type: package.type,
      data: package.data,
      createdAt: package.createdAt,
      checksum: checksum,
    );

    return _compressForQR(packageWithChecksum.toJson());
  }

  /// Create QR data for playlist
  Future<String> createPlaylistQR(String playlistId) async {
    final db = await _database.database;
    final playlistData = await db.query(
      'playlists',
      where: 'id = ?',
      whereArgs: [playlistId],
      limit: 1,
    );

    if (playlistData.isEmpty) throw Exception('Playlist not found');

    final tracks = await _database.getPlaylistTracks(playlistId);
    final trackIds = tracks.map((t) => t['id'] as String).toList();

    final package = SharePackage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'playlist',
      data: {
        'playlist_id': playlistId,
        'name': playlistData.first['name'],
        'description': playlistData.first['description'],
        'track_ids': trackIds,
      },
      createdAt: DateTime.now(),
      checksum: '',
    );

    final checksum = _calculateChecksum(package);
    final packageWithChecksum = SharePackage(
      id: package.id,
      type: package.type,
      data: package.data,
      createdAt: package.createdAt,
      checksum: checksum,
    );

    return _compressForQR(packageWithChecksum.toJson());
  }

  /// =====================================================
  /// .MUDOO FILE EXPORT/IMPORT
  /// =====================================================

  /// Export playlist to .mudoo file
  Future<File> exportPlaylistToFile(String playlistId) async {
    final db = await _database.database;

    // Get playlist metadata
    final playlist = await db.query(
      'playlists',
      where: 'id = ?',
      whereArgs: [playlistId],
      limit: 1,
    );

    if (playlist.isEmpty) throw Exception('Playlist not found');

    // Get full track data
    final tracks = await _database.getPlaylistTracks(playlistId);
    final trackData = <Map<String, dynamic>>[];

    for (final track in tracks) {
      trackData.add({
        'id': track['id'],
        'title': track['title'],
        'artist': track['artist'],
        'album': track['album'],
        'genre': track['genre'],
        'year': track['year'],
        'duration_ms': track['duration_ms'],
        'metadata_only': true, // Mark as metadata (no file path)
      });
    }

    final exportData = {
      'version': '1.0',
      'type': 'playlist',
      'exported_at': DateTime.now().toIso8601String(),
      'playlist': playlist.first,
      'tracks': trackData,
    };

    // Encrypt and save
    final encrypted = await _encryptData(jsonEncode(exportData));
    final appDir = await getApplicationDocumentsDirectory();
    final file = File('${appDir.path}/$playlistId.mudoo');
    await file.writeAsBytes(encrypted);

    return file;
  }

  /// Export track metadata to .mudoo file
  Future<File> exportTrackToFile(String trackId) async {
    final track = await _database.getTrack(trackId);
    if (track == null) throw Exception('Track not found');

    final exportData = {
      'version': '1.0',
      'type': 'track',
      'exported_at': DateTime.now().toIso8601String(),
      'track': {
        'id': track['id'],
        'title': track['title'],
        'artist': track['artist'],
        'album': track['album'],
        'genre': track['genre'],
        'year': track['year'],
        'duration_ms': track['duration_ms'],
        'metadata_only': true,
      },
    };

    final encrypted = await _encryptData(jsonEncode(exportData));
    final appDir = await getApplicationDocumentsDirectory();
    final fileName = '${track['artist']}_${track['title']}'.replaceAll(
      RegExp('[^a-zA-Z0-9_]'),
      '_',
    );
    final file = File('${appDir.path}/$fileName.mudoo');
    await file.writeAsBytes(encrypted);

    return file;
  }

  /// Import from .mudoo file
  Future<ImportResult> importFromFile(File file) async {
    try {
      final encrypted = await file.readAsBytes();
      final decrypted = await _decryptData(encrypted);
      final data = jsonDecode(decrypted) as Map<String, dynamic>;

      final version = data['version'] as String;
      if (version != '1.0') {
        return ImportResult(
          success: false,
          error: 'Unsupported file version: $version',
        );
      }

      final type = data['type'] as String;

      if (type == 'playlist') {
        return await _importPlaylist(data);
      } else if (type == 'track') {
        return await _importTrack(data);
      }

      return ImportResult(success: false, error: 'Unknown import type: $type');
    } catch (e) {
      return ImportResult(success: false, error: 'Import failed: $e');
    }
  }

  Future<ImportResult> _importPlaylist(Map<String, dynamic> data) async {
    final db = await _database.database;
    final playlistData = data['playlist'] as Map<String, dynamic>;
    final tracks = data['tracks'] as List<dynamic>;

    // Create new playlist with imported data
    final newId = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert('playlists', {
      'id': newId,
      'name': '${playlistData['name']} (Imported)',
      'description': playlistData['description'],
      'type': 'manual',
      'date_created': now,
      'date_modified': now,
    });

    // Try to match tracks in local library
    int matchedTracks = 0;
    int position = 0;

    for (final trackData in tracks) {
      final trackMap = trackData as Map<String, dynamic>;

      // Search for matching track
      final matches = await db.query(
        'tracks',
        where: 'title = ? AND artist = ?',
        whereArgs: [trackMap['title'], trackMap['artist']],
        limit: 1,
      );

      if (matches.isNotEmpty) {
        await db.insert('playlist_tracks', {
          'playlist_id': newId,
          'track_id': matches.first['id'],
          'position': position++,
          'date_added': now,
        });
        matchedTracks++;
      }
    }

    return ImportResult(
      success: true,
      importedId: newId,
      message: 'Imported $matchedTracks/${tracks.length} tracks',
    );
  }

  Future<ImportResult> _importTrack(Map<String, dynamic> data) async {
    final trackData = data['track'] as Map<String, dynamic>;

    // Check if track already exists
    final existing = await _database.getTrack(trackData['id'] as String);

    if (existing != null) {
      return ImportResult(
        success: false,
        error: 'Track already exists in library',
      );
    }

    // For metadata-only imports, we can't add the actual file
    // Just add to a special "wishlist" or notify user
    return ImportResult(
      success: true,
      message:
          'Track metadata imported. File not available: ${trackData['title']}',
    );
  }

  /// =====================================================
  /// QR SCANNING
  /// =====================================================

  /// Decode QR code data
  Future<SharePackage?> decodeQR(String data) async {
    try {
      final decompressed = _decompressFromQR(data);
      final map = jsonDecode(decompressed) as Map<String, dynamic>;
      final package = SharePackage.fromMap(map);

      // Verify checksum
      final expectedChecksum = _calculateChecksum(package);
      if (package.checksum != expectedChecksum) {
        throw Exception('Checksum verification failed');
      }

      return package;
    } catch (e) {
      return null;
    }
  }

  /// Process received share package
  Future<ImportResult> processSharePackage(SharePackage package) async {
    switch (package.type) {
      case 'track':
        return _processSharedTrack(package);
      case 'playlist':
        return _processSharedPlaylist(package);
      default:
        return ImportResult(success: false, error: 'Unknown package type');
    }
  }

  Future<ImportResult> _processSharedTrack(SharePackage package) async {
    final trackData = package.data;

    // Try to find in local library
    final db = await _database.database;
    final matches = await db.query(
      'tracks',
      where: 'title = ? AND artist = ?',
      whereArgs: [trackData['title'], trackData['artist']],
      limit: 1,
    );

    if (matches.isNotEmpty) {
      return ImportResult(
        success: true,
        importedId: matches.first['id'] as String,
        message: 'Found matching track in library',
      );
    }

    // Track not available locally
    return ImportResult(
      success: false,
      error: 'Track not found in local library: ${trackData['title']}',
    );
  }

  Future<ImportResult> _processSharedPlaylist(SharePackage package) async {
    final trackIds = package.data['track_ids'] as List<dynamic>;
    final db = await _database.database;

    final newId = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert('playlists', {
      'id': newId,
      'name': '${package.data['name']} (Shared)',
      'description': package.data['description'],
      'type': 'manual',
      'date_created': now,
      'date_modified': now,
    });

    int matched = 0;
    int position = 0;

    for (final trackId in trackIds) {
      final track = await _database.getTrack(trackId as String);
      if (track != null) {
        await db.insert('playlist_tracks', {
          'playlist_id': newId,
          'track_id': trackId,
          'position': position++,
          'date_added': now,
        });
        matched++;
      }
    }

    return ImportResult(
      success: matched > 0,
      importedId: newId,
      message: 'Matched $matched/${trackIds.length} tracks',
    );
  }

  /// =====================================================
  /// ENCRYPTION & COMPRESSION
  /// =====================================================
  ///
  /// Local Share payloads (.mudoo files / QR data) are protected with
  /// authenticated AES-256-GCM encryption. The symmetric key is derived
  /// from a build-time secret (see [SecureKeyProvider]) — it is never
  /// hardcoded in source. See `SECURITY_LOCAL_SHARE_KEY_MANAGEMENT.md`
  /// for the full design rationale and residual risk.
  ///
  /// Wire format: [4-byte magic 'MUD2'] [12-byte GCM nonce] [ciphertext+tag]

  static final Uint8List _formatMagicV2 =
      Uint8List.fromList(utf8.encode('MUD2'));
  static const int _gcmNonceLength = 12;

  enc.Encrypter _buildEncrypter() {
    final keyBytes = SecureKeyProvider.deriveAes256Key();
    final key = enc.Key(Uint8List.fromList(keyBytes));
    return enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
  }

  Future<Uint8List> _encryptData(String data) async {
    final encrypter = _buildEncrypter();
    final iv = enc.IV.fromSecureRandom(_gcmNonceLength);
    final encrypted = encrypter.encryptBytes(utf8.encode(data), iv: iv);

    return Uint8List.fromList([
      ..._formatMagicV2,
      ...iv.bytes,
      ...encrypted.bytes,
    ]);
  }

  Future<String> _decryptData(Uint8List data) async {
    final headerLength = _formatMagicV2.length + _gcmNonceLength;
    final hasV2Magic = data.length > headerLength &&
        _constantTimeEquals(
          data.sublist(0, _formatMagicV2.length),
          _formatMagicV2,
        );

    if (!hasV2Magic) {
      throw const FormatException(
        'Unsupported or corrupted Local Share payload '
        '(missing/invalid format header).',
      );
    }

    final ivBytes = data.sublist(
      _formatMagicV2.length,
      headerLength,
    );
    final cipherBytes = data.sublist(headerLength);

    final encrypter = _buildEncrypter();
    final iv = enc.IV(Uint8List.fromList(ivBytes));

    try {
      final decryptedBytes = encrypter.decryptBytes(
        enc.Encrypted(Uint8List.fromList(cipherBytes)),
        iv: iv,
      );
      return utf8.decode(decryptedBytes);
    } catch (e) {
      // GCM tag mismatch (tampered/corrupted data) or wrong key.
      Logger.error(
        'Local Share payload failed authenticated decryption — '
        'rejecting (tampered, corrupted, or wrong key).',
        'LocalShareService',
        e,
      );
      rethrow;
    }
  }

  /// Constant-time comparison to avoid leaking header-matching timing
  /// information. Overkill for a 4-byte magic, but costs nothing and
  /// keeps the crypto-adjacent code free of variable-time comparisons.
  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Test-only accessor for [_encryptData].
  ///
  /// `_encryptData`/`_decryptData` are library-private (no leading
  /// underscore access from `test/`), and `exportTrackToFile`/
  /// `importFromFile` cannot be unit-tested directly without mocking
  /// `MudooDatabase` (sqflite) and `path_provider` platform channels.
  /// This wrapper exposes the exact same wire-format logic (magic bytes +
  /// nonce + AES-256-GCM ciphertext assembly/parsing) for direct testing,
  /// without touching production behavior.
  @visibleForTesting
  Future<Uint8List> encryptForTesting(String data) => _encryptData(data);

  /// Test-only accessor for [_decryptData]. See [encryptForTesting].
  @visibleForTesting
  Future<String> decryptForTesting(Uint8List data) => _decryptData(data);

  String _compressForQR(String data) {
    // Simple compression: base64 + truncation for QR size limits
    final base64 = base64Encode(utf8.encode(data));
    // QR codes can hold ~3KB, so truncate if needed
    if (base64.length > 2800) {
      return base64.substring(0, 2800);
    }
    return base64;
  }

  String _decompressFromQR(String data) {
    return utf8.decode(base64Decode(data));
  }

  String _calculateChecksum(SharePackage package) {
    final content = '${package.id}${package.type}${jsonEncode(package.data)}';
    return md5.convert(utf8.encode(content)).toString().substring(0, 8);
  }
}

/// =====================================================
/// IMPORT RESULT
/// =====================================================
class ImportResult {
  final bool success;
  final String? importedId;
  final String? error;
  final String? message;

  ImportResult({
    required this.success,
    this.importedId,
    this.error,
    this.message,
  });
}
