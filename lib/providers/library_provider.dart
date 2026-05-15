// cspell:disable
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/media_library_service.dart';
import '../services/music_scanner_service.dart';
import '../services/language_correction_service.dart';
import '../models/audio_track.dart';
import '../core/logger.dart';
import '../core/engines/duplicate_detector.dart';
import '../core/services/startup_scan_policy_service.dart';
import '../features/enrichment/cover_art_fetch_service.dart';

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
  final LibraryScanReport? lastScanReport;

  const LibraryState({
    this.tracks = const [],
    this.isScanning = false,
    this.scannedCount = 0,
    this.totalCount = 0,
    this.foundCount = 0,
    this.scanMessage,
    this.error,
    this.lastScanReport,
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
    LibraryScanReport? lastScanReport,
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
      lastScanReport: lastScanReport ?? this.lastScanReport,
    );
  }
}

class LibraryScanReport {
  final int totalTracksFound;
  final int uniqueTracks;
  final int duplicateTracks;
  final List<DuplicateGroup> duplicateGroups;
  final DateTime generatedAt;

  const LibraryScanReport({
    required this.totalTracksFound,
    required this.uniqueTracks,
    required this.duplicateTracks,
    required this.duplicateGroups,
    required this.generatedAt,
  });
}

// ============================================================
// LIBRARY NOTIFIER
// ============================================================

class LibraryNotifier extends StateNotifier<LibraryState> {
  final MediaLibraryService _library = MediaLibraryService();
  StreamSubscription<ScanProgress>? _progressSub;
  final DuplicateDetector _duplicateDetector = DuplicateDetector();

  LibraryNotifier() : super(const LibraryState()) {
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
      final inMemoryCache = _library.cachedTracks;
      if (inMemoryCache.isNotEmpty) {
        final baselineReport = LibraryScanReport(
          totalTracksFound: inMemoryCache.length,
          uniqueTracks: inMemoryCache.length,
          duplicateTracks: 0,
          duplicateGroups: const [],
          generatedAt: DateTime.now(),
        );

        state = state.copyWith(
          tracks: inMemoryCache,
          isScanning: false,
          foundCount: 0,
          scanMessage: null,
          clearError: true,
          lastScanReport: baselineReport,
        );
        return;
      }

      state = state.copyWith(
        isScanning: true,
        scanMessage: 'Chargement...',
        clearError: true,
      );

      final cachedTracks = await _library.getAllSongs();
      final baselineReport = LibraryScanReport(
        totalTracksFound: cachedTracks.length,
        uniqueTracks: cachedTracks.length,
        duplicateTracks: 0,
        duplicateGroups: const [],
        generatedAt: DateTime.now(),
      );

      state = state.copyWith(
        tracks: cachedTracks,
        isScanning: false,
        foundCount: 0,
        scanMessage: null,
        clearError: true,
        lastScanReport: baselineReport,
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

  Future<_DeduplicationResult> _deduplicateTracks(
    List<AudioTrack> tracks,
  ) async {
    final groups = await _duplicateDetector.detectDuplicates(tracks);
    final duplicateIds = <String>{
      for (final group in groups)
        for (final track in group.removeCandidates) track.id,
    };

    final uniqueTracks = tracks
        .where((track) => !duplicateIds.contains(track.id))
        .toList(growable: false);

    final report = LibraryScanReport(
      totalTracksFound: tracks.length,
      uniqueTracks: uniqueTracks.length,
      duplicateTracks: duplicateIds.length,
      duplicateGroups: groups,
      generatedAt: DateTime.now(),
    );

    Logger.info(
      'Library dedup report: total=${report.totalTracksFound}, unique=${report.uniqueTracks}, duplicates=${report.duplicateTracks}',
      'LibraryNotifier',
    );

    return _DeduplicationResult(uniqueTracks: uniqueTracks, report: report);
  }

  Future<void> scanMusic() async {
    if (state.isScanning) return;
    try {
      state = state.copyWith(
        isScanning: true,
        scanMessage: 'Scan en cours...',
        clearError: true,
      );
      final rawTracks = await _library.getAllSongs(forceRefresh: true);
      final tracks = await LanguageCorrectionService.instance.correctAll(
        rawTracks,
      );
      final deduped = await _deduplicateTracks(tracks.toList());

      await _library.replaceCachedTracks(
        deduped.uniqueTracks,
        notifyListeners: false,
      );

      state = state.copyWith(
        tracks: deduped.uniqueTracks,
        isScanning: false,
        foundCount: 0,
        scanMessage: null,
        clearError: true,
        lastScanReport: deduped.report,
      );

      await StartupScanPolicyService.instance.markScanCompleted();

      // Trigger cover art fetching for tracks without artwork
      CoverArtFetchService().processQueue();
    } catch (e) {
      Logger.error('LibraryNotifier.scanMusic: $e');
      state = state.copyWith(
        isScanning: false,
        foundCount: 0,
        error: e.toString(),
      );
    }
  }

  List<AudioTrack> searchTracks(String query) {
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

  /// Pre-built genre index — O(1) lookup. Supports multi-genre tags
  /// split by '/', ';' or ',' (e.g. "Pop/Rock", "Compas;Zouk").
  Map<String, List<AudioTrack>> get byGenre {
    return buildGenreIndex(state.tracks, includeUnknown: false);
  }

  List<AudioTrack> getByGenre(String genre) {
    return byGenre[genre] ?? [];
  }

  List<String> get allGenres {
    final genres = byGenre.keys.toList()..sort();
    return genres;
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

class _DeduplicationResult {
  final List<AudioTrack> uniqueTracks;
  final LibraryScanReport report;

  const _DeduplicationResult({
    required this.uniqueTracks,
    required this.report,
  });
}

// ============================================================
// PROVIDERS
// ============================================================

final libraryProvider = StateNotifierProvider<LibraryNotifier, LibraryState>(
  (ref) => LibraryNotifier(),
);

final libraryTracksProvider = Provider<List<AudioTrack>>((ref) {
  return ref.watch(libraryProvider).tracks;
});

String normalizeGenreToken(String raw) {
  final cleaned = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (cleaned.isEmpty) return '';

  final lower = cleaned.toLowerCase();
  const aliases = <String, String>{
    'hiphop': 'Hip Hop',
    'hip-hop': 'Hip Hop',
    'rnb': 'R&B',
    'r&b': 'R&B',
    'edm': 'EDM',
    'afro beat': 'Afrobeat',
  };
  if (aliases.containsKey(lower)) return aliases[lower]!;

  return cleaned[0].toUpperCase() + cleaned.substring(1);
}

List<String> splitAndNormalizeGenres(String raw) {
  final parts = raw.split(RegExp('[/;,]'));
  final normalized = <String>[];
  final seen = <String>{};
  for (final part in parts) {
    final value = normalizeGenreToken(part);
    if (value.isNotEmpty && seen.add(value.toLowerCase())) {
      normalized.add(value);
    }
  }
  return normalized;
}

Map<String, List<AudioTrack>> buildGenreIndex(
  List<AudioTrack> tracks, {
  bool includeUnknown = true,
}) {
  final map = <String, List<AudioTrack>>{};

  for (final t in tracks) {
    final raw = (t.genre ?? '').trim();
    final genres = splitAndNormalizeGenres(raw);

    if (genres.isEmpty) {
      if (includeUnknown) {
        map.putIfAbsent('Unknown', () => []).add(t);
      }
      continue;
    }

    for (final g in genres) {
      map.putIfAbsent(g, () => []).add(t);
    }
  }

  for (final list in map.values) {
    list.sort((a, b) => a.displayTitle.compareTo(b.displayTitle));
  }

  return map;
}

/// Reactive genre list — rebuilds when library changes.
final libraryGenresProvider = Provider<List<String>>((ref) {
  final tracks = ref.watch(libraryProvider).tracks;
  final map = buildGenreIndex(tracks, includeUnknown: false);
  return map.keys.toList()..sort();
});

/// Pre-built genre → tracks index — O(1) lookup, reactive.
/// Rebuilt only when library state changes (not on every widget rebuild).
final genreIndexProvider = Provider<Map<String, List<AudioTrack>>>((ref) {
  final tracks = ref.watch(libraryProvider).tracks;
  return buildGenreIndex(tracks);
});
