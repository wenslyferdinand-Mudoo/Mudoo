// cspell:disable
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes
import 'audio_track.dart';

/// Music classification system for Mudoo Music Player
/// Categorizes music by genre and language
///
/// Supports:
/// - Genre classification (Kompa, Zouk, Worship, Gospel, Rap, R&B, Techno, Others)
/// - Language detection (English, French, Creole, Spanish, Others)
/// - Automatic categorization based on metadata
/// - Manual classification support
class MusicClassification {
  // ========== GENRE CLASSIFICATION ==========

  /// Supported music genres
  static const List<MusicGenre> supportedGenres = [
    MusicGenre.kompa,
    MusicGenre.zouk,
    MusicGenre.worship,
    MusicGenre.gospel,
    MusicGenre.rap,
    MusicGenre.rnb,
    MusicGenre.techno,
    MusicGenre.others,
  ];

  /// Supported languages
  static const List<MusicLanguage> supportedLanguages = [
    MusicLanguage.english,
    MusicLanguage.french,
    MusicLanguage.creole,
    MusicLanguage.spanish,
    MusicLanguage.others,
  ];

  /// Classify a music track by genre and language
  static MusicCategory classifyTrack(AudioTrack track) {
    final genre = _classifyGenre(track);
    final language = _classifyLanguage(track);

    return MusicCategory(
      genre: genre,
      language: language,
      confidence: _calculateConfidence(track, genre, language),
      source: ClassificationSource.automatic,
    );
  }

  /// Manual classification override
  static MusicCategory manualClassification(
    AudioTrack track, {
    MusicGenre? genre,
    MusicLanguage? language,
  }) {
    return MusicCategory(
      genre: genre ?? _classifyGenre(track),
      language: language ?? _classifyLanguage(track),
      confidence: 1.0, // Manual classification has full confidence
      source: ClassificationSource.manual,
    );
  }

  /// Classify music genre based on metadata
  static MusicGenre _classifyGenre(AudioTrack track) {
    final genre = track.genre?.toLowerCase() ?? '';
    final artist = track.artist.toLowerCase();
    final title = track.title.toLowerCase();
    final album = track.album.toLowerCase();

    // Kompa detection
    if (_containsKompaKeywords(genre, artist, title, album)) {
      return MusicGenre.kompa;
    }

    // Zouk detection
    if (_containsZoukKeywords(genre, artist, title, album)) {
      return MusicGenre.zouk;
    }

    // Worship/Gospel detection
    if (_containsWorshipKeywords(genre, artist, title, album)) {
      return MusicGenre.worship;
    }
    if (_containsGospelKeywords(genre, artist, title, album)) {
      return MusicGenre.gospel;
    }

    // Rap detection
    if (_containsRapKeywords(genre, artist, title, album)) {
      return MusicGenre.rap;
    }

    // R&B detection
    if (_containsRnbKeywords(genre, artist, title, album)) {
      return MusicGenre.rnb;
    }

    // Techno detection
    if (_containsTechnoKeywords(genre, artist, title, album)) {
      return MusicGenre.techno;
    }

    return MusicGenre.others;
  }

  /// Classify language based on metadata
  static MusicLanguage _classifyLanguage(AudioTrack track) {
    final title = track.title.toLowerCase();
    final artist = track.artist.toLowerCase();
    final album = track.album.toLowerCase();
    final comment = track.comment?.toLowerCase() ?? '';

    // French detection
    if (_containsFrenchKeywords(title, artist, album, comment)) {
      return MusicLanguage.french;
    }

    // English detection
    if (_containsEnglishKeywords(title, artist, album, comment)) {
      return MusicLanguage.english;
    }

    // Creole detection
    if (_containsCreoleKeywords(title, artist, album, comment)) {
      return MusicLanguage.creole;
    }

    // Spanish detection
    if (_containsSpanishKeywords(title, artist, album, comment)) {
      return MusicLanguage.spanish;
    }

    return MusicLanguage.others;
  }

  /// Calculate classification confidence
  static double _calculateConfidence(
    AudioTrack track,
    MusicGenre genre,
    MusicLanguage language,
  ) {
    double confidence = 0.0;
    int factors = 0;

    // Genre metadata match
    if (track.genre != null && track.genre!.isNotEmpty) {
      confidence += 0.3;
      factors++;
    }

    // Artist/Album/Title have meaningful content
    if (track.artist.isNotEmpty && track.artist != 'Unknown Artist') {
      confidence += 0.2;
      factors++;
    }

    if (track.title.isNotEmpty && track.title != 'Unknown Title') {
      confidence += 0.2;
      factors++;
    }

    if (track.album.isNotEmpty && track.album != 'Unknown Album') {
      confidence += 0.1;
      factors++;
    }

    // Comment/lyrics provide additional context
    if (track.comment != null && track.comment!.isNotEmpty) {
      confidence += 0.2;
      factors++;
    }

    return factors > 0 ? confidence / factors : 0.0;
  }

  // ========== GENRE DETECTION HELPERS ==========

  static bool _containsKompaKeywords(
    String genre,
    String artist,
    String title,
    String album,
  ) {
    final kompaKeywords = [
      'kompa',
      'compas',
      'kompa direct',
      'nouvelle generation',
      'kompas',
      'haitian',
      'haïti',
      'port-au-prince',
      'caribbean',
    ];

    return _containsAnyKeyword([genre, artist, title, album], kompaKeywords);
  }

  static bool _containsZoukKeywords(
    String genre,
    String artist,
    String title,
    String album,
  ) {
    final zoukKeywords = [
      'zouk',
      'zouk love',
      'kizomba',
      'kizomb',
      'antilles',
      'guadeloupe',
      'martinique',
      'caribbean',
      'french caribbean',
    ];

    return _containsAnyKeyword([genre, artist, title, album], zoukKeywords);
  }

  static bool _containsWorshipKeywords(
    String genre,
    String artist,
    String title,
    String album,
  ) {
    final worshipKeywords = [
      'worship',
      'praise',
      'gospel',
      'christian',
      'church',
      'hymn',
      'praise & worship',
      'contemporary worship',
    ];

    return _containsAnyKeyword([genre, artist, title, album], worshipKeywords);
  }

  static bool _containsGospelKeywords(
    String genre,
    String artist,
    String title,
    String album,
  ) {
    final gospelKeywords = [
      'gospel',
      'choir',
      'spiritual',
      'religious',
      'church music',
      'southern gospel',
      'black gospel',
      'contemporary gospel',
    ];

    return _containsAnyKeyword([genre, artist, title, album], gospelKeywords);
  }

  static bool _containsRapKeywords(
    String genre,
    String artist,
    String title,
    String album,
  ) {
    final rapKeywords = [
      'rap',
      'hip hop',
      'hip-hop',
      'trap',
      'drill',
      'grime',
      'conscious rap',
      'gangsta rap',
      'old school',
    ];

    return _containsAnyKeyword([genre, artist, title, album], rapKeywords);
  }

  static bool _containsRnbKeywords(
    String genre,
    String artist,
    String title,
    String album,
  ) {
    final rnbKeywords = [
      'r&b',
      'rnb',
      'rhythm and blues',
      'soul',
      'neo soul',
      'contemporary r&b',
      'quiet storm',
      'new jack swing',
    ];

    return _containsAnyKeyword([genre, artist, title, album], rnbKeywords);
  }

  static bool _containsTechnoKeywords(
    String genre,
    String artist,
    String title,
    String album,
  ) {
    final technoKeywords = [
      'techno',
      'house',
      'electronic',
      'edm',
      'dance',
      'trance',
      'dubstep',
      'drum & bass',
      'electro',
    ];

    return _containsAnyKeyword([genre, artist, title, album], technoKeywords);
  }

  // ========== LANGUAGE DETECTION HELPERS ==========

  static bool _containsFrenchKeywords(
    String title,
    String artist,
    String album,
    String comment,
  ) {
    final frenchKeywords = [
      'le',
      'la',
      'les',
      'de',
      'des',
      'du',
      'une',
      'un',
      'et',
      'est',
      'dans',
      'pour',
      'avec',
      'sur',
      'par',
      'que',
      'qui',
      'il',
      'elle',
      'nous',
      'vous',
      'ils',
      'elles',
      'mais',
      'ou',
      'où',
      'quand',
      'comment',
      'pourquoi',
      'bien',
      'bon',
      'ma',
      'mon',
      'mes',
      'ta',
      'ton',
      'tes',
      'sa',
      'son',
      'ses',
      'amour',
      'cœur',
      'vie',
      'jour',
      'nuit',
      'temps',
      'monde',
      'rêve',
      'chant',
      'musique',
      'danse',
    ];

    return _containsAnyKeyword([title, artist, album, comment], frenchKeywords);
  }

  static bool _containsEnglishKeywords(
    String title,
    String artist,
    String album,
    String comment,
  ) {
    final englishKeywords = [
      'the',
      'and',
      'or',
      'but',
      'in',
      'on',
      'at',
      'to',
      'for',
      'of',
      'with',
      'by',
      'from',
      'up',
      'about',
      'into',
      'through',
      'during',
      'before',
      'after',
      'above',
      'below',
      'between',
      'among',
      'love',
      'heart',
      'life',
      'day',
      'night',
      'time',
      'world',
      'dream',
      'song',
      'music',
      'dance',
      'baby',
      'girl',
      'boy',
      'man',
      'woman',
      'feel',
    ];

    return _containsAnyKeyword([
      title,
      artist,
      album,
      comment,
    ], englishKeywords);
  }

  static bool _containsCreoleKeywords(
    String title,
    String artist,
    String album,
    String comment,
  ) {
    final creoleKeywords = [
      'mwen',
      'ou',
      'li',
      'nou',
      'zot',
      'yo',
      'sa',
      'ki',
      'kote',
      'kouman',
      'kilè',
      'lè',
      'si',
      'paske',
      'pou',
      'ak',
      'san',
      'sou',
      'nan',
      'dans',
      'lanmou',
      'kè',
      'lavi',
      'lejou',
      'lannwit',
      'tan',
      'monde',
      'rèv',
      'chanté',
      'mizik',
      'danse',
      'bébé',
      'fi',
      'gason',
      'nèg',
      'fam',
      'santi',
      'vle',
      'ka',
      'te',
      'ap',
    ];

    return _containsAnyKeyword([title, artist, album, comment], creoleKeywords);
  }

  static bool _containsSpanishKeywords(
    String title,
    String artist,
    String album,
    String comment,
  ) {
    final spanishKeywords = [
      'el',
      'la',
      'los',
      'las',
      'de',
      'del',
      'y',
      'o',
      'pero',
      'en',
      'con',
      'por',
      'para',
      'sin',
      'sobre',
      'entre',
      'hasta',
      'hacia',
      'desde',
      'durante',
      'antes',
      'después',
      'amor',
      'corazón',
      'vida',
      'día',
      'noche',
      'tiempo',
      'mundo',
      'sueño',
      'canción',
      'música',
      'baile',
      'bebé',
      'niña',
      'niño',
      'hombre',
      'mujer',
      'sentir',
    ];

    return _containsAnyKeyword([
      title,
      artist,
      album,
      comment,
    ], spanishKeywords);
  }

  /// Helper method to check if any keyword exists in the texts
  static bool _containsAnyKeyword(List<String> texts, List<String> keywords) {
    for (final text in texts) {
      if (text.isEmpty) continue;

      for (final keyword in keywords) {
        if (text.contains(keyword)) {
          return true;
        }
      }
    }
    return false;
  }

  /// Get tracks by genre
  static Map<MusicGenre, List<AudioTrack>> groupByGenre(
    List<AudioTrack> tracks,
  ) {
    final Map<MusicGenre, List<AudioTrack>> grouped = {};

    for (final track in tracks) {
      final category = classifyTrack(track);
      grouped.putIfAbsent(category.genre, () => []).add(track);
    }

    return grouped;
  }

  /// Get tracks by language
  static Map<MusicLanguage, List<AudioTrack>> groupByLanguage(
    List<AudioTrack> tracks,
  ) {
    final Map<MusicLanguage, List<AudioTrack>> grouped = {};

    for (final track in tracks) {
      final category = classifyTrack(track);
      grouped.putIfAbsent(category.language, () => []).add(track);
    }

    return grouped;
  }

  /// Get statistics
  static MusicClassificationStats getStatistics(List<AudioTrack> tracks) {
    final Map<MusicGenre, int> genreCounts = {};
    final Map<MusicLanguage, int> languageCounts = {};
    int classifiedCount = 0;

    for (final track in tracks) {
      final category = classifyTrack(track);

      // Count genres
      genreCounts[category.genre] = (genreCounts[category.genre] ?? 0) + 1;

      // Count languages
      languageCounts[category.language] =
          (languageCounts[category.language] ?? 0) + 1;

      // Count classified tracks (confidence > 0.5)
      if (category.confidence > 0.5) {
        classifiedCount++;
      }
    }

    return MusicClassificationStats(
      totalTracks: tracks.length,
      classifiedTracks: classifiedCount,
      genreDistribution: genreCounts,
      languageDistribution: languageCounts,
    );
  }
}

/// Music genre enumeration
enum MusicGenre {
  kompa,
  zouk,
  worship,
  gospel,
  rap,
  rnb,
  techno,
  others;

  String get displayName {
    switch (this) {
      case MusicGenre.kompa:
        return 'Kompa';
      case MusicGenre.zouk:
        return 'Zouk';
      case MusicGenre.worship:
        return 'Worship';
      case MusicGenre.gospel:
        return 'Gospel';
      case MusicGenre.rap:
        return 'Rap';
      case MusicGenre.rnb:
        return 'R&B';
      case MusicGenre.techno:
        return 'Techno';
      case MusicGenre.others:
        return 'Others';
    }
  }

  String get iconPath {
    switch (this) {
      case MusicGenre.kompa:
        return 'assets/icons/genres/kompa.png';
      case MusicGenre.zouk:
        return 'assets/icons/genres/zouk.png';
      case MusicGenre.worship:
        return 'assets/icons/genres/worship.png';
      case MusicGenre.gospel:
        return 'assets/icons/genres/gospel.png';
      case MusicGenre.rap:
        return 'assets/icons/genres/rap.png';
      case MusicGenre.rnb:
        return 'assets/icons/genres/rnb.png';
      case MusicGenre.techno:
        return 'assets/icons/genres/techno.png';
      case MusicGenre.others:
        return 'assets/icons/genres/others.png';
    }
  }
}

/// Music language enumeration
enum MusicLanguage {
  english,
  french,
  creole,
  spanish,
  others;

  String get displayName {
    switch (this) {
      case MusicLanguage.english:
        return 'English';
      case MusicLanguage.french:
        return 'Français';
      case MusicLanguage.creole:
        return 'Créole';
      case MusicLanguage.spanish:
        return 'Español';
      case MusicLanguage.others:
        return 'Others';
    }
  }

  String get flagEmoji {
    switch (this) {
      case MusicLanguage.english:
        return '🇬🇧';
      case MusicLanguage.french:
        return '🇫🇷';
      case MusicLanguage.creole:
        return '🇭🇹';
      case MusicLanguage.spanish:
        return '🇪🇸';
      case MusicLanguage.others:
        return '🌍';
    }
  }
}

/// Classification source enumeration
enum ClassificationSource {
  automatic,
  manual;

  String get displayName {
    switch (this) {
      case ClassificationSource.automatic:
        return 'Automatic';
      case ClassificationSource.manual:
        return 'Manual';
    }
  }
}

/// Music category classification result
class MusicCategory {
  final MusicGenre genre;
  final MusicLanguage language;
  final double confidence; // 0.0 to 1.0
  final ClassificationSource source;
  final DateTime? classifiedAt;

  const MusicCategory({
    required this.genre,
    required this.language,
    required this.confidence,
    required this.source,
    this.classifiedAt,
  });

  MusicCategory copyWith({
    MusicGenre? genre,
    MusicLanguage? language,
    double? confidence,
    ClassificationSource? source,
    DateTime? classifiedAt,
  }) {
    return MusicCategory(
      genre: genre ?? this.genre,
      language: language ?? this.language,
      confidence: confidence ?? this.confidence,
      source: source ?? this.source,
      classifiedAt: classifiedAt ?? this.classifiedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MusicCategory &&
        other.genre == genre &&
        other.language == language &&
        other.confidence == confidence &&
        other.source == source;
  }

  @override
  int get hashCode {
    return genre.hashCode ^
        language.hashCode ^
        confidence.hashCode ^
        source.hashCode;
  }

  @override
  String toString() {
    return 'MusicCategory(genre: $genre, language: $language, confidence: $confidence, source: $source)';
  }
}

/// Music classification statistics
class MusicClassificationStats {
  final int totalTracks;
  final int classifiedTracks;
  final Map<MusicGenre, int> genreDistribution;
  final Map<MusicLanguage, int> languageDistribution;

  const MusicClassificationStats({
    required this.totalTracks,
    required this.classifiedTracks,
    required this.genreDistribution,
    required this.languageDistribution,
  });

  double get classificationRate =>
      totalTracks > 0 ? classifiedTracks / totalTracks : 0.0;

  MusicGenre? get mostPopularGenre {
    if (genreDistribution.isEmpty) return null;

    return genreDistribution.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }

  MusicLanguage? get mostPopularLanguage {
    if (languageDistribution.isEmpty) return null;

    return languageDistribution.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }

  @override
  String toString() {
    return 'MusicClassificationStats(totalTracks: $totalTracks, classifiedTracks: $classifiedTracks, classificationRate: ${(classificationRate * 100).toStringAsFixed(1)}%)';
  }
}
