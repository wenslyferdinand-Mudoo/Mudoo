import 'package:flutter/material.dart';

/// Bilingual localization system for Mudoo Music Player
/// Supports English (en) and French (fr) languages
///
/// Usage:
/// ```dart
/// AppLocalizations.of(context).welcomeMessage
/// ```
class AppLocalizations {
  static const List<Locale> supportedLocales = [
    Locale('en', 'English'),
    Locale('fr', 'Français'),
  ];

  /// Delegate for the localizations
  static LocalizationsDelegate<AppLocalizations> get delegate =>
      const _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static AppLocalizations? maybeOf(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  final Locale locale;

  AppLocalizations(this.locale);

  // ========== COMMON UI ELEMENTS ==========

  /// Welcome message on home screen
  String get welcomeMessage {
    if (locale.languageCode == 'fr') {
      return 'Bienvenue sur Music Player';
    } else {
      return 'Welcome to Music Player';
    }
  }

  /// Search music library
  String get searchMusic {
    if (locale.languageCode == 'fr') {
      return 'Rechercher votre bibliothèque musicale';
    } else {
      return 'Search your music library';
    }
  }

  /// Recently played
  String get recentlyPlayed {
    if (locale.languageCode == 'fr') {
      return 'Récemment écouté';
    } else {
      return 'Recently Played';
    }
  }

  /// Favorites
  String get favorites {
    if (locale.languageCode == 'fr') {
      return 'Favoris';
    } else {
      return 'Favorites';
    }
  }

  /// Playlists
  String get playlists {
    if (locale.languageCode == 'fr') {
      return 'Playlists';
    } else {
      return 'Playlists';
    }
  }

  /// Settings
  String get settings {
    if (locale.languageCode == 'fr') {
      return 'Paramètres';
    } else {
      return 'Settings';
    }
  }

  /// Profile
  String get profile {
    if (locale.languageCode == 'fr') {
      return 'Profil';
    } else {
      return 'Profile';
    }
  }

  /// Now Playing
  String get nowPlaying {
    if (locale.languageCode == 'fr') {
      return 'En lecture';
    } else {
      return 'Now Playing';
    }
  }

  /// Queue
  String get queue {
    if (locale.languageCode == 'fr') {
      return 'File d\'attente';
    } else {
      return 'Queue';
    }
  }

  /// Add to Queue
  String get addToQueue {
    if (locale.languageCode == 'fr') {
      return 'Ajouter à la file d\'attente';
    } else {
      return 'Add to Queue';
    }
  }

  /// Add to Playlist
  String get addToPlaylist {
    if (locale.languageCode == 'fr') {
      return 'Ajouter à une playlist';
    } else {
      return 'Add to Playlist';
    }
  }

  /// Shuffle
  String get shuffle {
    if (locale.languageCode == 'fr') {
      return 'Aléatoire';
    } else {
      return 'Shuffle';
    }
  }

  /// Repeat
  String get repeat {
    if (locale.languageCode == 'fr') {
      return 'Répéter';
    } else {
      return 'Repeat';
    }
  }

  /// Previous
  String get previous {
    if (locale.languageCode == 'fr') {
      return 'Précédent';
    } else {
      return 'Previous';
    }
  }

  /// Next
  String get next {
    if (locale.languageCode == 'fr') {
      return 'Suivant';
    } else {
      return 'Next';
    }
  }

  /// Pause
  String get pause {
    if (locale.languageCode == 'fr') {
      return 'Pause';
    } else {
      return 'Pause';
    }
  }

  /// Play
  String get play {
    if (locale.languageCode == 'fr') {
      return 'Lecture';
    } else {
      return 'Play';
    }
  }

  /// Stop
  String get stop {
    if (locale.languageCode == 'fr') {
      return 'Arrêt';
    } else {
      return 'Stop';
    }
  }

  /// Volume
  String get volume {
    if (locale.languageCode == 'fr') {
      return 'Volume';
    } else {
      return 'Volume';
    }
  }

  // ========== MENU ITEMS ==========

  /// Home
  String get home {
    if (locale.languageCode == 'fr') {
      return 'Accueil';
    } else {
      return 'Home';
    }
  }

  /// Library
  String get library {
    if (locale.languageCode == 'fr') {
      return 'Bibliothèque';
    } else {
      return 'Library';
    }
  }

  /// Player
  String get player {
    if (locale.languageCode == 'fr') {
      return 'Lecteur';
    } else {
      return 'Player';
    }
  }

  // ========== GENRES ==========

  /// Kompa
  String get kompa {
    if (locale.languageCode == 'fr') {
      return 'Kompa';
    } else {
      return 'Kompa';
    }
  }

  /// Zouk
  String get zouk {
    if (locale.languageCode == 'fr') {
      return 'Zouk';
    } else {
      return 'Zouk';
    }
  }

  /// Worship
  String get worship {
    if (locale.languageCode == 'fr') {
      return 'Gospel';
    } else {
      return 'Worship';
    }
  }

  /// Gospel
  String get gospel {
    if (locale.languageCode == 'fr') {
      return 'Gospel';
    } else {
      return 'Gospel';
    }
  }

  /// Rap
  String get rap {
    if (locale.languageCode == 'fr') {
      return 'Rap';
    } else {
      return 'Rap';
    }
  }

  /// R&B
  String get rnb {
    if (locale.languageCode == 'fr') {
      return 'R&B';
    } else {
      return 'R&B';
    }
  }

  /// Techno
  String get techno {
    if (locale.languageCode == 'fr') {
      return 'Techno';
    } else {
      return 'Techno';
    }
  }

  /// Others
  String get others {
    if (locale.languageCode == 'fr') {
      return 'Autres';
    } else {
      return 'Others';
    }
  }

  // ========== MESSAGES ==========

  /// No music found
  String get noMusicFound {
    if (locale.languageCode == 'fr') {
      return 'Aucun fichier music trouvé';
    } else {
      return 'No music files found';
    }
  }

  /// Scanning music
  String get scanningMusic {
    if (locale.languageCode == 'fr') {
      return 'Scan des fichiers music...';
    } else {
      return 'Scanning music files...';
    }
  }

  /// Loading metadata
  String get loadingMetadata {
    if (locale.languageCode == 'fr') {
      return 'Chargement des métadonnées...';
    } else {
      return 'Loading metadata...';
    }
  }

  /// Error loading metadata
  String get errorLoadingMetadata {
    if (locale.languageCode == 'fr') {
      return 'Erreur de chargement des métadonnées';
    } else {
      return 'Error loading metadata';
    }
  }

  /// Save preferences
  String get savePreferences {
    if (locale.languageCode == 'fr') {
      return 'Sauvegarder les préférences';
    } else {
      return 'Save preferences';
    }
  }

  /// Preferences saved
  String get preferencesSaved {
    if (locale.languageCode == 'fr') {
      return 'Préférences sauvegardées';
    } else {
      return 'Preferences saved';
    }
  }

  /// Connect to access your profile
  String get connectProfile {
    if (locale.languageCode == 'fr') {
      return 'Connectez-vous pour accéder à votre profil';
    } else {
      return 'Connect to access your profile';
    }
  }

  /// Personalized experience
  String get personalizedExperience {
    if (locale.languageCode == 'fr') {
      return 'Profitez d\'une expérience personnalisée';
    } else {
      return 'Enjoy a personalized experience';
    }
  }

  /// Listening habits
  String get listeningHabits {
    if (locale.languageCode == 'fr') {
      return 'Habitudes d\'écoute';
    } else {
      return 'Listening Habits';
    }
  }

  /// Quick statistics
  String get quickStats {
    if (locale.languageCode == 'fr') {
      return 'Statistiques rapides';
    } else {
      return 'Quick Stats';
    }
  }

  /// Songs played
  String get songsPlayed {
    if (locale.languageCode == 'fr') {
      return 'Chansons écoutées';
    } else {
      return 'Songs Played';
    }
  }

  /// Total listening time
  String get totalTime {
    if (locale.languageCode == 'fr') {
      return 'Temps d\'écoute';
    } else {
      return 'Total Time';
    }
  }

  /// Favorite songs
  String get favoriteSongs {
    if (locale.languageCode == 'fr') {
      return 'Chansons favorites';
    } else {
      return 'Favorite Songs';
    }
  }

  /// History
  String get history {
    if (locale.languageCode == 'fr') {
      return 'Historique';
    } else {
      return 'History';
    }
  }

  /// Usage terms
  String get termsOfUse {
    if (locale.languageCode == 'fr') {
      return 'Conditions d\'utilisation';
    } else {
      return 'Terms of Use';
    }
  }

  /// Privacy policy
  String get privacyPolicy {
    if (locale.languageCode == 'fr') {
      return 'Politique de confidentialité';
    } else {
      return 'Privacy Policy';
    }
  }

  /// Version
  String get version {
    if (locale.languageCode == 'fr') {
      return 'Version';
    } else {
      return 'Version';
    }
  }

  /// Downloads
  String get downloads {
    if (locale.languageCode == 'fr') {
      return 'Téléchargements';
    } else {
      return 'Downloads';
    }
  }

  /// Personal data
  String get personalData {
    if (locale.languageCode == 'fr') {
      return 'Données personnelles';
    } else {
      return 'Personal Data';
    }
  }
}

/// Custom localization delegate for AppLocalizations
class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales.any(
      (supportedLocale) => supportedLocale.languageCode == locale.languageCode,
    );
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    // Create the appropriate locale implementation
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(LocalizationsDelegate<AppLocalizations> old) => false;

  @override
  bool operator ==(Object other) {
    if (other.runtimeType != AppLocalizations) return false;
    return this == other;
  }

  @override
  int get hashCode => runtimeType.hashCode;
}
