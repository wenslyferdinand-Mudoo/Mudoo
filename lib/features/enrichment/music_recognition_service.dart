// cspell:disable
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/logger.dart';
import '../../models/audio_track.dart';
import 'models/track_enrichment.dart';

// ── Isolate function (top-level, no class capture) ───────────

/// Reads the first 512 KB of audio content (after ID3 header for MP3)
/// and returns its SHA-256 hash as a fingerprint string.
/// In production, replace with Chromaprint via platform channel.
/// Reads at most 512 KB from the audio content (after any ID3v2 header)
/// using a [RandomAccessFile] — avoids loading the entire file into memory.
/// Safe to run in a Dart Isolate via [compute()].
String? _computeFingerprint(String filePath) {
  RandomAccessFile? raf;
  try {
    final file = File(filePath);
    if (!file.existsSync()) return null;
    final fileLen = file.lengthSync();
    if (fileLen == 0) return null;

    raf = file.openSync();

    // Detect and skip ID3v2 header for MP3 files
    int offset = 0;
    if (fileLen >= 10) {
      final header = raf.readSync(10);
      if (header[0] == 0x49 && // 'I'
          header[1] == 0x44 && // 'D'
          header[2] == 0x33) { // '3'
        final sz = ((header[6] & 0x7F) << 21) |
            ((header[7] & 0x7F) << 14) |
            ((header[8] & 0x7F) << 7) |
            (header[9] & 0x7F);
        offset = (10 + sz).clamp(0, fileLen);
      }
    }

    raf.setPositionSync(offset);
    final toRead = (512 * 1024).clamp(0, fileLen - offset);
    if (toRead <= 0) return null;
    return sha256.convert(raf.readSync(toRead)).toString();
  } catch (_) {
    return null;
  } finally {
    raf?.closeSync();
  }
}

// ── Service ───────────────────────────────────────────────────

/// ================================================================
/// MUSIC RECOGNITION SERVICE
///
/// Provider fallback chain:
///   Level 1 — ACRCloud    (if access_key / secret configured)
///   Level 3 — MusicBrainz (text search, always available, free)
///
/// Audio fingerprinting runs in a Dart Isolate via compute().
/// ================================================================
class MusicRecognitionService {
  static final MusicRecognitionService _instance =
      MusicRecognitionService._internal();
  factory MusicRecognitionService() => _instance;
  MusicRecognitionService._internal();

  // ACRCloud config — set programmatically or via build config
  String? acrCloudHost;
  String? acrCloudAccessKey;
  String? acrCloudAccessSecret;

  static const _mbBase = 'https://musicbrainz.org/ws/2';
  static const _userAgent = 'Mudoo/1.0 (contact@mudoo.app)';
  static const _fpTimeout = Duration(seconds: 5);
  static const _recTimeout = Duration(seconds: 10);

  // ── Public API ────────────────────────────────────────────

  /// Runs in a background isolate. Returns SHA-256 fingerprint string.
  Future<String?> generateFingerprint(String filePath) async {
    try {
      return await compute(_computeFingerprint, filePath).timeout(_fpTimeout);
    } catch (e) {
      Logger.error('MusicRecognitionService.generateFingerprint: $e');
      return null;
    }
  }

  /// Full recognition pipeline with automatic provider fallback.
  Future<RecognitionResult?> recognize(AudioTrack track) async {
    // Level 1 — ACRCloud
    if (_acrCloudReady) {
      try {
        final r = await _recognizeViaACRCloud(track.path).timeout(
          _recTimeout,
          onTimeout: () => null,
        );
        if (r != null && r.confidence >= 0.70) return r;
      } catch (e) {
        Logger.error('ACRCloud error: $e');
      }
    }

    // Level 3 — MusicBrainz text search
    final title = track.displayTitle;
    if (title.isEmpty || title == track.path.split('/').last) return null;
    try {
      return await _recognizeViaMusicBrainz(
        title: title,
        artist: track.artist,
        durationMs: track.durationMs,
      ).timeout(_recTimeout, onTimeout: () => null);
    } catch (e) {
      Logger.error('MusicBrainz error: $e');
      return null;
    }
  }

  // ── ACRCloud ──────────────────────────────────────────────

  bool get _acrCloudReady =>
      acrCloudHost != null &&
      acrCloudAccessKey != null &&
      acrCloudAccessSecret != null;

  Future<RecognitionResult?> _recognizeViaACRCloud(String filePath) async {
    final file = File(filePath);
    if (!file.existsSync()) return null;

    // Read only the first 500 KB via RandomAccessFile — avoids full-file load
    final sample = await _readSample(file, maxBytes: 500 * 1024);

    final timestamp =
        (DateTime.now().millisecondsSinceEpoch ~/ 1000).toString();
    final stringToSign =
        'POST\n/v1/identify\n$acrCloudAccessKey\naudio\n1\n$timestamp';
    final hmac =
        Hmac(sha1, utf8.encode(acrCloudAccessSecret!));
    final sig = base64.encode(
      hmac.convert(utf8.encode(stringToSign)).bytes,
    );

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://$acrCloudHost/v1/identify'),
    )
      ..fields.addAll({
        'access_key': acrCloudAccessKey!,
        'sample_bytes': sample.length.toString(),
        'timestamp': timestamp,
        'signature': sig,
        'data_type': 'audio',
        'signature_version': '1',
      })
      ..files.add(
        http.MultipartFile.fromBytes(
          'sample',
          sample,
          filename: 'sample.mp3',
        ),
      );

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();
    final json = jsonDecode(body) as Map<String, dynamic>;

    if ((json['status'] as Map<String, dynamic>?)?['code'] != 0) return null;
    final musicList = json['metadata']?['music'] as List<dynamic>?;
    if (musicList == null || musicList.isEmpty) return null;

    final m = musicList.first as Map<String, dynamic>;
    final artists = m['artists'] as List<dynamic>?;
    final album = m['album'] as Map<String, dynamic>?;
    final extIds = m['external_ids'] as Map<String, dynamic>?;
    final score = (m['score'] as num?)?.toDouble() ?? 0.9;

    return RecognitionResult(
      title: m['title'] as String?,
      artist: artists?.isNotEmpty == true
          ? (artists!.first as Map<String, dynamic>)['name'] as String?
          : null,
      album: album?['name'] as String?,
      year: m['release_date'] != null
          ? int.tryParse((m['release_date'] as String).substring(0, 4))
          : null,
      releaseDate: m['release_date'] as String?,
      isrc: extIds?['isrc'] as String?,
      durationMs: (m['duration_ms'] as num?)?.toInt(),
      confidence: score / 100.0,
      source: EnrichmentSource.acrcloud,
    );
  }

  // ── MusicBrainz ───────────────────────────────────────────

  Future<RecognitionResult?> _recognizeViaMusicBrainz({
    required String title,
    required String artist,
    int durationMs = 0,
  }) async {
    final titleQ = Uri.encodeQueryComponent('"$title"');
    final artistQ = artist.isNotEmpty && !_isGenericArtist(artist)
        ? '+AND+artist:${Uri.encodeQueryComponent('"$artist"')}'
        : '';

    String durQ = '';
    if (durationMs > 0) {
      final s = durationMs ~/ 1000;
      durQ = '+AND+dur:[${(s - 5).clamp(0, 999999)}+TO+${s + 5}]';
    }

    final uri = Uri.parse(
      '$_mbBase/recording/?query=recording:$titleQ$artistQ$durQ'
      '&fmt=json&limit=3',
    );
    final resp = await http.get(
      uri,
      headers: {'User-Agent': _userAgent},
    );
    if (resp.statusCode != 200) return null;

    final json = jsonDecode(resp.body) as Map<String, dynamic>;
    final recordings = json['recordings'] as List<dynamic>?;
    if (recordings == null || recordings.isEmpty) return null;

    // Best score first
    recordings.sort((a, b) {
      final aScore = (a as Map<String, dynamic>)['score'] as int? ?? 0;
      final bScore = (b as Map<String, dynamic>)['score'] as int? ?? 0;
      return bScore.compareTo(aScore);
    });

    final rec = recordings.first as Map<String, dynamic>;
    final confidence = ((rec['score'] as int? ?? 0) / 100.0).clamp(0.0, 1.0);
    if (confidence < 0.50) return null;

    final artistCredits = rec['artist-credit'] as List<dynamic>?;
    final releases = rec['releases'] as List<dynamic>?;
    final release = releases?.isNotEmpty == true
        ? releases!.first as Map<String, dynamic>
        : null;
    final releaseId = release?['id'] as String?;

    String? coverUrl;
    if (releaseId != null) {
      coverUrl =
          'https://coverartarchive.org/release/$releaseId/front-250';
    }

    final firstCredit = artistCredits?.isNotEmpty == true
        ? (artistCredits!.first as Map<String, dynamic>)['artist']
            as Map<String, dynamic>?
        : null;
    return RecognitionResult(
      title: rec['title'] as String?,
      artist: firstCredit?['name'] as String?,
      album: release?['title'] as String?,
      year: release?['date'] != null
          ? int.tryParse((release!['date'] as String).substring(0, 4))
          : null,
      releaseDate: release?['date'] as String?,
      durationMs: rec['length'] as int?,
      musicbrainzId: rec['id'] as String?,
      coverUrl: coverUrl,
      confidence: confidence,
      source: EnrichmentSource.musicbrainz,
    );
  }

  /// Reads up to [maxBytes] from the start of [file] without loading the
  /// entire file into memory. Returns a `Uint8List`.
  Future<List<int>> _readSample(File file, {required int maxBytes}) async {
    RandomAccessFile? raf;
    try {
      raf = await file.open();
      final fileLen = await file.length();
      final toRead = fileLen.clamp(0, maxBytes);
      return await raf.read(toRead);
    } finally {
      await raf?.close();
    }
  }

  bool _isGenericArtist(String artist) {
    final lower = artist.toLowerCase();
    return lower == 'unknown' ||
        lower == 'unknown artist' ||
        lower == 'artiste inconnu' ||
        lower.isEmpty;
  }
}
