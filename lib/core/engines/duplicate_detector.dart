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
/// Détecte par : chemin, durée+taille, titre+artiste similaires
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

      // 2. Doublons par durée + taille de fichier
      final sizeGroups = _groupByDurationAndSize(
        tracks.where((t) => !alreadyDetected.contains(t.id)).toList(),
      );
      groups.addAll(sizeGroups);

      for (final g in sizeGroups) {
        for (final t in g.tracks) {
          alreadyDetected.add(t.id);
        }
      }

      // 3. Doublons par titre + artiste (fuzzy)
      final metaGroups = _groupByTitleAndArtist(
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
      final key = '${title}_$artist';
      byKey.putIfAbsent(key, () => []).add(t);
    }
    return byKey.values
        .where((list) => list.length > 1)
        .map(
          (list) => DuplicateGroup(
            tracks: list,
            reason: 'Titre + artiste identiques',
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
