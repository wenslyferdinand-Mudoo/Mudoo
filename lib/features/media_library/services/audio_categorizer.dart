// cspell:disable
import '../../../models/audio_track.dart';

/// Service utilitaire pour la catégorisation automatique des pistes audio.
/// Optimisé pour être utilisé dans des boucles de traitement massif.
class AudioCategorizer {
  // Constantes de langues normalisées
  static const String langCreoleHaitian = 'Créole haïtien';
  static const String langCreoleAntillean = 'Créole antillais';
  static const String langFrench = 'Français';
  static const String langEnglish = 'Anglais';
  static const String langSpanish = 'Espagnol';
  static const String langPortuguese = 'Portugais';
  static const String langPortugueseBrazilian = 'Portugais/Brésilien';
  static const String langGerman = 'Allemand';
  static const String langItalian = 'Italien';
  static const String langRussian = 'Russe';
  static const String langArabic = 'Arabe';
  static const String langChinese = 'Chinois';
  static const String langJapanese = 'Japonais';
  static const String langKorean = 'Coréen';
  static const String langAfrican = 'Langues africaines';
  static const String langEnglishJamaican = 'Anglais/Jamaïcain';
  static const String langUnknown = 'Non détecté';

  // Mots-clés pré-définis pour la détection
  static const _frenchWords = {
    'amour', 'coeur', 'vie', 'moi', 'toi', 'nuit', 'jour', 'temps', 'petit',
    'grand', 'beau', 'belle', 'mon', 'ton', 'son', 'fleur', 'ciel', 'mer',
    'terre', 'rue', 'ville', 'pays', 'monde', 'histoire', 'chanson', 'musique',
    'voix', 'main', 'tête', 'yeux', 'pied'
  };

  static const _creoleWords = {
    'lanmou', 'kè', 'mwen', 'ou', 'li', 'nou', 'yo', 'zanmi', 'fanmi', 'chante',
    'danse', 'mizik', 'konsa', 'toujou', 'jamè', 'tout', 'bon', 'bel', 'bèl',
    'gwo', 'ti', 'nan', 'sou', 'anba', 'dèyè', 'devan', 'Ayiti', 'peyi',
    'Ayisyen', 'kreyol', 'konpa', 'zouk', 'rasin'
  };

  static const _englishWords = {
    'love', 'heart', 'life', 'you', 'me', 'night', 'day', 'time', 'baby',
    'girl', 'boy', 'man', 'woman', 'song', 'music', 'dance', 'forever',
    'always', 'never', 'all', 'good', 'bad', 'happy', 'sad'
  };

  static const _spanishWords = {
    'amor', 'corazon', 'vida', 'noche', 'dia', 'tiempo', 'cancion', 'musica',
    'bailar', 'siempre', 'nunca', 'todo', 'bueno', 'malo', 'feliz', 'triste',
    'chica', 'chico', 'hombre', 'mujer', 'mi', 'tu'
  };

  // Pre-compiled regular expression for fast tokenization.
  // Preserves alphanumeric and accented/special characters of French/Spanish/Creole.
  static final RegExp _wordSplitter = RegExp('[^a-z0-9àáâäçèéêëìíîïñòóôõöùúûüÿœæ]+');

  /// Détecter la langue d'une piste basée sur les métadonnées
  static String detectLanguage(AudioTrack track) {
    // 1. Vérifier si la langue est déjà dans les métadonnées
    if (track.language != null && track.language!.isNotEmpty) {
      return normalizeLanguage(track.language!);
    }

    // 2. Détecter basé sur le genre musical
    // Utilisation du champ en minuscules pré-calculé
    final genre = track.genreLower;
    if (genre.contains('compas') ||
        genre.contains('zouk') ||
        genre.contains('racine') ||
        genre.contains('rasin') ||
        genre.contains('vodou')) {
      return langCreoleHaitian;
    }
    if (genre.contains('zouk') || genre.contains('gwoka')) {
      return langCreoleAntillean;
    }
    if (genre.contains('reggae') || genre.contains('dancehall')) {
      return langEnglishJamaican;
    }
    if (genre.contains('salsa') ||
        genre.contains('bachata') ||
        genre.contains('merengue') ||
        genre.contains('reggaeton')) {
      return langSpanish;
    }
    if (genre.contains('afrobeat') ||
        genre.contains('highlife') ||
        genre.contains('ndombolo')) {
      return langAfrican;
    }
    if (genre.contains('zumba') || genre.contains('samba')) {
      return langPortugueseBrazilian;
    }

    // 3. Détecter basé sur l'artiste et le titre (patterns communs)
    // Utilisation des champs en minuscules pré-calculés pour éviter O(N) allocations
    final combined = '${track.artistLower} ${track.titleLower}';

    // ⚡ Performance Optimization:
    // Instead of looping over words in lists and performing string.contains checks on `combined`
    // (which scales linearly with dictionary sizes and performs substring checks, causing false-positives like 'ou' in 'soul'),
    // we tokenize `combined` using a pre-compiled RegExp and count occurrences in a single pass.
    final tokens = combined.split(_wordSplitter);

    int frenchCount = 0;
    int englishCount = 0;
    int spanishCount = 0;

    for (final token in tokens) {
      if (token.isEmpty) continue;

      // Prioritize Creole early exit to maintain performance and logic priority
      if (_creoleWords.contains(token)) {
        return langCreoleHaitian;
      }

      if (_frenchWords.contains(token)) {
        frenchCount++;
      }
      if (_englishWords.contains(token)) {
        englishCount++;
      }
      if (_spanishWords.contains(token)) {
        spanishCount++;
      }
    }

    // Comparer les scores
    if (frenchCount == 0 && englishCount == 0 && spanishCount == 0) {
      return langUnknown;
    }

    if (frenchCount >= englishCount && frenchCount >= spanishCount) {
      return langFrench;
    } else if (englishCount >= spanishCount) {
      return langEnglish;
    } else {
      return langSpanish;
    }
  }

  /// Normaliser le nom de la langue
  static String normalizeLanguage(String lang) {
    final lower = lang.toLowerCase().trim();

    final Map<String, String> languageMap = {
      'fra': langFrench,
      'fre': langFrench,
      'fr': langFrench,
      'french': langFrench,
      'eng': langEnglish,
      'en': langEnglish,
      'english': langEnglish,
      'spa': langSpanish,
      'es': langSpanish,
      'spanish': langSpanish,
      'hat': langCreoleHaitian,
      'ht': langCreoleHaitian,
      'haitian': langCreoleHaitian,
      'creole': langCreoleHaitian,
      'kreyol': langCreoleHaitian,
      'por': langPortuguese,
      'pt': langPortuguese,
      'portuguese': langPortuguese,
      'ger': langGerman,
      'deu': langGerman,
      'de': langGerman,
      'german': langGerman,
      'ita': langItalian,
      'it': langItalian,
      'italian': langItalian,
      'rus': langRussian,
      'ru': langRussian,
      'russian': langRussian,
      'ara': langArabic,
      'ar': langArabic,
      'arabic': langArabic,
      'zho': langChinese,
      'zh': langChinese,
      'chi': langChinese,
      'chinese': langChinese,
      'jpn': langJapanese,
      'ja': langJapanese,
      'japanese': langJapanese,
      'kor': langKorean,
      'ko': langKorean,
      'korean': langKorean,
    };

    return languageMap[lower] ?? lang;
  }

  /// Détecter le style/mood d'une piste
  static String detectStyle(AudioTrack track) {
    // Utilisation des champs en minuscules pré-calculés
    final combined = '${track.genreLower} ${track.titleLower} ${track.artistLower}';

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

    if (combined.contains('instrumental') ||
        track.titleLower.contains('instrumental')) {
      return 'Instrumental';
    }

    return 'Autre';
  }
}
