import 'dart:io';
import 'package:crypto/crypto.dart';
import '../../models/audio_track.dart';
import '../logger.dart';

/// Groupe de pistes dupliquées
class DuplicateGroup {
  final List<AudioTrack> tracks;
  final String reason;

  const DuplicateGroup({required this.tracks, required this.reason});

  AudioTrack get keepTrack => tracks.first;
  List<AudioTrack> get removeCandidates => tracks.skip(1).toList();
}

/// Moteur de détection de doublons musicaux
/// Détecte par : hash de fichier, chemin, durée+taille, titre+artiste+durée similaires
class DuplicateDetector {
  static final DuplicateDetector _instance = DuplicateDetector._internal();
  factory DuplicateDetector() => _instance;
  DuplicateDetector._internal();

  /// Analyser une liste de pistes et retourner les groupes de doublons
  Future<List<DuplicateGroup>> detectDuplicates(List<AudioTrack> tracks) async {
    final groups = <DuplicateGroup>[];

    try {
      // 1. Doublons par hash de fichier (très précis, sécurisé)
      final hashGroups = await _groupByFileHash(tracks);
      groups.addAll(hashGroups);

      final alreadyDetected = {
        for (final g in groups)
          for (final t in g.tracks) t.id,
      };

      // 2. Doublons par chemin exact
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

      // 4. Doublons par titre + artiste + durée similaires (fuzzy)
      final metaGroups = _groupByTitleArtistAndDuration(
        tracks.where((t) => !alreadyDetected.contains(t.id)).toList(),
      );
      groups.addAll(metaGroups);

      Logger.info('DuplicateDetector: ${groups.length} groupe(s) trouvé(s)');
    } catch (e) {
      Logger.error('DuplicateDetector error: $e');
    }

    return groups;
  }

  /// Trie une liste de pistes dupliquées pour choisir la meilleure à garder (keepTrack)
  List<AudioTrack> _sortTracks(List<AudioTrack> list) {
    final result = List<AudioTrack>.from(list);
    result.sort((a, b) {
      // 1. Débit (bitrate) décroissant - Meilleure qualité d'abord
      if (a.bitrate != null && b.bitrate != null) {
        final cmp = b.bitrate!.compareTo(a.bitrate!);
        if (cmp != 0) return cmp;
      } else if (a.bitrate != null) {
        return -1;
      } else if (b.bitrate != null) {
        return 1;
      }

      // 2. Taille du fichier décroissante (plus volumineux = souvent meilleure qualité encodée)
      if (a.fileSize != null && b.fileSize != null) {
        final cmp = b.fileSize!.compareTo(a.fileSize!);
        if (cmp != 0) return cmp;
      } else if (a.fileSize != null) {
        return -1;
      } else if (b.fileSize != null) {
        return 1;
      }

      // 3. Durée décroissante (la plus longue est souvent la plus complète)
      final cmp = b.durationMs.compareTo(a.durationMs);
      if (cmp != 0) return cmp;

      // 4. Tri stable par ID
      return a.id.compareTo(b.id);
    });
    return result;
  }

  /// Calcule de manière sécurisée et mémoire-efficace le hash SHA-256 d'un fichier
  Future<String?> _computeFileHash(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      // Lecture par flux pour éviter d'allouer de gros tampons mémoire (OOM Prevention)
      final stream = file.openRead();
      final hash = await sha256.bind(stream).first;
      return hash.toString();
    } catch (e) {
      Logger.error('DuplicateDetector: Échec du calcul de hash pour le fichier $path: $e');
      return null;
    }
  }

  Future<List<DuplicateGroup>> _groupByFileHash(List<AudioTrack> tracks) async {
    final Map<String, List<AudioTrack>> byHash = {};
    for (final t in tracks) {
      final hash = await _computeFileHash(t.path);
      if (hash != null) {
        byHash.putIfAbsent(hash, () => []).add(t);
      }
    }
    return byHash.values
        .where((list) => list.length > 1)
        .map((list) => DuplicateGroup(
              tracks: _sortTracks(list),
              reason: 'Hash identique',
            ))
        .toList();
  }

  List<DuplicateGroup> _groupByExactPath(List<AudioTrack> tracks) {
    final Map<String, List<AudioTrack>> byPath = {};
    for (final t in tracks) {
      final key = t.path.toLowerCase().trim();
      byPath.putIfAbsent(key, () => []).add(t);
    }
    return byPath.values
        .where((list) => list.length > 1)
        .map((list) => DuplicateGroup(
              tracks: _sortTracks(list),
              reason: 'Chemin identique',
            ))
        .toList();
  }

  List<DuplicateGroup> _groupByDurationAndSize(List<AudioTrack> tracks) {
    final Map<String, List<AudioTrack>> byKey = {};
    for (final t in tracks) {
      if (t.fileSize == null || t.durationMs == 0) continue;
      // Regroupement par buckets (durée ±1s et taille de fichier ±10KB)
      final durationBucket = (t.durationMs / 1000).round();
      final sizeBucket = t.fileSize != null ? (t.fileSize! ~/ 10240) : 0;
      final key = '${durationBucket}_$sizeBucket';
      byKey.putIfAbsent(key, () => []).add(t);
    }
    return byKey.values
        .where((list) => list.length > 1)
        .map((list) => DuplicateGroup(
              tracks: _sortTracks(list),
              reason: 'Durée + taille similaires',
            ))
        .toList();
  }

  List<DuplicateGroup> _groupByTitleArtistAndDuration(List<AudioTrack> tracks) {
    final Map<String, List<AudioTrack>> byMeta = {};
    for (final t in tracks) {
      final title = _normalize(t.title);
      final artist = _normalize(t.artist);
      if (title.isEmpty || title == 'unknown') continue;
      final key = '${title}_$artist';
      byMeta.putIfAbsent(key, () => []).add(t);
    }

    final groups = <DuplicateGroup>[];

    for (final candidateList in byMeta.values) {
      if (candidateList.length < 2) continue;

      // Regrouper les candidats par durée proche (±2 secondes)
      final sortedByDuration = List<AudioTrack>.from(candidateList)
        ..sort((a, b) => a.durationMs.compareTo(b.durationMs));

      List<AudioTrack> currentSubgroup = [sortedByDuration.first];

      for (int i = 1; i < sortedByDuration.length; i++) {
        final current = sortedByDuration[i];
        final previous = currentSubgroup.last;

        if ((current.durationMs - previous.durationMs).abs() <= 2000) {
          currentSubgroup.add(current);
        } else {
          if (currentSubgroup.length > 1) {
            groups.add(DuplicateGroup(
              tracks: _sortTracks(currentSubgroup),
              reason: 'Titre + artiste + durée similaires',
            ));
          }
          currentSubgroup = [current];
        }
      }

      if (currentSubgroup.length > 1) {
        groups.add(DuplicateGroup(
          tracks: _sortTracks(currentSubgroup),
          reason: 'Titre + artiste + durée similaires',
        ));
      }
    }

    return groups;
  }

  String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Nombre total de doublons (candidats à la suppression)
  int countDuplicateTracks(List<DuplicateGroup> groups) {
    return groups.fold(0, (sum, g) => sum + g.removeCandidates.length);
  }
}
