// cspell:disable
import 'package:flutter/foundation.dart';

import '../models/audio_track.dart';
import '../services/database_service.dart';
import '../core/logger.dart';

/// ============================================================
/// LANGUAGE CORRECTION SERVICE — Metadata-Based Rules Engine
/// ============================================================
/// Corrects track language classification using a 7-level cascade:
///
///   L1 · ID3 language tag       → confidence 0.95
///   L2 · Genre keyword rules     → confidence 0.85
///   L3 · Lyrics text analysis     → confidence 0.80
///   L4 · Artist origin heuristics → confidence 0.72
///   L5 · Artist / title text      → confidence 0.65
///   L6 · File-path patterns       → confidence 0.55
///   L7 · Fallback 'unknown'       → confidence 0.00
///
/// Output: ISO 2-letter codes (ht, fr, en, es, pt, …)
/// These are normalised by library_provider._normalizeLanguage()
/// for display (→ "Créole haïtien", "Français", etc.).
///
/// Persists results via DatabaseService.updateTrackLanguage()
/// Corrects the in-memory AudioTrack via copyWith()
/// ============================================================

enum CorrectionMethod {
  id3Tag,
  genre,
  lyrics,
  artistOrigin,
  titleArtist,
  pathPattern,
  unknown,
}

class LanguageCorrectionResult {
  final String language;
  final double confidence;
  final CorrectionMethod method;

  const LanguageCorrectionResult({
    required this.language,
    required this.confidence,
    required this.method,
  });

  static const fallback = LanguageCorrectionResult(
    language: 'unknown',
    confidence: 0.0,
    method: CorrectionMethod.unknown,
  );
}

class LanguageCorrectionService {
  static final LanguageCorrectionService _instance =
      LanguageCorrectionService._internal();
  factory LanguageCorrectionService() => _instance;
  LanguageCorrectionService._internal();

  // ignore: prefer_constructors_over_static_methods
  static LanguageCorrectionService get instance => LanguageCorrectionService();

  bool _initialized = false;
  bool get isInitialized => _initialized;
  bool _persistenceEnabled = true;

  // ── ISO codes accepted from ID3 tags ────────────────────────
  static const Map<String, String> _id3Map = {
    'fra': 'fr',
    'fre': 'fr',
    'fr': 'fr',
    'french': 'fr',
    'eng': 'en',
    'en': 'en',
    'english': 'en',
    'spa': 'es',
    'es': 'es',
    'spanish': 'es',
    'hat': 'ht',
    'ht': 'ht',
    'haitian': 'ht',
    'creole': 'ht',
    'kreyol': 'ht',
    'kreyòl': 'ht',
    'por': 'pt',
    'pt': 'pt',
    'portuguese': 'pt',
    'ger': 'de',
    'deu': 'de',
    'de': 'de',
    'german': 'de',
    'ita': 'it',
    'it': 'it',
    'italian': 'it',
    'rus': 'ru',
    'ru': 'ru',
    'russian': 'ru',
    'ara': 'ar',
    'ar': 'ar',
    'arabic': 'ar',
    'zho': 'zh',
    'chi': 'zh',
    'zh': 'zh',
    'chinese': 'zh',
    'jpn': 'ja',
    'ja': 'ja',
    'japanese': 'ja',
    'kor': 'ko',
    'ko': 'ko',
    'korean': 'ko',
  };

  // ── Genre keyword → ISO code ─────────────────────────────────
  static const Map<String, List<String>> _genreMap = {
    'ht': [
      'compas',
      'konpa',
      'kompa',
      'zouk',
      'racine',
      'rasin',
      'vodou',
      'troubadour',
      'twoubadou',
      'mizik rasin',
    ],
    'fr': [
      'chanson française',
      'variété',
      'variete',
      'musette',
      'electro français',
      'rap français',
      'rnb français',
    ],
    'en': [
      'rock',
      'pop',
      'jazz',
      'blues',
      'soul',
      'r&b',
      'hip-hop',
      'hiphop',
      'hip hop',
      'country',
      'gospel',
      'reggae',
      'dancehall',
      'edm',
      'electronic',
      'indie',
      'metal',
      'punk',
      'alternative',
      'rnb',
    ],
    'es': [
      'salsa',
      'bachata',
      'merengue',
      'reggaeton',
      'cumbia',
      'latin',
      'flamenco',
      'bossa',
      'tango',
      'vallenato',
    ],
    'pt': ['fado', 'samba', 'forró', 'axé', 'mpb', 'pagode'],
    'af': [
      'afrobeat',
      'afropop',
      'highlife',
      'ndombolo',
      'soukous',
      'makossa',
      'kwaito',
    ],
  };

  // ── Common words per language (title + artist matching) ──────
  static const List<String> _creoleWords = [
    'lanmou',
    'kè',
    'mwen',
    'zanmi',
    'fanmi',
    'chante',
    'mizik',
    'konsa',
    'toujou',
    'jamè',
    'bèl',
    'gwo',
    'ti',
    'nan',
    'anba',
    'dèyè',
    'devan',
    'ayiti',
    'peyi',
    'ayisyen',
    'kreyol',
    'konpa',
    'zouk',
    'rasin',
  ];
  static const List<String> _frenchWords = [
    'amour',
    'coeur',
    'vie',
    'nuit',
    'jour',
    'temps',
    'chanson',
    'musique',
    'voix',
    'fleur',
    'ciel',
    'pays',
    'monde',
    'histoire',
    'mon',
    'ton',
    'beau',
    'belle',
  ];
  static const List<String> _englishWords = [
    'love',
    'heart',
    'life',
    'night',
    'day',
    'time',
    'baby',
    'girl',
    'boy',
    'song',
    'music',
    'dance',
    'forever',
    'always',
    'never',
  ];
  static const List<String> _spanishWords = [
    'amor',
    'corazon',
    'vida',
    'noche',
    'dia',
    'cancion',
    'bailar',
    'siempre',
    'nunca',
    'chica',
    'chico',
    'mujer',
  ];
  static const List<String> _portugueseWords = [
    'amor',
    'coração',
    'vida',
    'noite',
    'canção',
    'dançar',
    'sempre',
    'nunca',
  ];

  // ── Artist origin hints (lightweight rule engine) ────────────
  static const Map<String, List<String>> _artistOriginMap = {
    'ht': [
      'carimi',
      'nu look',
      't-vice',
      'kai',
      'klass',
      'djakout',
      'tabou',
      'harmonik',
      'roody roodboy',
      'wyclef',
      'mika ben',
      'rutshelle',
      'fanny j',
      'belo',
      'ram',
    ],
    'fr': [
      'stromae',
      'aya nakamura',
      'gims',
      'maitre gims',
      'indila',
      'charles aznavour',
      'edith piaf',
      'damso',
      'nekfeu',
    ],
    'es': [
      'bad bunny',
      'j balvin',
      'karol g',
      'rosalia',
      'maluma',
      'shakira',
      'romeo santos',
      'aventura',
      'don omar',
    ],
    'pt': [
      'anitta',
      'ludmilla',
      'marilia mendonca',
      'caetano veloso',
      'gilberto gil',
    ],
    'en': [
      'adele',
      'drake',
      'ed sheeran',
      'rihanna',
      'taylor swift',
      'the weeknd',
      'billie eilish',
    ],
  };

  // ── Path patterns ─────────────────────────────────────────────
  static const Map<String, List<String>> _pathMap = {
    'ht': [
      'kreyol',
      'ayisyen',
      'haiti',
      'compas',
      'konpa',
      'zouk',
      'rasin',
      'troubadou',
    ],
    'fr': ['francais', 'français', 'french', 'variete', 'variété'],
    'en': ['english', 'pop', 'rock', 'hiphop', 'hip-hop', 'jazz'],
    'es': ['espanol', 'español', 'spanish', 'latino', 'reggaeton', 'salsa'],
    'pt': ['portuguese', 'samba', 'forro', 'forró', 'mpb'],
  };

  // ── Lifecycle ─────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    Logger.info('LanguageCorrectionService initialized');
  }

  // ── Core correction ───────────────────────────────────────────

  /// Correct a single track's language using metadata rules.
  /// Returns a new [AudioTrack] with updated language + confidence,
  /// or the original track if already confident.
  AudioTrack correctTrack(AudioTrack track) {
    // Skip if already highly confident
    if ((track.languageConfidence ?? 0.0) >= 0.85) return track;

    final result = _detectLanguage(track);
    if (result.language == 'unknown') {
      final current = (track.language ?? '').trim().toLowerCase();
      if (current.isEmpty || current == 'unknown') {
        return track.copyWith(language: 'unknown', languageConfidence: 0.0);
      }
      return track;
    }

    // Only override if our result is more confident
    if (result.confidence > (track.languageConfidence ?? 0.0)) {
      return track.copyWith(
        language: result.language,
        languageConfidence: result.confidence,
      );
    }
    return track;
  }

  /// Batch-correct a list of tracks.
  /// Returns new list with corrected tracks.
  /// Persists changes to DB asynchronously (fire-and-forget).
  Future<List<AudioTrack>> correctAll(List<AudioTrack> tracks) async {
    if (!_initialized) await initialize();

    final corrected = <AudioTrack>[];
    final toPersist = <AudioTrack>[];

    for (final track in tracks) {
      final updated = correctTrack(track);
      corrected.add(updated);
      if (updated.language != track.language ||
          updated.languageConfidence != track.languageConfidence) {
        toPersist.add(updated);
      }
    }

    // Persist in background without blocking the UI
    if (_persistenceEnabled && toPersist.isNotEmpty) {
      _persistAsync(toPersist);
    }

    Logger.info(
      'LanguageCorrectionService: corrected ${toPersist.length}/'
      '${tracks.length} tracks',
    );
    return corrected;
  }

  // ── Rules engine ──────────────────────────────────────────────

  LanguageCorrectionResult _detectLanguage(AudioTrack track) {
    // L1 — ID3 language tag
    final rawLang = (track.language ?? '').toLowerCase().trim();
    if (rawLang.isNotEmpty && rawLang != 'unknown') {
      final iso = _id3Map[rawLang];
      if (iso != null) {
        return LanguageCorrectionResult(
          language: iso,
          confidence: 0.95,
          method: CorrectionMethod.id3Tag,
        );
      }
      // Already a 2-letter code we know
      if (rawLang.length == 2 && _isKnownIso(rawLang)) {
        return LanguageCorrectionResult(
          language: rawLang,
          confidence: 0.90,
          method: CorrectionMethod.id3Tag,
        );
      }
    }

    // L2 — Genre keyword rules
    final genre = (track.genre ?? '').toLowerCase();
    if (genre.isNotEmpty) {
      for (final entry in _genreMap.entries) {
        for (final kw in entry.value) {
          if (genre.contains(kw)) {
            return LanguageCorrectionResult(
              language: entry.key,
              confidence: 0.85,
              method: CorrectionMethod.genre,
            );
          }
        }
      }
    }

    // L3 — Lyrics text analysis
    final lyrics = _normalizeText(track.lyrics ?? '');
    if (lyrics.isNotEmpty) {
      final lyricScores = _scoreLanguageFromText(lyrics);
      if ((lyricScores['ht'] ?? 0) > 0) {
        return const LanguageCorrectionResult(
          language: 'ht',
          confidence: 0.80,
          method: CorrectionMethod.lyrics,
        );
      }
      final bestLyrics = lyricScores.entries.reduce(
        (a, b) => a.value > b.value ? a : b,
      );
      if (bestLyrics.value > 1) {
        return LanguageCorrectionResult(
          language: bestLyrics.key,
          confidence: 0.72,
          method: CorrectionMethod.lyrics,
        );
      }
    }

    // L4 — Artist origin hints
    final artistHint = _detectFromArtistOrigin(track.artist);
    if (artistHint != null) {
      return LanguageCorrectionResult(
        language: artistHint,
        confidence: 0.72,
        method: CorrectionMethod.artistOrigin,
      );
    }

    // L5 — Artist + title text analysis
    final text = _normalizeText('${track.artist} ${track.title}');
    final scores = _scoreLanguageFromText(text);

    // Creole gets priority even on a single match (unique vocabulary)
    if ((scores['ht'] ?? 0) > 0) {
      return const LanguageCorrectionResult(
        language: 'ht',
        confidence: 0.70,
        method: CorrectionMethod.titleArtist,
      );
    }

    final best = scores.entries.reduce((a, b) => a.value > b.value ? a : b);
    if (best.value > 0) {
      return LanguageCorrectionResult(
        language: best.key,
        confidence: 0.65,
        method: CorrectionMethod.titleArtist,
      );
    }

    // L6 — File path patterns
    final path = track.path.toLowerCase();
    for (final entry in _pathMap.entries) {
      for (final kw in entry.value) {
        if (path.contains(kw)) {
          return LanguageCorrectionResult(
            language: entry.key,
            confidence: 0.55,
            method: CorrectionMethod.pathPattern,
          );
        }
      }
    }

    // L7 — Fallback
    return LanguageCorrectionResult.fallback;
  }

  // ── Helpers ───────────────────────────────────────────────────

  int _countMatches(String text, List<String> words) {
    var count = 0;
    for (final w in words) {
      if (text.contains(w)) count++;
    }
    return count;
  }

  Map<String, int> _scoreLanguageFromText(String text) {
    return <String, int>{
      'ht': _countMatches(text, _creoleWords),
      'fr': _countMatches(text, _frenchWords),
      'en': _countMatches(text, _englishWords),
      'es': _countMatches(text, _spanishWords),
      'pt': _countMatches(text, _portugueseWords),
    };
  }

  String? _detectFromArtistOrigin(String artist) {
    final normalized = _normalizeText(artist);
    if (normalized.isEmpty) return null;

    for (final entry in _artistOriginMap.entries) {
      for (final hint in entry.value) {
        if (normalized.contains(_normalizeText(hint))) {
          return entry.key;
        }
      }
    }
    return null;
  }

  String _normalizeText(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool _isKnownIso(String code) {
    const known = {
      'fr',
      'en',
      'es',
      'ht',
      'pt',
      'de',
      'it',
      'ru',
      'ar',
      'zh',
      'ja',
      'ko',
      'af',
      'wo',
      'yo',
      'sw',
    };
    return known.contains(code);
  }

  void _persistAsync(List<AudioTrack> tracks) {
    if (!_persistenceEnabled) return;
    Future(() async {
      final db = DatabaseService();
      for (final t in tracks) {
        try {
          await db.updateTrackLanguage(
            t.id,
            t.language ?? 'unknown',
            t.languageConfidence ?? 0.0,
          );
        } catch (e) {
          Logger.error('LanguageCorrectionService persist error: $e');
        }
      }
      Logger.info(
        'LanguageCorrectionService: persisted ${tracks.length} corrections',
      );
    });
  }

  @visibleForTesting
  set persistenceEnabled(bool enabled) {
    _persistenceEnabled = enabled;
  }
}
