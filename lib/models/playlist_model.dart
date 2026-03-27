import 'audio_model.dart';

/// Modèle de playlist pour Mudoo
class Playlist {
  final String id;
  final String name;
  final String? description;
  final String? coverUrl;
  final List<Song> songs;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Playlist({
    required this.id,
    required this.name,
    this.description,
    this.coverUrl,
    required this.songs,
    required this.createdAt,
    required this.updatedAt,
  });

  int get songCount => songs.length;
  
  Duration get totalDuration {
    return Duration(
      milliseconds: songs.fold(0, (sum, song) => sum + song.duration),
    );
  }
}
