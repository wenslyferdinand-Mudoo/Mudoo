import 'package:flutter/services.dart';

import '../models/audio_track.dart';
import '../core/logger.dart';

/// ============================================
/// MEDIA STORE SCANNER — Index système Android
/// ============================================
/// Interroge `MediaStore.Audio` via le canal natif
/// `com.mudoo.player/mediastore`. L'index système est déjà peuplé
/// par Android (titre, artiste, album, durée réelle), ce qui évite
/// de parser chaque fichier : scan en quelques secondes au lieu
/// de plusieurs minutes.
///
/// Les fichiers non indexés par MediaStore (dossiers `.nomedia`,
/// formats exotiques) restent couverts par le scan filesystem
/// complémentaire dans `MusicScannerService`.
class MediaStoreScannerService {
  static final MediaStoreScannerService _instance =
      MediaStoreScannerService._internal();
  factory MediaStoreScannerService() => _instance;
  MediaStoreScannerService._internal();

  static const _channel = MethodChannel('com.mudoo.player/mediastore');

  /// Retourne les pistes indexées par MediaStore, ou `null` si le
  /// canal est indisponible (non-Android, erreur native) — dans ce
  /// cas le scan filesystem classique prend le relais.
  Future<List<AudioTrack>?> queryAudioTracks() async {
    try {
      final raw = await _channel.invokeListMethod<dynamic>('queryAudio');
      if (raw == null) return null;

      final tracks = <AudioTrack>[];
      for (final item in raw) {
        try {
          final map = Map<String, dynamic>.from(item as Map);
          final path = (map['path'] as String?) ?? '';
          if (path.isEmpty || !AudioTrack.isSupportedFormat(path)) continue;

          var artist = (map['artist'] as String?)?.trim() ?? '';
          // MediaStore utilise "<unknown>" quand le tag est absent
          if (artist.isEmpty || artist == '<unknown>') {
            artist = 'Unknown Artist';
          }
          var album = (map['album'] as String?)?.trim() ?? '';
          if (album.isEmpty || album == '<unknown>') {
            album = 'Unknown Album';
          }
          var title = (map['title'] as String?)?.trim() ?? '';
          if (title.isEmpty) {
            final fileName = path.split('/').last.split('\\').last;
            final dot = fileName.lastIndexOf('.');
            title = dot > 0 ? fileName.substring(0, dot) : fileName;
          }

          final modifiedSec = (map['dateModified'] as num?)?.toInt() ?? 0;
          final trackRaw = (map['trackNumber'] as num?)?.toInt() ?? 0;
          final yearRaw = (map['year'] as num?)?.toInt() ?? 0;

          tracks.add(
            AudioTrack(
              id: AudioTrack.generateId(path),
              path: path,
              title: title,
              artist: artist,
              album: album,
              durationMs: (map['durationMs'] as num?)?.toInt() ?? 0,
              trackNumber: trackRaw > 0 ? trackRaw % 1000 : null,
              year: yearRaw > 0 ? yearRaw : null,
              fileSize: (map['fileSize'] as num?)?.toInt(),
              lastModified: modifiedSec > 0
                  ? DateTime.fromMillisecondsSinceEpoch(modifiedSec * 1000)
                  : null,
            ),
          );
        } catch (_) {}
      }
      return tracks;
    } on MissingPluginException {
      Logger.error('MediaStoreScannerService: canal natif absent');
      return null;
    } catch (e) {
      Logger.error('MediaStoreScannerService.queryAudioTracks: $e');
      return null;
    }
  }
}
