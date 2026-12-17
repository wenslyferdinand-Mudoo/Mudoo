import 'media_index.dart';
import '../models/media_track.dart';
import '../../../utils/logger.dart';
import '../../fingerprint/audio_fingerprint.dart';

/// Service to detect duplicate audio tracks in the library.
class DuplicateDetectionService {
  final MediaIndex _mediaIndex;

  DuplicateDetectionService({MediaIndex? mediaIndex})
      : _mediaIndex = mediaIndex ?? MediaIndex.instance;

  /// Find and group duplicate tracks.
  /// Duplicates are identified by:
  /// 1. Exact file hash (already indexed in MediaIndex)
  /// 2. Audio fingerprint match
  /// 3. Metadata similarity + Duration tolerance (±2 seconds)
  Future<List<DuplicateGroup>> findDuplicates() async {
    final allTracks = await _mediaIndex.getAll();
    final groups = <String, DuplicateGroup>{};
    final handledIds = <String>{};

    // 1. Group by file hash (fastest)
    for (final track in allTracks) {
      final hash = track.fileHash;
      if (groups.containsKey(hash)) {
        groups[hash]!.tracks.add(track);
        handledIds.add(track.id);
      } else {
        groups[hash] = DuplicateGroup(
          id: hash,
          tracks: [track],
          reason: DuplicateReason.fileHash,
        );
      }
    }

    // Filter out unique tracks from file hash grouping
    var finalGroups = groups.values.where((g) => g.tracks.length > 1).toList();
    for (final g in finalGroups) {
      for (final t in g.tracks) {
        handledIds.add(t.id);
      }
    }

    // Remaining tracks for deeper analysis
    final remainingTracks = allTracks.where((t) => !handledIds.contains(t.id)).toList();

    // 2. Identify duplicates by Fingerprint
    // We use a simple clustering for fingerprints
    for (int i = 0; i < remainingTracks.length; i++) {
      final t1 = remainingTracks[i];
      if (handledIds.contains(t1.id)) continue;
      if (t1.fingerprint == null) continue;

      final currentGroup = [t1];

      for (int j = i + 1; j < remainingTracks.length; j++) {
        final t2 = remainingTracks[j];
        if (handledIds.contains(t2.id)) continue;
        if (t2.fingerprint == null) continue;

        final score = FingerprintEngine.compare(t1.fingerprint!, t2.fingerprint!);
        if (score > 0.8) {
          currentGroup.add(t2);
          handledIds.add(t2.id);
        }
      }

      if (currentGroup.length > 1) {
        finalGroups.add(DuplicateGroup(
          id: 'fp_${t1.id}',
          tracks: currentGroup,
          reason: DuplicateReason.fingerprint,
        ));
        handledIds.add(t1.id);
      }
    }

    // 3. Identify remaining duplicates by Metadata + Duration
    final metadataTracks = allTracks.where((t) => !handledIds.contains(t.id)).toList();

    for (int i = 0; i < metadataTracks.length; i++) {
      final t1 = metadataTracks[i];
      if (handledIds.contains(t1.id)) continue;

      final currentGroup = [t1];

      for (int j = i + 1; j < metadataTracks.length; j++) {
        final t2 = metadataTracks[j];
        if (handledIds.contains(t2.id)) continue;

        if (_isMetadataDuplicate(t1, t2)) {
          currentGroup.add(t2);
          handledIds.add(t2.id);
        }
      }

      if (currentGroup.length > 1) {
        finalGroups.add(DuplicateGroup(
          id: 'meta_${t1.id}',
          tracks: currentGroup,
          reason: DuplicateReason.metadata,
        ));
        handledIds.add(t1.id);
      }
    }

    Logger.info('DuplicateDetectionService: found ${finalGroups.length} duplicate groups');

    // Priority 2: Persist results
    await _mediaIndex.saveDuplicateGroups(finalGroups);

    return finalGroups;
  }

  /// Load already identified duplicates from the database.
  Future<List<DuplicateGroup>> getStoredDuplicates() async {
    final stored = await _mediaIndex.getStoredDuplicateGroups();
    final List<DuplicateGroup> groups = [];

    for (final row in stored) {
      final id = row['id'] as String;
      final reason = DuplicateReason.values.firstWhere(
        (r) => r.name == row['reason'],
        orElse: () => DuplicateReason.metadata,
      );
      final tracks = await _mediaIndex.getTracksForDuplicateGroup(id);

      groups.add(DuplicateGroup(
        id: id,
        tracks: tracks,
        reason: reason,
      ));
    }

    return groups;
  }

  bool _isMetadataDuplicate(MediaTrack t1, MediaTrack t2) {
    // Duration check (±2 seconds)
    final durationDiff = (t1.durationMs - t2.durationMs).abs();
    if (durationDiff > 2000) return false;

    // Normalize strings for comparison
    final title1 = _normalize(t1.title ?? '');
    final title2 = _normalize(t2.title ?? '');
    final artist1 = _normalize(t1.artist ?? '');
    final artist2 = _normalize(t2.artist ?? '');

    if (title1.isEmpty || title2.isEmpty) return false;

    // Exact title + artist match after normalization
    if (title1 == title2 && artist1 == artist2) return true;

    // Title match + same duration is a very strong signal
    if (title1 == title2 && durationDiff < 500) return true;

    return false;
  }

  String _normalize(String s) {
    return s.toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .trim();
  }
}

enum DuplicateReason {
  fileHash,
  fingerprint,
  metadata,
}

class DuplicateGroup {
  final String id;
  final List<MediaTrack> tracks;
  final DuplicateReason reason;

  DuplicateGroup({
    required this.id,
    required this.tracks,
    required this.reason,
  });

  int get count => tracks.length;
}
