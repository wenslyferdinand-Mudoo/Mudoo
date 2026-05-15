import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../models/audio_track.dart';
import '../logger.dart';

/// Groupe de pistes dupliquées
class DuplicateGroup {
  final List<AudioTrack> tracks;
  final String reason;

  const DuplicateGroup({required this.tracks, required this.reason});

  AudioTrack get keepTrack {
    final sorted = List<AudioTrack>.from(tracks)
      ..sort((a, b) => _qualityScore(b).compareTo(_qualityScore(a)));
    return sorted.first;
  }

  List<AudioTrack> get removeCandidates =>
      tracks.where((t) => t.id != keepTrack.id).toList();

  int _qualityScore(AudioTrack track) {
    final bitrateScore = track.bitrate ?? 0;
    final sizeScore = (track.fileSize ?? 0) ~/ 1024;
    final durationScore = track.durationMs ~/ 1000;
    return bitrateScore * 10 + sizeScore + durationScore;
  }
}

/// Moteur de détection de doublons musicaux
/// Détecte par : chemin, durée+taille, titre+artiste similaires
class DuplicateDetector {
  static final DuplicateDetector _instance = DuplicateDetector._internal();
  factory DuplicateDetector() => _instance;
  DuplicateDetector._internal();

  /// Analyser une liste de pistes et retourner les groupes de doublons
  Future<List<DuplicateGroup>> detectDuplicates(List<AudioTrack> tracks) async {
    final groups = <DuplicateGroup>[];

    try {
      // 1. Doublons par hash de contenu (priorité absolue)
      final hashGroups = await _groupByContentHash(tracks);
      groups.addAll(hashGroups);

      final alreadyDetected = {
        for (final g in groups)
          for (final t in g.tracks) t.id,
      };

      // 2. Doublons par chemin exact (sécurité)
      final pathGroups = _groupByExactPath(
        tracks.where((t) => !alreadyDetected.contains(t.id)).toList(),
      );
      groups.addAll(pathGroups);

      for (final g in pathGroups) {
        for (final t in g.tracks) {
          alreadyDetected.add(t.id);
        }
      }

      // 3. Doublons par durée + taille de fichier
      final sizeGroups = _groupByDurationAndSize(
        tracks.where((t) => !alreadyDetected.contains(t.id)).toList(),
      );
      groups.addAll(sizeGroups);

      for (final g in sizeGroups) {
        for (final t in g.tracks) {
          alreadyDetected.add(t.id);
        }
      }

      // 4. Doublons par titre + artiste + durée (fallback)
      final metaGroups = _groupByTitleAndArtist(
        tracks.where((t) => !alreadyDetected.contains(t.id)).toList(),
      );
      groups.addAll(metaGroups);

      Logger.info(
        'DuplicateDetector: ${groups.length} groupe(s), ${countDuplicateTracks(groups)} piste(s) en doublon',
      );
    } catch (e) {
      Logger.error('DuplicateDetector error: $e');
    }

    return groups;
  }

  Future<List<DuplicateGroup>> _groupByContentHash(
    List<AudioTrack> tracks,
  ) async {
    final byHash = <String, List<AudioTrack>>{};

    for (final track in tracks) {
      try {
        final file = File(track.path);
        if (!await file.exists()) continue;

        final hash = await _computeFileHash(file);
        if (hash == null || hash.isEmpty) continue;

        byHash.putIfAbsent(hash, () => []).add(track);
      } catch (_) {
        // Ignore unreadable files
      }
    }

    return byHash.values
        .where((list) => list.length > 1)
        .map((list) => DuplicateGroup(tracks: list, reason: 'Hash identique'))
        .toList();
  }

  Future<String?> _computeFileHash(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final digest = sha1.convert(bytes);
      return digest.toString();
    } catch (_) {
      try {
        final stat = await file.stat();
        final fallback =
            '${file.path}:${stat.size}:${stat.modified.millisecondsSinceEpoch}';
        return sha1.convert(utf8.encode(fallback)).toString();
      } catch (_) {
        return null;
      }
    }
  }

  List<DuplicateGroup> _groupByExactPath(List<AudioTrack> tracks) {
    final Map<String, List<AudioTrack>> byPath = {};
    for (final t in tracks) {
      final key = t.path.toLowerCase().trim();
      byPath.putIfAbsent(key, () => []).add(t);
    }
    return byPath.values
        .where((list) => list.length > 1)
        .map((list) => DuplicateGroup(tracks: list, reason: 'Chemin identique'))
        .toList();
  }

  List<DuplicateGroup> _groupByDurationAndSize(List<AudioTrack> tracks) {
    final Map<String, List<AudioTrack>> byKey = {};
    for (final t in tracks) {
      if (t.fileSize == null || t.durationMs == 0) continue;
      // Group if duration within 1s AND file size within 10KB
      final durationBucket = (t.durationMs / 1000).round();
      final sizeBucket = t.fileSize != null ? (t.fileSize! ~/ 10240) : 0;
      final key = '${durationBucket}_$sizeBucket';
      byKey.putIfAbsent(key, () => []).add(t);
    }
    return byKey.values
        .where((list) => list.length > 1)
        .map(
          (list) =>
              DuplicateGroup(tracks: list, reason: 'Durée + taille similaires'),
        )
        .toList();
  }

  List<DuplicateGroup> _groupByTitleAndArtist(List<AudioTrack> tracks) {
    final Map<String, List<AudioTrack>> byKey = {};
    for (final t in tracks) {
      final title = _normalize(t.title);
      final artist = _normalize(t.artist);
      if (title.isEmpty || title == 'unknown') continue;
      final durationBucket = (t.durationMs / 1000).round();
      final key = '${title}_${artist}_$durationBucket';
      byKey.putIfAbsent(key, () => []).add(t);
    }
    return byKey.values
        .where((list) => list.length > 1)
        .map(
          (list) => DuplicateGroup(
            tracks: list,
            reason: 'Titre + artiste + durée similaires',
          ),
        )
        .toList();
  }

  String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Total number of duplicate tracks (candidates for removal)
  int countDuplicateTracks(List<DuplicateGroup> groups) {
    return groups.fold(0, (sum, g) => sum + g.removeCandidates.length);
  }
}
