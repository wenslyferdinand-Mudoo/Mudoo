// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import 'audio_track.dart';

/// Types de playlist supportés par Mudoo (aligné sur le schéma SQLite)
enum PlaylistType {
  manual,
  smart,
  favorites,
  recently_played,
  recently_added,
  most_played,
  discover,
}

/// Modèle de playlist pour Mudoo
class Playlist {
  final String id;
  final String name;
  final String? description;
  final String? coverUrl;
  final List<AudioTrack> tracks;
  final PlaylistType type;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int trackCount;
  final int durationMs;

  const Playlist({
    required this.id,
    required this.name,
    this.description,
    this.coverUrl,
    this.tracks = const [],
    this.type = PlaylistType.manual,
    required this.createdAt,
    required this.updatedAt,
    this.trackCount = 0,
    this.durationMs = 0,
  });

  // ── Computed ────────────────────────────────────────────

  bool get isEmpty => trackCount == 0;
  bool get isNotEmpty => trackCount > 0;
  bool get isSystemPlaylist => type != PlaylistType.manual;

  Duration get totalDuration => Duration(milliseconds: durationMs);

  String get formattedTotalDuration {
    final d = totalDuration;
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    if (m > 0) return '${m}m ${s.toString().padLeft(2, '0')}s';
    return '${s}s';
  }

  // ── Track mutations ──────────────────────────────────────

  bool hasTrack(String trackId) => tracks.any((t) => t.id == trackId);

  Playlist addTrack(AudioTrack track) {
    if (hasTrack(track.id)) return this;
    final newTracks = [...tracks, track];
    return copyWith(
      tracks: newTracks,
      trackCount: newTracks.length,
      durationMs: durationMs + track.durationMs,
      updatedAt: DateTime.now(),
    );
  }

  Playlist removeTrack(String trackId) {
    final trackToRemove = tracks.where((t) => t.id == trackId).firstOrNull;
    if (trackToRemove == null) return this;
    final newTracks = tracks.where((t) => t.id != trackId).toList();
    return copyWith(
      tracks: newTracks,
      trackCount: newTracks.length,
      durationMs: durationMs - trackToRemove.durationMs,
      updatedAt: DateTime.now(),
    );
  }

  Playlist reorder(int oldIndex, int newIndex) {
    final list = List<AudioTrack>.from(tracks);
    final track = list.removeAt(oldIndex);
    list.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, track);
    return copyWith(tracks: list, updatedAt: DateTime.now());
  }

  // ── Serialization ────────────────────────────────────────

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'type': type.name,
        'cover_art_path': coverUrl,
        'track_count': trackCount,
        'duration_ms': durationMs,
        'date_created': createdAt.millisecondsSinceEpoch,
        'date_modified': updatedAt.millisecondsSinceEpoch,
      };

  factory Playlist.fromMap(Map<String, dynamic> map) => Playlist(
        id: map['id'] as String? ?? '',
        name: map['name'] as String? ?? '',
        description: map['description'] as String?,
        coverUrl: map['cover_art_path'] as String? ?? map['coverUrl'] as String?,
        type: PlaylistType.values.firstWhere(
          (e) => e.name == map['type'],
          orElse: () => PlaylistType.manual,
        ),
        tracks: (map['tracks'] as List<dynamic>?)
                ?.map((t) => AudioTrack.fromMap(t as Map<String, dynamic>))
                .toList() ??
            [],
        createdAt: map['date_created'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['date_created'] as int)
            : map['createdAt'] != null
                ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int)
                : DateTime.now(),
        updatedAt: map['date_modified'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['date_modified'] as int)
            : map['updatedAt'] != null
                ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int)
                : DateTime.now(),
        trackCount: map['track_count'] as int? ??
            (map['tracks'] as List?)?.length ??
            0,
        durationMs: map['duration_ms'] as int? ?? 0,
      );

  // ── copyWith ─────────────────────────────────────────────

  Playlist copyWith({
    String? id,
    String? name,
    String? description,
    String? coverUrl,
    List<AudioTrack>? tracks,
    PlaylistType? type,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? trackCount,
    int? durationMs,
  }) =>
      Playlist(
        id: id ?? this.id,
        name: name ?? this.name,
        description: description ?? this.description,
        coverUrl: coverUrl ?? this.coverUrl,
        tracks: tracks ?? this.tracks,
        type: type ?? this.type,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        trackCount: trackCount ?? this.trackCount,
        durationMs: durationMs ?? this.durationMs,
      );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Playlist && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'Playlist(id: $id, name: $name, tracks: $trackCount)';
}
