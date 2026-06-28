// cspell:disable
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'track_service_provider.dart';
import '../features/lyrics/lyrics_repository.dart';
import '../features/playlist/repositories/playlist_repository.dart';
import '../services/media_library_service.dart';
import '../services/music_scanner_service.dart';
import '../models/audio_track.dart';
import '../core/logger.dart';

// ============================================================
// LIBRARY STATE
// ============================================================

class LibraryState {
  final List<AudioTrack> tracks;
  final bool isScanning;
  final int scannedCount;
  final int totalCount;
  final int foundCount;
  final String? scanMessage;
  final String? error;

  const LibraryState({
    this.tracks = const [],
    this.isScanning = false,
    this.scannedCount = 0,
    this.totalCount = 0,
    this.foundCount = 0,
    this.scanMessage,
    this.error,
  });

  bool get isEmpty => tracks.isEmpty;
  int get trackCount => tracks.length;

  LibraryState copyWith({
    List<AudioTrack>? tracks,
    bool? isScanning,
    int? scannedCount,
    int? totalCount,
    int? foundCount,
    String? scanMessage,
    String? error,
    bool clearError = false,
  }) {
    return LibraryState(
      tracks: tracks ?? this.tracks,
      isScanning: isScanning ?? this.isScanning,
      scannedCount: scannedCount ?? this.scannedCount,
      totalCount: totalCount ?? this.totalCount,
      foundCount: foundCount ?? this.foundCount,
      scanMessage: scanMessage ?? this.scanMessage,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// ============================================================
// LIBRARY NOTIFIER
// ============================================================

class LibraryNotifier extends StateNotifier<LibraryState> {
  final MediaLibraryService _library = MediaLibraryService();
  final Ref _ref;
  StreamSubscription<ScanProgress>? _progressSub;

  LibraryNotifier(this._ref) : super(const LibraryState()) {
    _progressSub = _library.scanProgress.listen(_onScanProgress);
  }

  void _onScanProgress(ScanProgress p) {
    state = state.copyWith(
      isScanning: true,
      scannedCount: p.processed,
      totalCount: p.total,
      foundCount: p.found,
      scanMessage: p.message,
    );
  }

  Future<void> loadLibrary() async {
    if (state.isScanning) return;
    try {
      state = state.copyWith(
        isScanning: true,
        scanMessage: 'Chargement...',
        clearError: true,
      );
      final tracks = await _library.getAllSongs();
      state = state.copyWith(
        tracks: tracks.toList(),
        isScanning: false,
        foundCount: 0,
        scanMessage: null,
        clearError: true,
      );
    } catch (e) {
      Logger.error('LibraryNotifier.loadLibrary: $e');
      state = state.copyWith(
        isScanning: false,
        foundCount: 0,
        error: e.toString(),
      );
    }
  }

  Future<void> scanMusic() async {
    if (state.isScanning) return;
    try {
      state = state.copyWith(
        isScanning: true,
        scanMessage: 'Scan en cours...',
        clearError: true,
      );
      final tracks = await _library.getAllSongs(forceRefresh: true);
      state = state.copyWith(
        tracks: tracks.toList(),
        isScanning: false,
        foundCount: 0,
        scanMessage: null,
        clearError: true,
      );
    } catch (e) {
      Logger.error('LibraryNotifier.scanMusic: $e');
      state = state.copyWith(
        isScanning: false,
        foundCount: 0,
        error: e.toString(),
      );
    }
  }

  Future<Map<String, List<dynamic>>> searchLibrary(String query) async {
    if (query.isEmpty) {
      return {
        'tracks': state.tracks,
        'playlists': [],
        'albums': [],
        'artists': [],
        'lyrics': [],
      };
    }

    // Use TrackService instead of direct repository/database access
    final trackService = _ref.read(trackServiceProvider);
    final tracks = await trackService.searchTracks(query);

    // Extract unique albums and artists from tracks results
    final albums = <String, Map<String, dynamic>>{};
    final artists = <String, Map<String, dynamic>>{};

    for (final track in tracks) {
      if (track.album.isNotEmpty) {
        albums.putIfAbsent(
          track.album,
          () => {
            'name': track.album,
            'artist': track.artist,
            'cover_art_path': track.albumArtPath,
          },
        );
      }
      if (track.artist.isNotEmpty) {
        artists.putIfAbsent(
          track.artist,
          () => {
            'name': track.artist,
            'cover_art_path': track.albumArtPath,
          },
        );
      }
    }

    // Search lyrics
    final lyricsRepo = LyricsRepository();
    final lyricTrackIds = await lyricsRepo.searchLyrics(query);
    final lyricTracks = <AudioTrack>[];
    for (final id in lyricTrackIds) {
      final t = await trackService.getTrackById(id);
      if (t != null) lyricTracks.add(t);
    }

    // Search playlists
    final playlistRepo = PlaylistRepository();
    final playlists = await playlistRepo.search(query);

    return {
      'tracks': tracks,
      'playlists': playlists,
      'albums': albums.values.toList(),
      'artists': artists.values.toList(),
      'lyrics': lyricTracks,
    };
  }

  List<AudioTrack> searchTracksSync(String query) {
    if (query.isEmpty) return state.tracks;
    final q = query.toLowerCase();
    return state.tracks
        .where(
          (t) =>
              t.displayTitle.toLowerCase().contains(q) ||
              t.artist.toLowerCase().contains(q) ||
              t.album.toLowerCase().contains(q),
        )
        .toList();
  }

  List<AudioTrack> getByGenre(String genre) {
    return state.tracks
        .where((t) => (t.genre ?? '').toLowerCase() == genre.toLowerCase())
        .toList();
  }

  List<String> get allGenres {
    return state.tracks
        .map((t) => t.genre)
        .where((g) => g != null && g.isNotEmpty)
        .cast<String>()
        .toSet()
        .toList()
      ..sort();
  }

  Map<String, List<AudioTrack>> get byArtist {
    final map = <String, List<AudioTrack>>{};
    for (final t in state.tracks) {
      map.putIfAbsent(t.artist, () => []).add(t);
    }
    return map;
  }

  Map<String, List<AudioTrack>> get byAlbum {
    final map = <String, List<AudioTrack>>{};
    for (final t in state.tracks) {
      map.putIfAbsent(t.album, () => []).add(t);
    }
    return map;
  }

  // ---- LANGUAGE CATEGORIZATION ----

  /// Détecter la langue d'une piste basée sur les métadonnées
  String detectLanguage(AudioTrack track) {
    // 1. Vérifier si la langue est déjà dans les métadonnées
    if (track.language != null && track.language!.isNotEmpty) {
      return _normalizeLanguage(track.language!);
    }

    // 2. Détecter basé sur le genre musical
    final genre = track.genre?.toLowerCase() ?? '';
    if (genre.contains('compas') ||
        genre.contains('zouk') ||
        genre.contains('racine') ||
        genre.contains('rasin') ||
        genre.contains('vodou')) {
      return 'Créole haïtien';
    }
    if (genre.contains('zouk') || genre.contains('gwoka')) {
      return 'Créole antillais';
    }
    if (genre.contains('reggae') || genre.contains('dancehall')) {
      return 'Anglais/Jamaïcain';
    }
    if (genre.contains('salsa') ||
        genre.contains('bachata') ||
        genre.contains('merengue') ||
        genre.contains('reggaeton')) {
      return 'Espagnol';
    }
    if (genre.contains('afrobeat') ||
        genre.contains('highlife') ||
        genre.contains('ndombolo')) {
      return 'Langues africaines';
    }
    if (genre.contains('zumba') || genre.contains('samba')) {
      return 'Portugais/Brésilien';
    }

    // 3. Détecter basé sur l'artiste (patterns communs)
    final artist = track.artist.toLowerCase();
    final title = track.title.toLowerCase();
    final combined = '$artist $title';

    // Mots français communs dans les titres
    final frenchWords = [
      'amour',
      'coeur',
      'vie',
      'moi',
      'toi',
      'nuit',
      'jour',
      'temps',
      'petit',
      'grand',
      'beau',
      'belle',
      'mon',
      'ton',
      'son',
      'fleur',
      'ciel',
      'mer',
      'terre',
      'rue',
      'ville',
      'pays',
      'monde',
      'histoire',
      'chanson',
      'musique',
      'voix',
      'main',
      'tête',
      'yeux',
      'pied',
    ];

    // Mots créoles haïtiens communs
    final creoleWords = [
      'lanmou',
      'kè',
      'mwen',
      'ou',
      'li',
      'nou',
      'yo',
      'zanmi',
      'fanmi',
      'chante',
      'danse',
      'mizik',
      'konsa',
      'toujou',
      'jamè',
      'tout',
      'bon',
      'bel',
      'bèl',
      'gwo',
      'ti',
      'nan',
      'sou',
      'anba',
      'dèyè',
      'devan',
      ' Ayiti',
      'peyi',
      'Ayisyen',
      'kreyol',
      'konpa',
      'zouk',
      'rasin',
    ];

    // Mots anglais communs
    final englishWords = [
      'love',
      'heart',
      'life',
      'you',
      'me',
      'night',
      'day',
      'time',
      'baby',
      'girl',
      'boy',
      'man',
      'woman',
      'song',
      'music',
      'dance',
      'forever',
      'always',
      'never',
      'all',
      'good',
      'bad',
      'happy',
      'sad',
    ];

    // Mots espagnols communs
    final spanishWords = [
      'amor',
      'corazon',
      'vida',
      'noche',
      'dia',
      'tiempo',
      'cancion',
      'musica',
      'bailar',
      'siempre',
      'nunca',
      'todo',
      'bueno',
      'malo',
      'feliz',
      'triste',
      'chica',
      'chico',
      'hombre',
      'mujer',
      'mi',
      'tu',
    ];

    int frenchCount = frenchWords.where((w) => combined.contains(w)).length;
    int creoleCount = creoleWords.where((w) => combined.contains(w)).length;
    int englishCount = englishWords.where((w) => combined.contains(w)).length;
    int spanishCount = spanishWords.where((w) => combined.contains(w)).length;

    // Priorité au créole haïtien si mots créoles présents
    if (creoleCount > 0) return 'Créole haïtien';

    // Comparer les autres langues
    final counts = {
      'Français': frenchCount,
      'Anglais': englishCount,
      'Espagnol': spanishCount,
    };

    final maxLang = counts.entries.reduce((a, b) => a.value > b.value ? a : b);
    if (maxLang.value > 0) {
      return maxLang.key;
    }

    // Défaut: Inconnu ou instrumentale
    return 'Non détecté';
  }

  /// Normaliser le nom de la langue
  String _normalizeLanguage(String lang) {
    final lower = lang.toLowerCase().trim();

    final Map<String, String> languageMap = {
      'fra': 'Français',
      'fre': 'Français',
      'fr': 'Français',
      'french': 'Français',
      'eng': 'Anglais',
      'en': 'Anglais',
      'english': 'Anglais',
      'spa': 'Espagnol',
      'es': 'Espagnol',
      'spanish': 'Espagnol',
      'hat': 'Créole haïtien',
      'ht': 'Créole haïtien',
      'haitian': 'Créole haïtien',
      'creole': 'Créole haïtien',
      'kreyol': 'Créole haïtien',
      'por': 'Portugais',
      'pt': 'Portugais',
      'portuguese': 'Portugais',
      'ger': 'Allemand',
      'deu': 'Allemand',
      'de': 'Allemand',
      'german': 'Allemand',
      'ita': 'Italien',
      'it': 'Italien',
      'italian': 'Italien',
      'rus': 'Russe',
      'ru': 'Russe',
      'russian': 'Russe',
      'ara': 'Arabe',
      'ar': 'Arabe',
      'arabic': 'Arabe',
      'zho': 'Chinois',
      'zh': 'Chinois',
      'chi': 'Chinois',
      'chinese': 'Chinois',
      'jpn': 'Japonais',
      'ja': 'Japonais',
      'japanese': 'Japonais',
      'kor': 'Coréen',
      'ko': 'Coréen',
      'korean': 'Coréen',
      'zul': 'Zoulou',
      'zu': 'Zoulou',
      'swa': 'Swahili',
      'sw': 'Swahili',
      'yor': 'Yoruba',
      'yo': 'Yoruba',
      'wol': 'Wolof',
      'wo': 'Wolof',
      'afr': 'Afrikaans',
      'af': 'Afrikaans',
      'amh': 'Amharique',
      'am': 'Amharique',
      'som': 'Somali',
      'so': 'Somali',
    };

    return languageMap[lower] ?? lang;
  }

  /// Obtenir toutes les langues détectées
  List<String> get allLanguages {
    final languages = state.tracks
        .map((t) => detectLanguage(t))
        .where((l) => l.isNotEmpty && l != 'Non détecté')
        .toSet()
        .toList();
    languages.sort();
    return languages;
  }

  /// Obtenir les pistes par langue
  Map<String, List<AudioTrack>> get byLanguage {
    final map = <String, List<AudioTrack>>{};
    for (final t in state.tracks) {
      final lang = detectLanguage(t);
      if (lang.isNotEmpty) {
        map.putIfAbsent(lang, () => []).add(t);
      }
    }
    return map;
  }

  /// Obtenir les pistes d'une langue spécifique
  List<AudioTrack> getByLanguage(String language) {
    return state.tracks.where((t) => detectLanguage(t) == language).toList();
  }

  // ---- STYLE/MOOD CATEGORIZATION ----

  /// Détecter le style/mood d'une piste
  String detectStyle(AudioTrack track) {
    final genre = track.genre?.toLowerCase() ?? '';
    final title = track.title.toLowerCase();
    final artist = track.artist.toLowerCase();
    final combined = '$genre $title $artist';

    // Mapping styles basés sur genre et mots-clés
    if (combined.contains('gospel') ||
        combined.contains('religious') ||
        combined.contains('chrétien') ||
        combined.contains('christian')) {
      return 'Gospel/Spirituel';
    }

    if (combined.contains('compas') ||
        combined.contains('konpa') ||
        combined.contains('kadans')) {
      return 'Compas/Kadans';
    }

    if (combined.contains('zouk') || combined.contains('love')) {
      return 'Zouk/Romantique';
    }

    if (combined.contains('racine') ||
        combined.contains('rasin') ||
        combined.contains('vodou') ||
        combined.contains('roots')) {
      return 'Musique racine/Vodou';
    }

    if (combined.contains('rap') ||
        combined.contains('hip hop') ||
        combined.contains('hip-hop')) {
      return 'Rap/Hip-Hop';
    }

    if (combined.contains('r&b') ||
        combined.contains('rnb') ||
        combined.contains('rhythm') ||
        combined.contains('soul')) {
      return 'R&B/Soul';
    }

    if (combined.contains('reggae') || combined.contains('dub')) {
      return 'Reggae';
    }

    if (combined.contains('dancehall')) {
      return 'Dancehall';
    }

    if (combined.contains('salsa') ||
        combined.contains('bachata') ||
        combined.contains('merengue')) {
      return 'Latino/Salsa';
    }

    if (combined.contains('reggaeton') || combined.contains('latin pop')) {
      return 'Reggaeton/Latino';
    }

    if (combined.contains('afrobeat') ||
        combined.contains('ndombolo') ||
        combined.contains('coupé décalé') ||
        combined.contains('coupe decale')) {
      return 'Afrobeat/Afro-pop';
    }

    if (combined.contains('highlife')) {
      return 'Highlife';
    }

    if (combined.contains('techno') ||
        combined.contains('electro') ||
        combined.contains('house') ||
        combined.contains('edm')) {
      return 'Électronique/EDM';
    }

    if (combined.contains('jazz') || combined.contains('blues')) {
      return 'Jazz/Blues';
    }

    if (combined.contains('classical') ||
        combined.contains('classique') ||
        combined.contains('symphony')) {
      return 'Classique';
    }

    if (combined.contains('acoustic') ||
        combined.contains('folk') ||
        combined.contains('unplugged')) {
      return 'Acoustique/Folk';
    }

    if (combined.contains('instrumental') || title.contains('instrumental')) {
      return 'Instrumental';
    }

    return 'Autre';
  }

  /// Obtenir tous les styles détectés
  List<String> get allStyles {
    final styles = state.tracks
        .map((t) => detectStyle(t))
        .where((s) => s.isNotEmpty && s != 'Autre')
        .toSet()
        .toList();
    styles.sort();
    return styles;
  }

  /// Obtenir les pistes par style
  Map<String, List<AudioTrack>> get byStyle {
    final map = <String, List<AudioTrack>>{};
    for (final t in state.tracks) {
      final style = detectStyle(t);
      map.putIfAbsent(style, () => []).add(t);
    }
    return map;
  }

  @override
  void dispose() {
    _progressSub?.cancel();
    super.dispose();
  }
}

// ============================================================
// PROVIDERS
// ============================================================

final libraryProvider = StateNotifierProvider<LibraryNotifier, LibraryState>(
  (ref) => LibraryNotifier(ref),
);

final libraryTracksProvider = Provider<List<AudioTrack>>((ref) {
  return ref.watch(libraryProvider).tracks;
});

final libraryGenresProvider = Provider<List<String>>((ref) {
  return ref.read(libraryProvider.notifier).allGenres;
});
