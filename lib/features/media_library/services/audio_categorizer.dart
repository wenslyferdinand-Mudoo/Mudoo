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

  static const Map<String, String> _languageMap = {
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
    return _languageMap[lower] ?? lang;
  }

  /// Détecter le style/mood d'une piste
  static String detectStyle(AudioTrack track) {
    // ⚡ Performance Optimization:
    // Instead of allocating a combined string for matching (`genreLower titleLower artistLower`),
    // check individual lowercase fields directly to bypass temporary string interpolation/concatenation.
    final genre = track.genreLower;
    final title = track.titleLower;
    final artist = track.artistLower;

    if (genre.contains('gospel') || genre.contains('religious') || genre.contains('chrétien') || genre.contains('christian') ||
        title.contains('gospel') || title.contains('religious') || title.contains('chrétien') || title.contains('christian') ||
        artist.contains('gospel') || artist.contains('religious') || artist.contains('chrétien') || artist.contains('christian')) {
      return 'Gospel/Spirituel';
    }

    if (genre.contains('compas') || genre.contains('konpa') || genre.contains('kadans') ||
        title.contains('compas') || title.contains('konpa') || title.contains('kadans') ||
        artist.contains('compas') || artist.contains('konpa') || artist.contains('kadans')) {
      return 'Compas/Kadans';
    }

    if (genre.contains('zouk') || genre.contains('love') ||
        title.contains('zouk') || title.contains('love') ||
        artist.contains('zouk') || artist.contains('love')) {
      return 'Zouk/Romantique';
    }

    if (genre.contains('racine') || genre.contains('rasin') || genre.contains('vodou') || genre.contains('roots') ||
        title.contains('racine') || title.contains('rasin') || title.contains('vodou') || title.contains('roots') ||
        artist.contains('racine') || artist.contains('rasin') || artist.contains('vodou') || artist.contains('roots')) {
      return 'Musique racine/Vodou';
    }

    if (genre.contains('rap') || genre.contains('hip hop') || genre.contains('hip-hop') ||
        title.contains('rap') || title.contains('hip hop') || title.contains('hip-hop') ||
        artist.contains('rap') || artist.contains('hip hop') || artist.contains('hip-hop')) {
      return 'Rap/Hip-Hop';
    }

    if (genre.contains('r&b') || genre.contains('rnb') || genre.contains('rhythm') || genre.contains('soul') ||
        title.contains('r&b') || title.contains('rnb') || title.contains('rhythm') || title.contains('soul') ||
        artist.contains('r&b') || artist.contains('rnb') || artist.contains('rhythm') || artist.contains('soul')) {
      return 'R&B/Soul';
    }

    if (genre.contains('reggae') || genre.contains('dub') ||
        title.contains('reggae') || title.contains('dub') ||
        artist.contains('reggae') || artist.contains('dub')) {
      return 'Reggae';
    }

    if (genre.contains('dancehall') ||
        title.contains('dancehall') ||
        artist.contains('dancehall')) {
      return 'Dancehall';
    }

    if (genre.contains('salsa') || genre.contains('bachata') || genre.contains('merengue') ||
        title.contains('salsa') || title.contains('bachata') || title.contains('merengue') ||
        artist.contains('salsa') || artist.contains('bachata') || artist.contains('merengue')) {
      return 'Latino/Salsa';
    }

    if (genre.contains('reggaeton') || genre.contains('latin pop') ||
        title.contains('reggaeton') || title.contains('latin pop') ||
        artist.contains('reggaeton') || artist.contains('latin pop')) {
      return 'Reggaeton/Latino';
    }

    if (genre.contains('afrobeat') || genre.contains('ndombolo') || genre.contains('coupé décalé') || genre.contains('coupe decale') ||
        title.contains('afrobeat') || title.contains('ndombolo') || title.contains('coupé décalé') || title.contains('coupe decale') ||
        artist.contains('afrobeat') || artist.contains('ndombolo') || artist.contains('coupé décalé') || artist.contains('coupe decale')) {
      return 'Afrobeat/Afro-pop';
    }

    if (genre.contains('highlife') ||
        title.contains('highlife') ||
        artist.contains('highlife')) {
      return 'Highlife';
    }

    if (genre.contains('techno') || genre.contains('electro') || genre.contains('house') || genre.contains('edm') ||
        title.contains('techno') || title.contains('electro') || title.contains('house') || title.contains('edm') ||
        artist.contains('techno') || artist.contains('electro') || artist.contains('house') || artist.contains('edm')) {
      return 'Électronique/EDM';
    }

    if (genre.contains('jazz') || genre.contains('blues') ||
        title.contains('jazz') || title.contains('blues') ||
        artist.contains('jazz') || artist.contains('blues')) {
      return 'Jazz/Blues';
    }

    if (genre.contains('classical') || genre.contains('classique') || genre.contains('symphony') ||
        title.contains('classical') || title.contains('classique') || title.contains('symphony') ||
        artist.contains('classical') || artist.contains('classique') || artist.contains('symphony')) {
      return 'Classique';
    }

    if (genre.contains('acoustic') || genre.contains('folk') || genre.contains('unplugged') ||
        title.contains('acoustic') || title.contains('folk') || title.contains('unplugged') ||
        artist.contains('acoustic') || artist.contains('folk') || artist.contains('unplugged')) {
      return 'Acoustique/Folk';
    }

    if (genre.contains('instrumental') ||
        title.contains('instrumental') ||
        artist.contains('instrumental')) {
      return 'Instrumental';
    }

    return 'Autre';
  }
}
