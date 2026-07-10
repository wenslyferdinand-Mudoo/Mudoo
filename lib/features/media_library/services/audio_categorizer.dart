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

  // Pre-compiled regex for tokenization (Unicode aware)
  static final _tokenRegex = RegExp('[^\\p{L}\\p{N}]+', unicode: true);

  // Pre-compiled regex for genre detection
  static final _creoleGenreRegex = RegExp('compas|zouk|racine|rasin|vodou|gwoka');
  static final _jamaicanGenreRegex = RegExp('reggae|dancehall');
  static final _spanishGenreRegex = RegExp('salsa|bachata|merengue|reggaeton');
  static final _africanGenreRegex = RegExp('afrobeat|highlife|ndombolo');
  static final _portugueseGenreRegex = RegExp('zumba|samba');

  /// Détecter la langue d'une piste basée sur les métadonnées
  static String detectLanguage(AudioTrack track) {
    // 1. Vérifier si la langue est déjà dans les métadonnées
    if (track.language != null && track.language!.isNotEmpty) {
      return normalizeLanguage(track.language!);
    }

    // 2. Détecter basé sur le genre musical
    // Utilisation du champ en minuscules pré-calculé et Regex optimisées
    final genre = track.genreLower;
    if (genre.isNotEmpty) {
      if (_creoleGenreRegex.hasMatch(genre)) {
        // Special case for Antillean vs Haitian
        if (genre.contains('gwoka') || (genre.contains('zouk') && !genre.contains('compas'))) {
           return langCreoleAntillean;
        }
        return langCreoleHaitian;
      }
      if (_jamaicanGenreRegex.hasMatch(genre)) return langEnglishJamaican;
      if (_spanishGenreRegex.hasMatch(genre)) return langSpanish;
      if (_africanGenreRegex.hasMatch(genre)) return langAfrican;
      if (_portugueseGenreRegex.hasMatch(genre)) return langPortugueseBrazilian;
    }

    // 3. Détecter basé sur l'artiste et le titre (patterns communs)
    // Utilisation des champs en minuscules pré-calculés
    // ⚡ Optimisation: Tokenization + Set intersection pour O(1) lookup
    final combined = '${track.artistLower} ${track.titleLower}';
    final tokens = combined.split(_tokenRegex).toSet();

    if (tokens.any((t) => _creoleWords.contains(t))) {
      return langCreoleHaitian;
    }

    int frenchCount = 0;
    int englishCount = 0;
    int spanishCount = 0;

    for (final token in tokens) {
      if (token.isEmpty) continue;
      if (_frenchWords.contains(token)) frenchCount++;
      if (_englishWords.contains(token)) englishCount++;
      if (_spanishWords.contains(token)) spanishCount++;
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

  // Pre-compiled regex for style detection
  static final _gospelStyleRegex = RegExp('gospel|religious|chrétien|christian');
  static final _compasStyleRegex = RegExp('compas|konpa|kadans');
  static final _zoukStyleRegex = RegExp('zouk|love');
  static final _racineStyleRegex = RegExp('racine|rasin|vodou|roots');
  static final _rapStyleRegex = RegExp('rap|hip hop|hip-hop');
  static final _rnbStyleRegex = RegExp('r&b|rnb|rhythm|soul');
  static final _reggaeStyleRegex = RegExp('reggae|dub');
  static final _dancehallStyleRegex = RegExp('dancehall');
  static final _latinoStyleRegex = RegExp('salsa|bachata|merengue');
  static final _reggaetonStyleRegex = RegExp('reggaeton|latin pop');
  static final _afrobeatStyleRegex = RegExp('afrobeat|ndombolo|coupé décalé|coupe decale');
  static final _highlifeStyleRegex = RegExp('highlife');
  static final _electroStyleRegex = RegExp('techno|electro|house|edm');
  static final _jazzStyleRegex = RegExp('jazz|blues');
  static final _classicalStyleRegex = RegExp('classical|classique|symphony');
  static final _acousticStyleRegex = RegExp('acoustic|folk|unplugged');
  static final _instrumentalStyleRegex = RegExp('instrumental');

  /// Détecter le style/mood d'une piste
  static String detectStyle(AudioTrack track) {
    // Utilisation des champs en minuscules pré-calculés
    final combined = '${track.genreLower} ${track.titleLower} ${track.artistLower}';

    if (_gospelStyleRegex.hasMatch(combined)) return 'Gospel/Spirituel';
    if (_compasStyleRegex.hasMatch(combined)) return 'Compas/Kadans';
    if (_zoukStyleRegex.hasMatch(combined)) return 'Zouk/Romantique';
    if (_racineStyleRegex.hasMatch(combined)) return 'Musique racine/Vodou';
    if (_rapStyleRegex.hasMatch(combined)) return 'Rap/Hip-Hop';
    if (_rnbStyleRegex.hasMatch(combined)) return 'R&B/Soul';
    if (_reggaeStyleRegex.hasMatch(combined)) return 'Reggae';
    if (_dancehallStyleRegex.hasMatch(combined)) return 'Dancehall';
    if (_latinoStyleRegex.hasMatch(combined)) return 'Latino/Salsa';
    if (_reggaetonStyleRegex.hasMatch(combined)) return 'Reggaeton/Latino';
    if (_afrobeatStyleRegex.hasMatch(combined)) return 'Afrobeat/Afro-pop';
    if (_highlifeStyleRegex.hasMatch(combined)) return 'Highlife';
    if (_electroStyleRegex.hasMatch(combined)) return 'Électronique/EDM';
    if (_jazzStyleRegex.hasMatch(combined)) return 'Jazz/Blues';
    if (_classicalStyleRegex.hasMatch(combined)) return 'Classique';
    if (_acousticStyleRegex.hasMatch(combined)) return 'Acoustique/Folk';
    if (_instrumentalStyleRegex.hasMatch(combined)) return 'Instrumental';

    return 'Autre';
  }
}
