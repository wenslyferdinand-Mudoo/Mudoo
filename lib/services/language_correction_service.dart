// cspell:disable
import 'package:flutter/foundation.dart';

import '../core/audio_language/language_detector.dart';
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
  static const double _minimumAcceptedConfidence = 0.8;

  // ── ISO codes accepted from ID3 tags ────────────────────────
  static const Map<String, String> _id3Map = {
    'fra': 'fr',
    'fre': 'fr',
    'fr': 'fr',
    'french': 'fr',
    'francais': 'fr',
    'français': 'fr',
    'francophone': 'fr',
    'eng': 'en',
    'en': 'en',
    'english': 'en',
    'anglais': 'en',
    'spa': 'es',
    'es': 'es',
    'spanish': 'es',
    'espanol': 'es',
    'español': 'es',
    'hat': 'ht',
    'ht': 'ht',
    'haitian': 'ht',
    'haitian creole': 'ht',
    'creole haitian': 'ht',
    'créole': 'ht',
    'créole haïtien': 'ht',
    'creole haitien': 'ht',
    'kreyol ayisyen': 'ht',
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
      'racine',
      'rasin',
      'vodou',
      'troubadour',
      'twoubadou',
      'mizik rasin',
    ],
    'fr': [
      'chanson française',
      'chanson francaise',
      'variété française',
      'variete francaise',
      'variété',
      'variete',
      'musette',
      'electro français',
      'electro francais',
      'rap français',
      'rap francais',
      'rnb français',
      'rnb francais',
    ],
    'en': ['uk drill', 'us rap', 'britpop'],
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
    'ke',
    'mwen',
    'zanmi',
    'fanmi',
    'lavi',
    'mizik',
    'konsa',
    'toujou',
    'bel',
    'deye',
    'se',
    'yon',
    'bagay',
    'renmen',
    'anpil',
    'nou',
    'tout',
    'ou',
    'ak',
    'nan',
    'pou',
    'pa',
    'gen',
    'ayiti',
    'peyi',
    'ayisyen',
    'kreyol',
    'kreyol ayisyen',
    'konpa',
    'compas',
    'mizik rasin',
    'twoubadou',
    'sak pase',
    'pa gen',
    'rasin',
  ];
  static const List<String> _frenchWords = [
    'amour',
    'coeur',
    'chanson',
    'francais',
    'francaise',
    'francophone',
    'vie',
    'nuit',
    'jour',
    'temps',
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
    'est',
    'une',
    'je',
    'aime',
    'taime',
    'beaucoup',
    'nous',
    'vous',
    'chose',
    'amis',
    'avec',
    'pour',
    'mais',
    'pas',
    'dans',
    'sur',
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
    'tonight',
    'feat',
    'remix',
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
      'rasin',
      'troubadou',
    ],
    'fr': ['francais', 'français', 'french', 'variete', 'variété'],
    'en': ['english', 'anglais'],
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
    if ((track.languageConfidence ?? 0.0) >= _minimumAcceptedConfidence) {
      return track;
    }

    final result = _detectLanguage(track);
    if (result.language == 'unknown' ||
        result.confidence < _minimumAcceptedConfidence) {
      return _resolveLowConfidence(track);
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
    final uncertain = <AudioTrack>[];

    for (final track in tracks) {
      final updated = correctTrack(track);
      corrected.add(updated);
      final updatedConfidence = updated.languageConfidence ?? 0.0;
      if (updated.language == null ||
          updated.language == 'unknown' ||
          updatedConfidence < _minimumAcceptedConfidence) {
        uncertain.add(updated);
      }
    }

    final modelEnhanced = uncertain.isEmpty
        ? <String, AudioTrack>{}
        : await _applyModelFallback(uncertain);

    for (var i = 0; i < corrected.length; i++) {
      final fallback = modelEnhanced[corrected[i].id];
      if (fallback != null) {
        corrected[i] = fallback;
      }
    }

    for (var i = 0; i < tracks.length; i++) {
      final updated = corrected[i];
      final original = tracks[i];
      if (updated.language != original.language ||
          updated.languageConfidence != original.languageConfidence) {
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

  Future<Map<String, AudioTrack>> _applyModelFallback(
    List<AudioTrack> tracks,
  ) async {
    final detector = LanguageDetector();
    final updated = <String, AudioTrack>{};

    for (final track in tracks) {
      try {
        final result = await detector.detectLanguage(track.path);
        final language = result.detectedLanguage.trim().toLowerCase();
        final confidence = result.confidence;

        if (result.isConfident &&
            confidence >= _minimumAcceptedConfidence &&
            language.isNotEmpty &&
            language != 'unknown' &&
            language != 'other') {
          updated[track.id] = track.copyWith(
            language: language,
            languageConfidence: confidence,
          );
          continue;
        }

        updated[track.id] = _resolveLowConfidence(track);
      } catch (e) {
        Logger.error('Language model fallback failed: $e');
        updated[track.id] = _resolveLowConfidence(track);
      }
    }

    return updated;
  }

  AudioTrack _resolveLowConfidence(AudioTrack track) {
    final current = (track.language ?? '').trim().toLowerCase();
    final currentConfidence = track.languageConfidence ?? 0.0;

    if (current.isNotEmpty &&
        current != 'unknown' &&
        currentConfidence >= _minimumAcceptedConfidence) {
      return track;
    }

    return track.copyWith(language: 'unknown', languageConfidence: 0.0);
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
      final bestLyrics = _pickBestLanguage(
        lyricScores,
        minScore: 2,
        minDelta: 1,
      );
      if (bestLyrics != null) {
        final confidence = (lyricScores[bestLyrics] ?? 0) >= 4 ? 0.80 : 0.74;
        return LanguageCorrectionResult(
          language: bestLyrics,
          confidence: confidence,
          method: CorrectionMethod.lyrics,
        );
      }
    }

    // L4 — Artist origin hints
    final artistHint = _detectFromArtistOrigin(track.artist);
    if (artistHint != null) {
      return LanguageCorrectionResult(
        language: artistHint,
        confidence: 0.68,
        method: CorrectionMethod.artistOrigin,
      );
    }

    // L5 — Artist + title text analysis
    final text = _normalizeText(
      '${track.artist} ${track.title} ${track.album} ${track.genre ?? ''}',
    );
    final scores = _scoreLanguageFromText(text);

    final best = _pickBestLanguage(scores, minScore: 2, minDelta: 1);
    if (best != null) {
      return LanguageCorrectionResult(
        language: best,
        confidence: 0.66,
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
    final normalized = _normalizeText(text);
    if (normalized.isEmpty) return 0;
    final tokens = _tokenizeWords(normalized);

    var count = 0;
    for (final w in words) {
      final normalizedWord = _normalizeText(w);
      if (normalizedWord.isEmpty) continue;

      if (normalizedWord.contains(' ')) {
        if (_containsPhrase(normalized, normalizedWord)) {
          count += 2;
        }
      } else if (tokens.contains(normalizedWord)) {
        count++;
      }
    }
    return count;
  }

  Map<String, int> _scoreLanguageFromText(String text) {
    final normalized = _normalizeText(text);
    return <String, int>{
      'ht': _countMatches(normalized, _creoleWords),
      'fr': _countMatches(normalized, _frenchWords),
      'en': _countMatches(normalized, _englishWords),
      'es': _countMatches(normalized, _spanishWords),
      'pt': _countMatches(normalized, _portugueseWords),
    };
  }

  String? _pickBestLanguage(
    Map<String, int> scores, {
    required int minScore,
    required int minDelta,
  }) {
    if (scores.isEmpty) return null;

    final ranked = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final best = ranked.first;
    if (best.value < minScore) return null;

    final secondScore = ranked.length > 1 ? ranked[1].value : 0;
    if ((best.value - secondScore) < minDelta) {
      return null;
    }

    return best.key;
  }

  Set<String> _tokenizeWords(String text) {
    return text
        .split(RegExp(r'\s+'))
        .where((token) => token.length >= 2)
        .toSet();
  }

  bool _containsPhrase(String text, String phrase) {
    if (text == phrase) return true;
    if (text.startsWith('$phrase ')) return true;
    if (text.endsWith(' $phrase')) return true;
    return text.contains(' $phrase ');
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
    var normalized = value.toLowerCase();

    // Fold common Latin diacritics and ligatures so metadata and lyrics use
    // the same lexical form (e.g. "bèl" → "bel", "cœur" → "coeur").
    const replacements = <String, String>{
      'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
      'ç': 'c',
      'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e',
      'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
      'ò': 'o', 'ó': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
      'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
      'ý': 'y', 'ÿ': 'y',
      'œ': 'oe', 'æ': 'ae',
    };
    for (final entry in replacements.entries) {
      normalized = normalized.replaceAll(entry.key, entry.value);
    }

    return normalized
        .replaceAll(RegExp(r'[\\u0300-\\u036f]'), '')
        .replaceAll(RegExp(r'[^\\p{L}\\p{N}\\s]', unicode: true), ' ')
        .replaceAll(RegExp(r'\\s+'), ' ')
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
