/// Modèle de données pour les entités audio dans Mudoo
/// Contient les classes pour représenter les chansons, albums, artistes, playlists, etc.
library;

/// Représente une chanson/musique dans l'application
class Song {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String albumArt;
  final int duration; // en millisecondes
  final String filePath;
  final String genre;
  final int year;
  final int trackNumber;
  final double rating;
  final int playCount;
  final bool isFavorite;
  final DateTime addedDate;
  final DateTime lastPlayed;
  final List<String> tags;
  final String? lyrics;

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArt,
    required this.duration,
    required this.filePath,
    this.genre = 'Unknown',
    this.year = 0,
    this.trackNumber = 0,
    this.rating = 0.0,
    this.playCount = 0,
    this.isFavorite = false,
    required this.addedDate,
    required this.lastPlayed,
    this.tags = const [],
    this.lyrics,
  });

  /// Créer une instance depuis un JSON
  factory Song.fromJson(Map<String, dynamic> json) {
    return Song(
      id: json['id'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String,
      album: json['album'] as String,
      albumArt: json['albumArt'] as String,
      duration: json['duration'] as int,
      filePath: json['filePath'] as String,
      genre: json['genre'] as String? ?? 'Unknown',
      year: json['year'] as int? ?? 0,
      trackNumber: json['trackNumber'] as int? ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      playCount: json['playCount'] as int? ?? 0,
      isFavorite: json['isFavorite'] as bool? ?? false,
      addedDate: DateTime.parse(json['addedDate'] as String),
      lastPlayed: DateTime.parse(json['lastPlayed'] as String),
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
      lyrics: json['lyrics'] as String?,
    );
  }

  /// Convertir en JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'albumArt': albumArt,
      'duration': duration,
      'filePath': filePath,
      'genre': genre,
      'year': year,
      'trackNumber': trackNumber,
      'rating': rating,
      'playCount': playCount,
      'isFavorite': isFavorite,
      'addedDate': addedDate.toIso8601String(),
      'lastPlayed': lastPlayed.toIso8601String(),
      'tags': tags,
      'lyrics': lyrics,
    };
  }

  /// Créer une copie avec des champs modifiés
  Song copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? albumArt,
    int? duration,
    String? filePath,
    String? genre,
    int? year,
    int? trackNumber,
    double? rating,
    int? playCount,
    bool? isFavorite,
    DateTime? addedDate,
    DateTime? lastPlayed,
    List<String>? tags,
    String? lyrics,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumArt: albumArt ?? this.albumArt,
      duration: duration ?? this.duration,
      filePath: filePath ?? this.filePath,
      genre: genre ?? this.genre,
      year: year ?? this.year,
      trackNumber: trackNumber ?? this.trackNumber,
      rating: rating ?? this.rating,
      playCount: playCount ?? this.playCount,
      isFavorite: isFavorite ?? this.isFavorite,
      addedDate: addedDate ?? this.addedDate,
      lastPlayed: lastPlayed ?? this.lastPlayed,
      tags: tags ?? this.tags,
      lyrics: lyrics ?? this.lyrics,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Song && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Song{id: $id, title: $title, artist: $artist, album: $album}';
  }
}

/// Représente un album musical
class Album {
  final String id;
  final String title;
  final String artist;
  final String albumArt;
  final int year;
  final int totalTracks;
  final int totalDuration; // en millisecondes
  final String genre;
  final double rating;
  final List<Song> songs;
  final DateTime addedDate;

  const Album({
    required this.id,
    required this.title,
    required this.artist,
    required this.albumArt,
    required this.year,
    required this.totalTracks,
    required this.totalDuration,
    this.genre = 'Unknown',
    this.rating = 0.0,
    this.songs = const [],
    required this.addedDate,
  });

  factory Album.fromJson(Map<String, dynamic> json) {
    return Album(
      id: json['id'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String,
      albumArt: json['albumArt'] as String,
      year: json['year'] as int,
      totalTracks: json['totalTracks'] as int,
      totalDuration: json['totalDuration'] as int,
      genre: json['genre'] as String? ?? 'Unknown',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      songs: (json['songs'] as List<dynamic>?)
          ?.map((song) => Song.fromJson(song as Map<String, dynamic>))
          .toList() ?? [],
      addedDate: DateTime.parse(json['addedDate'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'albumArt': albumArt,
      'year': year,
      'totalTracks': totalTracks,
      'totalDuration': totalDuration,
      'genre': genre,
      'rating': rating,
      'songs': songs.map((song) => song.toJson()).toList(),
      'addedDate': addedDate.toIso8601String(),
    };
  }

  Album copyWith({
    String? id,
    String? title,
    String? artist,
    String? albumArt,
    int? year,
    int? totalTracks,
    int? totalDuration,
    String? genre,
    double? rating,
    List<Song>? songs,
    DateTime? addedDate,
  }) {
    return Album(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      albumArt: albumArt ?? this.albumArt,
      year: year ?? this.year,
      totalTracks: totalTracks ?? this.totalTracks,
      totalDuration: totalDuration ?? this.totalDuration,
      genre: genre ?? this.genre,
      rating: rating ?? this.rating,
      songs: songs ?? this.songs,
      addedDate: addedDate ?? this.addedDate,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Album && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Album{id: $id, title: $title, artist: $artist}';
  }
}

/// Représente un artiste
class Artist {
  final String id;
  final String name;
  final String image;
  final String bio;
  final int totalAlbums;
  final int totalSongs;
  final List<String> genres;
  final List<Album> albums;
  final DateTime addedDate;

  const Artist({
    required this.id,
    required this.name,
    required this.image,
    this.bio = '',
    required this.totalAlbums,
    required this.totalSongs,
    this.genres = const [],
    this.albums = const [],
    required this.addedDate,
  });

  factory Artist.fromJson(Map<String, dynamic> json) {
    return Artist(
      id: json['id'] as String,
      name: json['name'] as String,
      image: json['image'] as String,
      bio: json['bio'] as String? ?? '',
      totalAlbums: json['totalAlbums'] as int,
      totalSongs: json['totalSongs'] as int,
      genres: (json['genres'] as List<dynamic>?)?.cast<String>() ?? [],
      albums: (json['albums'] as List<dynamic>?)
          ?.map((album) => Album.fromJson(album as Map<String, dynamic>))
          .toList() ?? [],
      addedDate: DateTime.parse(json['addedDate'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': image,
      'bio': bio,
      'totalAlbums': totalAlbums,
      'totalSongs': totalSongs,
      'genres': genres,
      'albums': albums.map((album) => album.toJson()).toList(),
      'addedDate': addedDate.toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Artist && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Artist{id: $id, name: $name}';
  }
}

/// Représente une playlist
class Playlist {
  final String id;
  final String name;
  final String description;
  final String coverImage;
  final List<Song> songs;
  final int totalSongs;
  final int totalDuration; // en millisecondes
  final bool isPublic;
  final DateTime createdDate;
  final DateTime modifiedDate;
  final String createdBy;

  const Playlist({
    required this.id,
    required this.name,
    this.description = '',
    required this.coverImage,
    this.songs = const [],
    required this.totalSongs,
    required this.totalDuration,
    this.isPublic = false,
    required this.createdDate,
    required this.modifiedDate,
    required this.createdBy,
  });

  factory Playlist.fromJson(Map<String, dynamic> json) {
    return Playlist(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      coverImage: json['coverImage'] as String,
      songs: (json['songs'] as List<dynamic>?)
          ?.map((song) => Song.fromJson(song as Map<String, dynamic>))
          .toList() ?? [],
      totalSongs: json['totalSongs'] as int,
      totalDuration: json['totalDuration'] as int,
      isPublic: json['isPublic'] as bool? ?? false,
      createdDate: DateTime.parse(json['createdDate'] as String),
      modifiedDate: DateTime.parse(json['modifiedDate'] as String),
      createdBy: json['createdBy'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'coverImage': coverImage,
      'songs': songs.map((song) => song.toJson()).toList(),
      'totalSongs': totalSongs,
      'totalDuration': totalDuration,
      'isPublic': isPublic,
      'createdDate': createdDate.toIso8601String(),
      'modifiedDate': modifiedDate.toIso8601String(),
      'createdBy': createdBy,
    };
  }

  Playlist copyWith({
    String? id,
    String? name,
    String? description,
    String? coverImage,
    List<Song>? songs,
    int? totalSongs,
    int? totalDuration,
    bool? isPublic,
    DateTime? createdDate,
    DateTime? modifiedDate,
    String? createdBy,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      coverImage: coverImage ?? this.coverImage,
      songs: songs ?? this.songs,
      totalSongs: totalSongs ?? this.totalSongs,
      totalDuration: totalDuration ?? this.totalDuration,
      isPublic: isPublic ?? this.isPublic,
      createdDate: createdDate ?? this.createdDate,
      modifiedDate: modifiedDate ?? this.modifiedDate,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Playlist && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Playlist{id: $id, name: $name}';
  }
}

/// État de lecture actuel
enum PlaybackState {
  stopped,
  playing,
  paused,
  buffering,
  error,
}

/// Mode de lecture
enum PlaybackMode {
  normal,
  repeatOne,
  repeatAll,
  shuffle,
}

/// Représente l'état actuel du lecteur audio
class PlayerState {
  final Song? currentSong;
  final PlaybackState playbackState;
  final PlaybackMode playbackMode;
  final int currentPosition; // en millisecondes
  final int duration; // en millisecondes
  final double volume;
  final bool isShuffled;
  final List<Song> queue;
  final int queueIndex;
  final bool isLiked;

  const PlayerState({
    this.currentSong,
    this.playbackState = PlaybackState.stopped,
    this.playbackMode = PlaybackMode.normal,
    this.currentPosition = 0,
    this.duration = 0,
    this.volume = 0.7,
    this.isShuffled = false,
    this.queue = const [],
    this.queueIndex = 0,
    this.isLiked = false,
  });

  PlayerState copyWith({
    Song? currentSong,
    PlaybackState? playbackState,
    PlaybackMode? playbackMode,
    int? currentPosition,
    int? duration,
    double? volume,
    bool? isShuffled,
    List<Song>? queue,
    int? queueIndex,
    bool? isLiked,
  }) {
    return PlayerState(
      currentSong: currentSong ?? this.currentSong,
      playbackState: playbackState ?? this.playbackState,
      playbackMode: playbackMode ?? this.playbackMode,
      currentPosition: currentPosition ?? this.currentPosition,
      duration: duration ?? this.duration,
      volume: volume ?? this.volume,
      isShuffled: isShuffled ?? this.isShuffled,
      queue: queue ?? this.queue,
      queueIndex: queueIndex ?? this.queueIndex,
      isLiked: isLiked ?? this.isLiked,
    );
  }

  @override
  String toString() {
    return 'PlayerState{currentSong: $currentSong, playbackState: $playbackState}';
  }
}
