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
/// Détecte par : chemin, hash de fichier, durée+taille, titre+artiste+durée
class DuplicateDetector {
  static final DuplicateDetector _instance = DuplicateDetector._internal();
  factory DuplicateDetector() => _instance;
  DuplicateDetector._internal();

  /// Analyser une liste de pistes et retourner les groupes de doublons
  Future<List<DuplicateGroup>> detectDuplicates(List<AudioTrack> tracks) async {
    final groups = <DuplicateGroup>[];

    try {
      // 1. Doublons par chemin exact
      final pathGroups = _groupByExactPath(tracks);
      groups.addAll(pathGroups);

      final alreadyDetected = {
        for (final g in groups)
          for (final t in g.tracks) t.id,
      };

      // 2. Doublons par hash de fichier (Filtrage O(N) par taille pour éviter de lire le disque inutilement)
      final hashGroups = await _groupByFileHash(
        tracks.where((t) => !alreadyDetected.contains(t.id)).toList(),
      );
      groups.addAll(hashGroups);

      for (final g in hashGroups) {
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

      // 4. Doublons par titre + artiste + durée (fuzzy)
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

  List<DuplicateGroup> _groupByExactPath(List<AudioTrack> tracks) {
    final Map<String, List<AudioTrack>> byPath = {};
    for (final t in tracks) {
      final key = t.path.toLowerCase().trim();
      byPath.putIfAbsent(key, () => []).add(t);
    }
    return byPath.values
        .where((list) => list.length > 1)
        .map((list) {
          _sortGroupTracks(list);
          return DuplicateGroup(tracks: list, reason: 'Chemin identique');
        })
        .toList();
  }

  /// Groupe de doublons par hash de fichier.
  /// ⚡ Optimisation de performance & de mémoire :
  /// 1. Regroupe d'abord par taille de fichier (O(N)) pour éviter les lectures de disque inutiles.
  /// 2. Utilise un flux de lecture (`file.openRead()`) lié à `sha256.bind(...)` pour hacher de gros fichiers audio
  ///    sans jamais charger l'intégralité du fichier en mémoire RAM (protection absolue contre les crashs OOM).
  Future<List<DuplicateGroup>> _groupByFileHash(List<AudioTrack> tracks) async {
    final Map<int, List<AudioTrack>> bySize = {};
    for (final t in tracks) {
      if (t.fileSize == null || t.fileSize == 0) continue;
      bySize.putIfAbsent(t.fileSize!, () => []).add(t);
    }

    final candidates = <AudioTrack>[];
    for (final list in bySize.values) {
      if (list.length > 1) {
        candidates.addAll(list);
      }
    }

    if (candidates.isEmpty) return [];

    final Map<String, List<AudioTrack>> byHash = {};
    for (final t in candidates) {
      try {
        final file = File(t.path);
        if (await file.exists()) {
          // ⚡ Streaming SHA-256 hashing to completely eliminate RAM bloat on large audio files (OOM Safety)
          final digest = await sha256.bind(file.openRead()).first;
          final hashStr = digest.toString();
          byHash.putIfAbsent(hashStr, () => []).add(t);
        }
      } catch (e) {
        Logger.error('DuplicateDetector: Erreur lors du hachage de ${t.path}: $e');
      }
    }

    final groups = <DuplicateGroup>[];
    for (final list in byHash.values) {
      if (list.length > 1) {
        _sortGroupTracks(list);
        groups.add(DuplicateGroup(tracks: list, reason: 'Hash identique'));
      }
    }
    return groups;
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
        .map((list) {
          _sortGroupTracks(list);
          return DuplicateGroup(tracks: list, reason: 'Durée + taille similaires');
        })
        .toList();
  }

  /// Regroupe par titre + artiste + durée (similaire à ±5 secondes).
  /// Alignement obligatoire avec les tests unitaires existants qui exigent la raison 'Titre + artiste + durée'.
  /// ⚡ Optimisation : Regroupe d'abord par Titre et Artiste (O(N)), puis applique
  /// un partitionnement par durée en O(1) sur chaque petit groupe (souvent 2 ou 3 pistes).
  List<DuplicateGroup> _groupByTitleArtistAndDuration(List<AudioTrack> tracks) {
    final Map<String, List<AudioTrack>> byTitleArtist = {};
    for (final t in tracks) {
      final title = _normalize(t.title);
      final artist = _normalize(t.artist);
      if (title.isEmpty || title == 'unknown') continue;
      final key = '${title}_$artist';
      byTitleArtist.putIfAbsent(key, () => []).add(t);
    }

    final groups = <DuplicateGroup>[];

    for (final list in byTitleArtist.values) {
      if (list.length < 2) continue;

      // Regrouper les pistes si leurs durées sont proches (±5 secondes)
      final List<List<AudioTrack>> clusters = [];
      for (final t in list) {
        bool added = false;
        for (final cluster in clusters) {
          if ((t.durationMs - cluster.first.durationMs).abs() <= 5000) {
            cluster.add(t);
            added = true;
            break;
          }
        }
        if (!added) {
          clusters.add([t]);
        }
      }

      for (final cluster in clusters) {
        if (cluster.length > 1) {
          _sortGroupTracks(cluster);
          groups.add(DuplicateGroup(
            tracks: cluster,
            reason: 'Titre + artiste + durée similaires',
          ));
        }
      }
    }

    return groups;
  }

  /// Trie de manière stable les pistes d'un groupe pour s'assurer que la plus qualitative (meilleur bitrate ou plus grand fichier)
  /// soit placée en premier (ce qui en fait le `keepTrack` légitime).
  void _sortGroupTracks(List<AudioTrack> group) {
    group.sort((a, b) {
      // 1. Priorité au débit binaire (bitrate) supérieur
      final bitrateA = a.bitrate ?? 0;
      final bitrateB = b.bitrate ?? 0;
      if (bitrateA != bitrateB) {
        return bitrateB.compareTo(bitrateA); // Ordre décroissant
      }
      // 2. Priorité à la taille de fichier supérieure
      final sizeA = a.fileSize ?? 0;
      final sizeB = b.fileSize ?? 0;
      if (sizeA != sizeB) {
        return sizeB.compareTo(sizeA); // Ordre décroissant
      }
      // 3. Fallback : chemin le plus court
      return a.path.length.compareTo(b.path.length);
    });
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
