// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import 'audio_track.dart';

/// Modèle de playlist pour Mudoo
class Playlist {
  final String id;
  final String name;
  final String? description;
  final String? coverUrl;
  final List<AudioTrack> tracks;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isSystemPlaylist;

  const Playlist({
    required this.id,
    required this.name,
    this.description,
    this.coverUrl,
    this.tracks = const [],
    required this.createdAt,
    required this.updatedAt,
    this.isSystemPlaylist = false,
  });

  // ── Computed ────────────────────────────────────────────

  int get trackCount => tracks.length;
  bool get isEmpty => tracks.isEmpty;
  bool get isNotEmpty => tracks.isNotEmpty;

  Duration get totalDuration =>
      Duration(milliseconds: tracks.fold(0, (s, t) => s + t.durationMs));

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
    return copyWith(tracks: [...tracks, track], updatedAt: DateTime.now());
  }

  Playlist removeTrack(String trackId) => copyWith(
    tracks: tracks.where((t) => t.id != trackId).toList(),
    updatedAt: DateTime.now(),
  );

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
    'coverUrl': coverUrl,
    'tracks': tracks.map((t) => t.toMap()).toList(),
    'createdAt': createdAt.millisecondsSinceEpoch,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'isSystemPlaylist': isSystemPlaylist,
  };

  factory Playlist.fromMap(Map<String, dynamic> map) => Playlist(
    id: map['id'] as String? ?? '',
    name: map['name'] as String? ?? '',
    description: map['description'] as String?,
    coverUrl: map['coverUrl'] as String?,
    tracks:
        (map['tracks'] as List<dynamic>?)
            ?.map((t) => AudioTrack.fromMap(t as Map<String, dynamic>))
            .toList() ??
        [],
    createdAt: map['createdAt'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int)
        : DateTime.now(),
    updatedAt: map['updatedAt'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int)
        : DateTime.now(),
    isSystemPlaylist: map['isSystemPlaylist'] as bool? ?? false,
  );

  // ── copyWith ─────────────────────────────────────────────

  Playlist copyWith({
    String? id,
    String? name,
    String? description,
    String? coverUrl,
    List<AudioTrack>? tracks,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isSystemPlaylist,
  }) => Playlist(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    coverUrl: coverUrl ?? this.coverUrl,
    tracks: tracks ?? this.tracks,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isSystemPlaylist: isSystemPlaylist ?? this.isSystemPlaylist,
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
      'Playlist(id: $id, name: $name, tracks: ${tracks.length})';
}
