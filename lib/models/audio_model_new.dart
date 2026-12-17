// cspell:disable
// ARCHIVED — modèle utilisé uniquement par audio_service_new.dart (archivé)
// Conservé pour historique. Ne pas importer.
// ignore_for_file: unused_element, avoid_equals_and_hash_code_on_mutable_classes

/// Modèle de données pour représenter un fichier audio
/// Compatible avec Flutter null safety et sérialisation JSON
class AudioModel {
  /// Identifiant unique du fichier audio
  final String id;

  /// Titre de la chanson
  final String title;

  /// Nom de l'artiste
  final String artist;

  /// Nom de l'album
  final String? album;

  /// La Langue de la musique
  final String? langue;

  /// Durée en millisecondes
  final int duration;

  /// URL du fichier audio
  final String url;

  /// URL de l'image de couverture
  final String? coverImageUrl;

  /// Genre musical
  final String? genre;

  /// Indique si la chanson est en favori
  final bool isFavorite;

  /// Constructeur principal avec null safety
  const AudioModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.duration,
    required this.url,
    this.album,
    this.langue,
    this.coverImageUrl,
    this.genre,
    this.isFavorite = false,
  });

  /// Constructeur depuis une Map JSON
  factory AudioModel.fromJson(Map<String, dynamic> json) {
    return AudioModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      artist: json['artist'] as String? ?? '',
      album: json['album'] as String?,
      langue: json['langue'] as String?,
      duration: json['duration'] as int? ?? 0,
      url: json['url'] as String? ?? '',
      coverImageUrl: json['coverImageUrl'] as String?,
      genre: json['genre'] as String?,
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }

  /// Convertir en Map JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'langue': langue,
      'duration': duration,
      'url': url,
      'coverImageUrl': coverImageUrl,
      'genre': genre,
      'isFavorite': isFavorite,
    };
  }

  /// Créer une copie avec des champs modifiés
  AudioModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? langue,
    int? duration,
    String? url,
    String? coverImageUrl,
    String? genre,
    bool? isFavorite,
  }) {
    return AudioModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      langue: langue ?? this.langue,
      duration: duration ?? this.duration,
      url: url ?? this.url,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      genre: genre ?? this.genre,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  /// Opérateur d'égalité
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AudioModel &&
        other.id == id &&
        other.title == title &&
        other.artist == artist &&
        other.album == album &&
        other.langue == langue &&
        other.duration == duration &&
        other.url == url &&
        other.coverImageUrl == coverImageUrl &&
        other.genre == genre &&
        other.isFavorite == isFavorite;
  }

  /// Hash code pour les collections
  @override
  int get hashCode {
    return Object.hash(
      id,
      title,
      artist,
      album,
      langue,
      duration,
      url,
      coverImageUrl,
      genre,
      isFavorite,
    );
  }

  /// Représentation textuelle pour le debugging
  @override
  String toString() {
    return 'AudioModel(id: $id, title: $title, artist: $artist, album: $album, '
        'langue: $langue, duration: $duration, url: $url, '
        'coverImageUrl: $coverImageUrl, genre: $genre, isFavorite: $isFavorite)';
  }

  /// Obtenir la durée formatée en MM:SS
  String get formattedDuration {
    final minutes = (duration ~/ 60000).toString().padLeft(2, '0');
    final seconds = ((duration % 60000) ~/ 1000).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Obtenir la durée formatée en HH:MM:SS si nécessaire
  String get formattedDurationWithHours {
    final hours = (duration ~/ 3600000).toString().padLeft(2, '0');
    final minutes = ((duration % 3600000) ~/ 60000).toString().padLeft(2, '0');
    final seconds = ((duration % 60000) ~/ 1000).toString().padLeft(2, '0');

    if (duration >= 3600000) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  /// Vérifier si le modèle est valide
  bool get isValid {
    return id.isNotEmpty &&
        title.isNotEmpty &&
        artist.isNotEmpty &&
        duration > 0 &&
        url.isNotEmpty;
  }

  /// Obtenir le nom d'affichage (titre + artiste)
  String get displayName {
    if (album != null && album!.isNotEmpty) {
      return '$title - $artist ($album)';
    }
    return '$title - $artist';
  }

  /// Obtenir une version simplifiée pour les listes
  Map<String, dynamic> toSimpleJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'duration': duration,
      'coverImageUrl': coverImageUrl,
      'isFavorite': isFavorite,
    };
  }

  /// Constructeur pour créer un modèle depuis une version simplifiée
  factory AudioModel.fromSimpleJson(Map<String, dynamic> json) {
    return AudioModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      artist: json['artist'] as String? ?? '',
      duration: json['duration'] as int? ?? 0,
      url: '', // URL non disponible dans la version simplifiée
      coverImageUrl: json['coverImageUrl'] as String?,
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }

  /// Créer un modèle vide avec valeurs par défaut
  static const AudioModel empty = AudioModel(
    id: '',
    title: '',
    artist: '',
    duration: 0,
    url: '',
  );
}
