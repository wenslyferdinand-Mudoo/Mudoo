// cspell:disable
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../core/localization/material_locale_fallback.dart';

/// Mudoo Localization System v2.0
/// Supports 4 languages: English (en), French (fr),
/// Haitian Creole (ht), Spanish (es)
///
/// Usage:
/// ```dart
/// AppLocalizations.of(context).settings
/// ```
class AppLocalizations {
  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('fr'),
    Locale('ht'),
    Locale('es'),
  ];

  /// All delegates required by MaterialApp.localizationsDelegates
  ///
  /// MudooMaterialLocalizationsDelegate et MuduoCupertinoLocalizationsDelegate
  /// remplacent les delegates Global* pour supporter ht (Kreyòl) sans crash.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = [
    _AppLocalizationsDelegate(),
    MudooMaterialLocalizationsDelegate(),
    GlobalWidgetsLocalizations.delegate,
    MuduoCupertinoLocalizationsDelegate(),
  ];

  /// RTL language codes (ready for future Arabic/Hebrew support)
  static const Set<String> _rtlLanguages = {'ar', 'he', 'fa', 'ur'};
  static bool isRtl(String languageCode) =>
      _rtlLanguages.contains(languageCode);

  /// Delegate for the localizations
  static LocalizationsDelegate<AppLocalizations> get delegate =>
      const _AppLocalizationsDelegate();

  final Locale locale;

  AppLocalizations(this.locale);

  factory AppLocalizations.of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('en'));
  }

  static AppLocalizations? maybeOf(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  // ─── Internal lookup ────────────────────────────────────────
  String _t(String key) {
    final lang = locale.languageCode;
    return _tr[lang]?[key] ?? _tr['en']![key] ?? key;
  }

  /// Parametric translation: replaces {param} with value
  String _tp(String key, Map<String, String> params) {
    String result = _t(key);
    params.forEach((k, v) => result = result.replaceAll('{$k}', v));
    return result;
  }

  // ─── Translation table (en / fr / ht / es) ──────────────────
  static const Map<String, Map<String, String>> _tr = {
    'en': {
      'appName': 'Mudoo',
      'home': 'Home',
      'library': 'Library',
      'profile': 'Profile',
      'player': 'Player',
      'settings': 'Settings',
      'welcomeMessage': 'Welcome to Mudoo',
      'topPlayed': 'Most Played',
      'recentlyPlayed': 'Recently Played',
      'favorites': 'Favorites',
      'emptyLibrary': 'Empty Library',
      'emptyLibraryDesc':
          'Scan your device to discover\nyour entire music collection',
      'scanMusic': 'Scan my music',
      'scanning': 'Scanning...',
      'noRecentMusic': 'No recent music',
      'noTopPlayed': 'No plays recorded',
      'noFavoritesHint': 'No favorites — press \u2665 to add some',
      'rescan': 'Rescan',
      'all': 'All',
      'nowPlaying': 'Now Playing',
      'play': 'Play',
      'pause': 'Pause',
      'stop': 'Stop',
      'previous': 'Previous',
      'next': 'Next',
      'shuffle': 'Shuffle',
      'repeat': 'Repeat',
      'queue': 'Queue',
      'addToQueue': 'Add to Queue',
      'addToPlaylist': 'Add to Playlist',
      'volume': 'Volume',
      'searchMusic': 'Search your music library',
      'noMusicFound': 'No music files found',
      'scanningMusic': 'Scanning music files...',
      'loadingMetadata': 'Loading metadata...',
      'errorLoadingMetadata': 'Error loading metadata',
      'playlists': 'Playlists',
      'unknownArtist': 'Unknown Artist',
      'unknownAlbum': 'Unknown Album',
      'appearance': 'Appearance',
      'language': 'Language',
      'appLanguage': 'App language',
      'interactions': 'Interactions',
      'hapticFeedback': 'Vibration / Haptic feedback',
      'hapticFeedbackDesc': 'Vibrate on every button press',
      'systemSound': 'System sound',
      'systemSoundDesc': 'Click sound on interactions (iOS)',
      'notifications': 'Notifications',
      'pushNotifications': 'Push notifications',
      'pushNotificationsDesc': 'Receive app notifications',
      'rescanAudio': 'Rescan audio files',
      'rescanAudioDesc': 'Update the music library',
      'musicFolders': 'Music folders',
      'musicFoldersDesc': 'Configure folders to scan',
      'about': 'About',
      'aboutMudoo': 'About Mudoo',
      'discoverApp': 'Discover the app',
      'appVersion': 'App version',
      'darkTheme': 'Dark theme',
      'lightTheme': 'Light theme',
      'logout': 'Logout',
      'logoutConfirmTitle': 'Logout',
      'logoutConfirmMessage': 'Are you sure you want to logout?',
      'cancel': 'Cancel',
      'confirm': 'Confirm',
      'scanCompleted': 'Scan completed',
      'duplicatesFound': '{count} duplicates found',
      'confirmDelete': 'Confirm deletion',
      'deleteDuplicates': 'Delete duplicates',
      'kompa': 'Kompa',
      'zouk': 'Zouk',
      'worship': 'Worship',
      'gospel': 'Gospel',
      'rap': 'Rap',
      'rnb': 'R&B',
      'techno': 'Techno',
      'others': 'Others',
      'listeningHabits': 'Listening Habits',
      'quickStats': 'Quick Stats',
      'songsPlayed': 'Songs Played',
      'totalTime': 'Total Time',
      'favoriteSongs': 'Favorite Songs',
      'history': 'History',
      'connectProfile': 'Connect to access your profile',
      'personalizedExperience': 'Enjoy a personalized experience',
      'savePreferences': 'Save preferences',
      'preferencesSaved': 'Preferences saved',
      'termsOfUse': 'Terms of Use',
      'privacyPolicy': 'Privacy Policy',
      'version': 'Version',
      'downloads': 'Downloads',
      'personalData': 'Personal Data',
      'retry': 'Retry',
      'noInternetConnection': 'No internet connection',
      'error': 'Error',
      'success': 'Success',
      'lyrics': 'Lyrics',
      'lyricsUnavailable': 'Lyrics unavailable',
      'lyricsAddHint': 'Add your own lyrics via the Edit button',
      'editLabel': 'Edit',
      'share': 'Share',
      'save': 'Save',
      'editMetadata': 'Edit Metadata',
      'metadataSaved': 'Metadata saved successfully',
      'noMusic': 'No music',
      'tabGenres': 'Genres',
      'tabArtists': 'Artists',
      'tabAlbums': 'Albums',
      'searchHint': 'Search title, artist, album...',
      'emptyLibraryRescan': 'Use the Rescan button to analyze your audio files',
      'noResults': 'No results',
      'noGenresFound': 'No genres detected',
      'noGenresDesc': 'Genres will be extracted from metadata during scan',
      'noArtistsFound': 'No artists found',
      'noArtistsDesc': 'Scan your library to list artists',
      'noAlbumsFound': 'No albums detected',
      'noAlbumsDesc': 'Albums will be organized automatically',
      'sortBy': 'Sort by',
      'sortByTitle': 'Title',
      'sortByArtist': 'Artist',
      'sortByAlbum': 'Album',
      'sortByDuration': 'Duration',
      'sortByDate': 'Date added',
      'sortByYear': 'Year',
      'sortByGenre': 'Genre',
      'sortAsc': 'A \u2192 Z',
      'sortDesc': 'Z \u2192 A',
      'sortDirection': 'Direction',
      'tabStatistics': 'Statistics',
      'favoriteGenres': 'Favorite Genres',
      'badgesEarned': 'Badges Earned',
      'personalInfo': 'Personal Information',
      'privacySecurity': 'Privacy & Security',
      'account': 'Account',
      'listeningDays': 'Listening days',
      'top10MostPlayed': 'Top 10 Most Played',
      'duplicatesDetected': 'Duplicates detected',
      'scanningInProgress': 'Scanning…',
      'smartAudioPlayer': 'Smart Audio Player',
      'keyFeatures': 'Key Features',
      'appSlogan': 'Listen better.\nOrganize smartly.',
      'appSloganSub': 'Discover your music differently with Mudoo.',
      'download': 'Download',

      // i18n v2.1 — enrichissement Kreyòl
      'quickPlaylists': 'Quick Playlists',
      'recommended': 'Recommended for you',
      'listen': 'Listen',
      'musicTrack': 'Track',
      'musicListening': 'Listening',
      'libraryStyle': 'Style',
      'genre': 'Genre',
      'keepAll': 'Keep all',
      'weeklyActivity': 'Weekly activity',
      'seeAll': 'See all',
      'yourMusicUniverse': 'Your music universe',
      'basedOnYourTaste': 'Based on your taste',
      'bluetoothDevices': 'Bluetooth Devices',
      'discovering': 'Discovering…',
      'tracks': 'Tracks',
      'listenCount': 'Plays',
      'smartMix': 'Smart Mix',

      // i18n v2.2 — audio settings & UI
      'crossfade': 'Crossfade',
      'normalization': 'Normalization',
      'autoStop': 'Auto stop',
      'notificationsControls': 'Notification controls',
      'byDefault': 'By default',
      'cacheFiles': 'Cache files',
      'widgetSettings': 'Widget settings',
      'clearCache': 'Clear cache',
      'newFeatures': 'New features',
      'level': 'Level',
      'compactMode': 'Compact mode',

      // i18n v2.3 — vocabulary enrichment
      'hapticReturn': 'Haptic feedback',
      'notification': 'Notification',
      'scan': 'Scan',
      'french': 'French',
      'english': 'English',
      'spanish': 'Spanish',

      // Audio Language Detection System
      'languageLibrary': 'Language Library',
      'languageDetection': 'Language Detection',
      'analyzingLanguage': 'Analyzing language...',
      'languageAnalysisComplete': 'Language analysis complete',
      'languageCreole': 'Kreyòl',
      'languageEnglish': 'English',
      'languageFrench': 'Français',
      'languageSpanish': 'Español',
      'languageOther': 'Other',
      'languageUnknown': 'Unknown',
      'allLanguages': 'All Languages',
      'languageDistribution': 'Language Distribution',
      'tracksByLanguage': 'Tracks by Language',
      'noTracksInLanguage': 'No tracks in this language',
      'startLanguageAnalysis': 'Start Language Analysis',
      'languageAnalysisProgress': 'Language analysis progress',
      'languageConfidence': 'Language Confidence',
      'detectLanguageAutomatically': 'Detect Language Automatically',
      'equalizer': 'Equalizer',
      'equalizerMain': 'Main Equalizer',
      'equalizerReset': 'Equalizer reset',
      'tabStats': 'Stats',
      'tabHistory': 'History',
      'tabSuccess': 'Success',
      'tabEQ': 'EQ',
      'unlockedSuccess': 'Unlocked Success',
      'inProgress': 'In Progress',
      'bassBoost': 'Bass Boost',
      'virtualizer': 'Virtualizer',
      'reset': 'Reset',
      'reverb': 'Reverb',
      'amplifier': 'Amplifier',
      'audioEffects': 'Audio Effects',
      'listeningHistory': 'Listening History',
      'saveListeningHistory': 'Save listened tracks',
      'manageYourData': 'Manage your data',
      'deleteHistory': 'Delete History',
      'clearAllHistory': 'Clear all history',
      'historyDeleted': 'History deleted',

      // Playlists Screen
      'playlistRecentlyAdded': 'Recently Added',
      'playlistRecentlyPlayed': 'Recently Played',
      'playlistTopTracks': 'My Best Tracks',
      'myPlaylists': 'MY PLAYLISTS',
      'systemPlaylist': 'System playlist',
      'newPlaylist': 'New playlist',
      'createNewPlaylist': 'Create a new playlist',
      'renamePlaylist': 'Rename playlist',
      'deletePlaylist': 'Delete playlist',
      'deletePlaylistConfirm': 'Delete \u00ab{name}\u00bb permanently?',
      'rename': 'Rename',
      'delete': 'Delete',
      'playlistNameLabel': 'Playlist name',
      'playlistNameHint': 'E.g. My favorite songs',
      'playlistDescLabel': 'Description (optional)',
      'playlistDescHint': 'A short description\u2026',
      'playlistEmpty': 'Empty',
      'playlistOneSong': '1 song',
      'playlistManySongs': '{count} songs',
      'playAll': 'Play All',
      'neverPlayed': 'Never Played',
      'moreThanFiveMin': 'Over 5 min',
      'removeFromPlaylist': 'Remove from playlist',

      // About Screen
      'featurePlayer': 'Fast and powerful audio player',
      'featureBackground': 'Smooth background playback',
      'featureClassification':
          'Smart classification by genres and music languages',
      'featureStats':
          'Personal listening statistics (most played, recent, favorites)',
      'featureEdit': 'Edit music info (title, artist, cover, details)',
      'featureModernUI': 'Modern and intuitive interface',
      'featureMultiLanguage':
          'Multilingual: Kr\u00e8y\u00f2l / Fran\u00e7ais / English / Espa\u00f1ol',
      'featureNavigation': 'Simple and organized navigation',
      'aboutDesc1':
          'Mudoo is a next-generation smart audio player designed to transform the way you listen to and organize your music. More than just a music player, Mudoo automatically analyzes, classifies, and personalizes your audio library to deliver a modern, fluid, and immersive listening experience.',
      'aboutDesc2':
          'Thanks to its smart engine, the app scans audio files on your device and automatically extracts essential information such as title, artist, album, and cover. Your music is then organized by language, musical style, and listening preferences.',
      'aboutDesc3':
          'Mudoo adapts to your habits. The app tracks your listening statistics, identifies your favorite tracks, shows the most played music, and preserves your history so you can easily find what you love to listen to.',
    },
    'fr': {
      'appName': 'Mudoo',
      'home': 'Accueil',
      'library': 'Biblioth\u00e8que',
      'profile': 'Profil',
      'player': 'Lecteur',
      'settings': 'Param\u00e8tres',
      'welcomeMessage': 'Bienvenue sur Mudoo',
      'topPlayed': 'Top \u00e9cout\u00e9es',
      'recentlyPlayed': 'R\u00e9cemment \u00e9cout\u00e9',
      'favorites': 'Favoris',
      'emptyLibrary': 'Biblioth\u00e8que vide',
      'emptyLibraryDesc':
          'Scannez votre appareil pour d\u00e9couvrir\ntoute votre collection musicale',
      'scanMusic': 'Scanner ma musique',
      'scanning': 'Scan en cours...',
      'noRecentMusic': 'Aucune musique r\u00e9cente',
      'noTopPlayed': 'Aucune \u00e9coute enregistr\u00e9e',
      'noFavoritesHint':
          'Aucun favori \u2014 appuyez sur \u2665 pour en ajouter',
      'rescan': 'Rescanner',
      'all': 'Tous',
      'nowPlaying': 'En lecture',
      'play': 'Lecture',
      'pause': 'Pause',
      'stop': 'Arr\u00eat',
      'previous': 'Pr\u00e9c\u00e9dent',
      'next': 'Suivant',
      'shuffle': 'Al\u00e9atoire',
      'repeat': 'R\u00e9p\u00e9ter',
      'queue': "File d'attente",
      'addToQueue': "Ajouter à la file d'attente",
      'addToPlaylist': 'Ajouter \u00e0 une playlist',
      'volume': 'Volume',
      'searchMusic': 'Rechercher votre biblioth\u00e8que musicale',
      'noMusicFound': 'Aucun fichier music trouv\u00e9',
      'scanningMusic': 'Scan des fichiers music...',
      'loadingMetadata': 'Chargement des m\u00e9tadonn\u00e9es...',
      'errorLoadingMetadata': 'Erreur de chargement des m\u00e9tadonn\u00e9es',
      'playlists': 'Playlists',
      'unknownArtist': 'Artiste inconnu',
      'unknownAlbum': 'Album inconnu',
      'appearance': 'Apparence',
      'language': 'Langue',
      'appLanguage': "Langue de l'application",
      'interactions': 'Interactions',
      'hapticFeedback': 'Vibration / Retour haptique',
      'hapticFeedbackDesc': 'Vibration \u00e0 chaque appui sur un bouton',
      'systemSound': 'Son syst\u00e8me',
      'systemSoundDesc': 'Son de clic \u00e0 chaque interaction (iOS)',
      'notifications': 'Notifications',
      'pushNotifications': 'Notifications push',
      'pushNotificationsDesc': "Recevoir des notifications de l'application",
      'rescanAudio': 'Rescanner les fichiers audio',
      'rescanAudioDesc': 'Mettre \u00e0 jour la biblioth\u00e8que musicale',
      'musicFolders': 'Dossiers de musique',
      'musicFoldersDesc': 'Configurer les dossiers \u00e0 scanner',
      'about': '\u00c0 propos',
      'aboutMudoo': '\u00c0 propos de Mudoo',
      'discoverApp': 'D\u00e9couvrez l\'application',
      'appVersion': 'Version de l\'application',
      'darkTheme': 'Th\u00e8me sombre',
      'lightTheme': 'Th\u00e8me clair',
      'logout': 'D\u00e9connexion',
      'logoutConfirmTitle': 'D\u00e9connexion',
      'logoutConfirmMessage': 'Voulez-vous vous d\u00e9connecter\u00a0?',
      'cancel': 'Annuler',
      'confirm': 'Confirmer',
      'scanCompleted': 'Scan termin\u00e9',
      'duplicatesFound': '{count} doublons trouv\u00e9s',
      'confirmDelete': 'Confirmer la suppression',
      'deleteDuplicates': 'Supprimer les doublons',
      'kompa': 'Kompa',
      'zouk': 'Zouk',
      'worship': 'Gospel',
      'gospel': 'Gospel',
      'rap': 'Rap',
      'rnb': 'R&B',
      'techno': 'Techno',
      'others': 'Autres',
      'listeningHabits': "Habitudes d'écoute",
      'quickStats': 'Statistiques rapides',
      'songsPlayed': 'Morceaux écoutés',
      'totalTime': 'Durée totale',
      'favoriteSongs': 'Chansons favorites',
      'history': 'Historique',
      'connectProfile': 'Connectez-vous pour accéder à votre profil',
      'personalizedExperience': 'Profitez d\'une expérience personnalisée',
      'savePreferences': 'Sauvegarder les préférences',
      'preferencesSaved': 'Préférences sauvegardées',
      'termsOfUse': 'Conditions d\'utilisation',
      'privacyPolicy': 'Politique de confidentialité',
      'version': 'Version',
      'downloads': 'T\u00e9l\u00e9chargements',
      'personalData': 'Donn\u00e9es personnelles',
      'retry': 'R\u00e9essayer',
      'noInternetConnection': 'Pas de connexion internet',
      'error': 'Erreur',
      'success': 'Succ\u00e8s',
      'lyrics': 'Paroles',
      'lyricsUnavailable': 'Paroles non disponibles',
      'lyricsAddHint': 'Ajoutez vos paroles via le bouton \u00c9diter',
      'editLabel': '\u00c9diter',
      'share': 'Partager',
      'save': 'Sauvegarder',
      'editMetadata': '\u00c9diter les m\u00e9tadonn\u00e9es',
      'metadataSaved':
          'M\u00e9tadonn\u00e9es sauvegard\u00e9es avec succ\u00e8s',
      'noMusic': 'Aucune musique',
      'tabGenres': 'Genres',
      'tabArtists': 'Artistes',
      'tabAlbums': 'Albums',
      'searchHint': 'Rechercher titre, artiste, album...',
      'emptyLibraryRescan':
          'Utilisez le bouton Rescanner pour analyser vos fichiers audio',
      'noResults': 'Aucun r\u00e9sultat',
      'noGenresFound': 'Aucun genre d\u00e9tect\u00e9',
      'noGenresDesc':
          'Les genres seront extraits des m\u00e9tadonn\u00e9es lors du scan',
      'noArtistsFound': 'Aucun artiste trouv\u00e9',
      'noArtistsDesc':
          'Scannez votre biblioth\u00e8que pour lister les artistes',
      'noAlbumsFound': 'Aucun album d\u00e9tect\u00e9',
      'noAlbumsDesc': 'Les albums seront organis\u00e9s automatiquement',
      'sortBy': 'Trier par',
      'sortByTitle': 'Titre',
      'sortByArtist': 'Artiste',
      'sortByAlbum': 'Album',
      'sortByDuration': 'Dur\u00e9e',
      'sortByDate': "Date d'ajout",
      'sortByYear': 'Ann\u00e9e',
      'sortByGenre': 'Genre',
      'sortAsc': 'A \u2192 Z',
      'sortDesc': 'Z \u2192 A',
      'sortDirection': 'Direction',
      'tabStatistics': 'Statistiques',
      'favoriteGenres': 'Genres pr\u00e9f\u00e9r\u00e9s',
      'badgesEarned': 'Badges obtenus',
      'personalInfo': 'Informations personnelles',
      'privacySecurity': 'Confidentialit\u00e9 et s\u00e9curit\u00e9',
      'account': 'Compte',
      'listeningDays': "Jours d'écoute",
      'top10MostPlayed': 'Top 10 des plus \u00e9cout\u00e9es',
      'duplicatesDetected': 'Doublons détectés',
      'scanningInProgress': 'Scan en cours\u2026',
      'smartAudioPlayer': 'Lecteur audio intelligent',
      'keyFeatures': 'Fonctionnalit\u00e9s principales',
      'appSlogan': '\u00c9coutez mieux.\nOrganisez intelligemment.',
      'appSloganSub': 'Découvrez votre musique autrement avec Mudoo.',
      'download': 'Télécharger',

      // i18n v2.1 — enrichissement Kreyòl
      'quickPlaylists': 'Listes rapides',
      'recommended': 'Recommandé pour vous',
      'listen': 'Écouter',
      'musicTrack': 'Morceau',
      'musicListening': "D'écoute",
      'libraryStyle': 'Style',
      'genre': 'Genre',
      'keepAll': 'Tout garder',
      'weeklyActivity': 'Activité hebdomadaire',
      'seeAll': 'Voir tout',
      'yourMusicUniverse': 'Votre univers musical',
      'basedOnYourTaste': 'Basé sur vos goûts',
      'bluetoothDevices': 'Appareils Bluetooth',
      'discovering': 'Découverte…',
      'tracks': 'Morceaux',
      'listenCount': 'Écoutes',
      'smartMix': 'Smart Mix',

      // i18n v2.2 — audio settings & UI
      'crossfade': 'Fondu enchaîné',
      'normalization': 'Normalisation',
      'autoStop': 'Arrêt automatique',
      'notificationsControls': 'Contrôles notifications',
      'byDefault': 'Par défaut',
      'cacheFiles': 'Fichiers cache',
      'widgetSettings': 'Paramètres de Widgets',
      'clearCache': 'Vider le cache',
      'newFeatures': 'Nouveautés',
      'level': 'Niveau',
      'compactMode': 'Mode compact',

      // i18n v2.3 — vocabulary enrichment
      'hapticReturn': 'Retour haptique',
      'notification': 'Notification',
      'scan': 'Scanner',
      'french': 'Français',
      'english': 'Anglais',
      'spanish': 'Espagnol',

      // Audio Language Detection System
      'languageLibrary': 'Bibliothèque de Langues',
      'languageDetection': 'Détection de Langue',
      'analyzingLanguage': 'Analyse de la langue...',
      'languageAnalysisComplete': 'Analyse linguistique terminée',
      'languageCreole': 'Kreyòl',
      'languageEnglish': 'Anglais',
      'languageFrench': 'Français',
      'languageSpanish': 'Español',
      'languageOther': 'Autre',
      'languageUnknown': 'Inconnu',
      'allLanguages': 'Toutes les Langues',
      'languageDistribution': 'Distribution des Langues',
      'tracksByLanguage': 'Pistes par Langue',
      'noTracksInLanguage': 'Aucune piste dans cette langue',
      'startLanguageAnalysis': 'Démarrer l\'Analyse Linguistique',
      'languageAnalysisProgress': 'Progression de l\'analyse linguistique',
      'languageConfidence': 'Confiance Linguistique',
      'detectLanguageAutomatically': 'Détecter la Langue Automatiquement',
      'equalizer': 'Égaliseur',
      'equalizerMain': 'Égaliseur Principal',
      'equalizerReset': 'Égaliseur réinitialisé',
      'tabStats': 'Stats',
      'tabHistory': 'Historique',
      'tabSuccess': 'Succès',
      'tabEQ': 'EQ',
      'unlockedSuccess': 'Succès débloqués',
      'inProgress': 'En progression',
      'bassBoost': 'Bass Boost',
      'virtualizer': 'Virtualizer',
      'reset': 'Réinitialiser',
      'reverb': 'Réverbération',
      'amplifier': 'Amplificateur',
      'audioEffects': 'Effets Audio',
      'listeningHistory': 'Historique d\'écoute',
      'saveListeningHistory': 'Enregistrer les pistes écoutées',
      'manageYourData': 'Voir et gérer vos données',
      'deleteHistory': 'Supprimer l\'historique',
      'clearAllHistory': 'Effacer tout l\'historique',
      'historyDeleted': 'Historique supprim\u00e9',

      // Playlists Screen
      'playlistRecentlyAdded': 'Ajout\u00e9es en dernier',
      'playlistRecentlyPlayed': '\u00c9cout\u00e9es en dernier',
      'playlistTopTracks': 'Mes meilleurs morceaux',
      'myPlaylists': 'MES PLAYLISTS',
      'systemPlaylist': 'Playlist syst\u00e8me',
      'newPlaylist': 'Nouvelle playlist',
      'createNewPlaylist': 'Cr\u00e9er une nouvelle playlist',
      'renamePlaylist': 'Renommer la playlist',
      'deletePlaylist': 'Supprimer la playlist',
      'deletePlaylistConfirm':
          'Supprimer \u00ab{name}\u00bb d\u00e9finitivement\u00a0?',
      'rename': 'Renommer',
      'delete': 'Supprimer',
      'playlistNameLabel': 'Nom de la playlist',
      'playlistNameHint': 'Ex\u00a0: Mes chansons pr\u00e9f\u00e9r\u00e9es',
      'playlistDescLabel': 'Description (optionnel)',
      'playlistDescHint': 'Une courte description\u2026',
      'playlistEmpty': 'Vide',
      'playlistOneSong': '1 chanson',
      'playlistManySongs': '{count} chansons',
      'playAll': 'Tout lire',
      'neverPlayed': 'Jamais \u00e9cout\u00e9',
      'moreThanFiveMin': 'Plus de 5 min',
      'removeFromPlaylist': 'Retirer de la playlist',

      // About Screen
      'featurePlayer': 'Lecteur audio rapide et performant',
      'featureBackground': 'Lecture en arri\u00e8re-plan fluide',
      'featureClassification':
          'Classement intelligent par genres et langues musicales',
      'featureStats':
          'Statistiques d\u2019\u00e9coute personnelles (titres les plus jou\u00e9s, r\u00e9cents, favoris)',
      'featureEdit':
          'Modification des informations musicales (titre, artiste, cover, d\u00e9tails)',
      'featureModernUI': 'Interface moderne et intuitive',
      'featureMultiLanguage':
          'Exp\u00e9rience multilingue\u00a0: Kr\u00e8y\u00f2l / Fran\u00e7ais / English / Espa\u00f1ol',
      'featureNavigation': 'Navigation simple et organis\u00e9e',
      'aboutDesc1':
          'Mudoo est un lecteur audio intelligent nouvelle g\u00e9n\u00e9ration con\u00e7u pour transformer la mani\u00e8re dont vous \u00e9coutez et organisez votre musique. Plus qu\u2019un simple lecteur musical, Mudoo analyse, classe et personnalise automatiquement votre biblioth\u00e8que audio pour offrir une exp\u00e9rience d\u2019\u00e9coute moderne, fluide et immersive.',
      'aboutDesc2':
          'Gr\u00e2ce \u00e0 son moteur intelligent, l\u2019application scanne les fichiers audio pr\u00e9sents sur votre appareil et extrait automatiquement les informations essentielles comme le titre, l\u2019artiste, l\u2019album et la couverture. Votre musique est ensuite organis\u00e9e de mani\u00e8re claire par langue, style musical et pr\u00e9f\u00e9rences d\u2019\u00e9coute.',
      'aboutDesc3':
          'Mudoo s\u2019adapte \u00e0 vos habitudes. L\u2019application suit vos statistiques d\u2019\u00e9coute, identifie vos morceaux favoris, affiche les musiques les plus jou\u00e9es et conserve votre historique pour vous permettre de retrouver facilement ce que vous aimez \u00e9couter.',
    },
    'ht': {
      'appName': 'Mudoo',
      'home': 'Ak\u00e8y',
      'library': 'Bibliyot\u00e8k',
      'profile': 'Pwofil',
      'player': 'Lekt\u00e8',
      'settings': 'Param\u00e8t',
      'welcomeMessage': 'Byenveni nan Mudoo',
      'topPlayed': 'Pi plis koute',
      'recentlyPlayed': 'D\u00e8ny\u00e8man koute',
      'favorites': 'Favori',
      'emptyLibrary': 'Bibliyot\u00e8k vid',
      'emptyLibraryDesc':
          'Eskane apar\u00e8y ou pou dekouvri\nkol\u00e8ksyon mizik ou a',
      'scanMusic': 'Eskane mizik mwen',
      'scanning': 'Eskan ap f\u00e8t...',
      'noRecentMusic': 'Pa gen mizik resan',
      'noTopPlayed': 'Pa gen koute anrejistre',
      'noFavoritesHint': 'Pa gen favori \u2014 peze \u2665 pou ajoute',
      'rescan': 'Eskane ank\u00f2',
      'all': 'Tout',
      'nowPlaying': 'Ap jwe kounye a',
      'play': 'Jwe',
      'pause': 'Poz',
      'stop': 'Kanpe',
      'previous': 'Anvan',
      'next': 'Apr\u00e8',
      'shuffle': 'Melanje',
      'repeat': 'Repete',
      'queue': 'Dosye',
      'addToQueue': 'Ajoute nan dosye',
      'addToPlaylist': 'Ajoute nan playlist',
      'volume': 'Volim',
      'searchMusic': 'Ch\u00e8che nan bibliyot\u00e8k mizik ou',
      'noMusicFound': 'Pa jwenn fich\u00e8 mizik',
      'scanningMusic': 'Ap eskane fich\u00e8 mizik...',
      'loadingMetadata': 'Chajman metadata...',
      'errorLoadingMetadata': 'Er\u00e8 nan chajman metadata',
      'playlists': 'Playlist',
      'unknownArtist': 'Atis enkoni',
      'unknownAlbum': 'Album enkoni',
      'appearance': 'Aparans',
      'language': 'Lang',
      'appLanguage': 'Lang aplikasyon an',
      'interactions': 'Ent\u00e8raksyon',
      'hapticFeedback': 'Vibrasyon / Retou haptik',
      'hapticFeedbackDesc': 'Vibre ch\u00e8k fwa ou peze yon bouton',
      'systemSound': 'Son sist\u00e8m',
      'systemSoundDesc': 'Son klik pou ch\u00e8k ent\u00e8raksyon (iOS)',
      'notifications': 'Notifikasyon',
      'pushNotifications': 'Notifikasyon push',
      'pushNotificationsDesc': 'Resevwa notifikasyon aplikasyon',
      'rescanAudio': 'Eskane fich\u00e8 odyo ank\u00f2',
      'rescanAudioDesc': 'Mete bibliyot\u00e8k mizik a ajou',
      'musicFolders': 'Dosye mizik',
      'musicFoldersDesc': 'Konfigure dosye pou eskane',
      'about': 'Kons\u00e8nan',
      'aboutMudoo': 'Kons\u00e8nan Mudoo',
      'discoverApp': 'Dekouvri aplikasyon an',
      'appVersion': 'V\u00e8syon aplikasyon',
      'darkTheme': 'T\u00e8m nwa',
      'lightTheme': 'T\u00e8m kl\u00e8',
      'logout': 'Dekonekte',
      'logoutConfirmTitle': 'Dekonekte',
      'logoutConfirmMessage': 'Ou vle dekonekte?',
      'cancel': 'Anile',
      'confirm': 'Konfime',
      'scanCompleted': 'Eskan an fini',
      'duplicatesFound': '{count} doublon jwenn',
      'confirmDelete': 'Konfime sipresy\u00f2n',
      'deleteDuplicates': 'Efase doublon yo',
      'kompa': 'Konpa',
      'zouk': 'Zouk',
      'worship': 'Lwanj',
      'gospel': 'Levanjil',
      'rap': 'Rap',
      'rnb': 'R&B',
      'techno': 'Tekno',
      'others': 'L\u00f2t',
      'listeningHabits': 'Abitid koute',
      'quickStats': 'Estatistik rapid',
      'songsPlayed': 'Chante koute',
      'totalTime': 'Tan total',
      'favoriteSongs': 'Chante favori',
      'history': 'Istwa',
      'connectProfile': 'Konekte pou jwenn pwofil ou',
      'personalizedExperience': 'Jwi yon eksperyans p\u00e8sonalize',
      'savePreferences': 'Sove preferans',
      'preferencesSaved': 'Preferans sovgade',
      'termsOfUse': 'Kondisyon itilizasyon',
      'privacyPolicy': 'Politik konfidansyalite',
      'version': 'V\u00e8syon',
      'downloads': 'Telechajman',
      'personalData': 'Done p\u00e8son\u00e8l',
      'retry': 'Eseye ank\u00f2',
      'noInternetConnection': 'Pa gen koneksyon ent\u00e8n\u00e8t',
      'error': 'Er\u00e8',
      'success': 'Sikst\u00e8',
      'lyrics': 'Paw\u00f2l',
      'lyricsUnavailable': 'Paw\u00f2l pa disponib',
      'lyricsAddHint': 'Ajoute paw\u00f2l ou yo ak bouton \u00c9dite a',
      'editLabel': 'Edite',
      'share': 'Pataje',
      'save': 'Sove',
      'editMetadata': 'Edite metadonnen',
      'metadataSaved': 'Metadonnen sove av\u00e8k sikst\u00e8',
      'noMusic': 'Pa gen mizik',
      'tabGenres': 'Kalite',
      'tabArtists': 'Atis',
      'tabAlbums': 'Alb\u00f2m',
      'searchHint': 'Ch\u00e8che tit, atis, alb\u00f2m...',
      'emptyLibraryRescan':
          'Itilize bouton Reskan pou analize fich\u00e8 odyo ou',
      'noResults': 'Pa gen rezilta',
      'noGenresFound': 'Pa gen kalite detekte',
      'noGenresDesc':
          'Kalite yo pral ekstr\u00e8 nan metadonnen pandan eskan\u00e8',
      'noArtistsFound': 'Pa gen atis jwenn',
      'noArtistsDesc': 'Eskan\u00e8 bibliyot\u00e8k ou pou liste atis yo',
      'noAlbumsFound': 'Pa gen alb\u00f2m detekte',
      'noAlbumsDesc': 'Alb\u00f2m yo pral \u00f2ganize otomatikman',
      'sortBy': 'Trie pa',
      'sortByTitle': 'Tit',
      'sortByArtist': 'Atis',
      'sortByAlbum': 'Alb\u00f2m',
      'sortByDuration': 'Dire',
      'sortByDate': 'Dat ajoute',
      'sortByYear': 'Ane',
      'sortByGenre': 'Kalite',
      'sortAsc': 'A \u2192 Z',
      'sortDesc': 'Z \u2192 A',
      'sortDirection': 'Direksyon',
      'tabStatistics': 'Estatistik',
      'favoriteGenres': 'Kalite prefere',
      'badgesEarned': 'Baj ou genyen',
      'personalInfo': 'Enf\u00f2masyon p\u00e8son\u00e8l',
      'privacySecurity': 'Konfidansyalite ak sekirite',
      'account': 'Kont',
      'listeningDays': 'Jou koute',
      'top10MostPlayed': 'Top 10 Pi Koute',
      'duplicatesDetected': 'Doublon detekte',
      'scanningInProgress': 'Eskanè ap fèt…',
      'smartAudioPlayer': 'Lektè odyo entèlijan',
      'keyFeatures': 'Fonksyon prensipal',
      'appSlogan': 'Koute pi byen.\nOganize avèk entelijans.',
      'appSloganSub': 'Dekouvri mizik ou yon lòt fason ak Mudoo.',
      'download': 'Telechaje',

      // i18n v2.1 — enrichissement Kreyòl
      'quickPlaylists': 'Lis lekti rapid',
      'recommended': 'Rekòmande pou ou',
      'listen': 'Koute',
      'musicTrack': 'Mizik',
      'musicListening': 'Koute',
      'libraryStyle': 'Stil',
      'genre': 'Jan',
      'keepAll': 'Tout rete tout',
      'weeklyActivity': 'Aktivite chak semèn',
      'seeAll': 'Wè tout',
      'yourMusicUniverse': 'Linivè mizikal ou',
      'basedOnYourTaste': 'Dapre gou ou',
      'bluetoothDevices': 'Aparèy Bluetooth',
      'discovering': 'Dekouvwit…',
      'tracks': 'Chante',
      'listenCount': 'Jwe',
      'smartMix': 'Smart Mix',

      // i18n v2.2 — audio settings & UI
      'crossfade': 'Fondi an chèn',
      'normalization': 'Nòmalizasyon',
      'autoStop': 'Arè otomatik',
      'notificationsControls': 'Kontwòl notifikasyon',
      'byDefault': 'Pa defo',
      'cacheFiles': 'Fichye kache',
      'widgetSettings': 'Anviwònman Widgets',
      'clearCache': 'Vide kachèt la',
      'newFeatures': 'Nouvo bagay',
      'level': 'Nivo',
      'compactMode': 'Mòd konpak',

      // i18n v2.3 — vocabulary enrichment
      'hapticReturn': 'Retou Aptik',
      'notification': 'Notifikasyon',
      'scan': 'Eskane',
      'french': 'Fransè',
      'english': 'Anglè',
      'spanish': 'Espanyòl',

      // Audio Language Detection System
      'languageLibrary': 'Bibliyotèk Lang',
      'languageDetection': 'Deteksyon Lang',
      'analyzingLanguage': 'Analiz lang ap fèt...',
      'languageAnalysisComplete': 'Analiz lang terimine',
      'languageCreole': 'Kreyòl',
      'languageEnglish': 'Anglè',
      'languageFrench': 'Fransè',
      'languageSpanish': 'Espanyòl',
      'languageOther': 'Lòt',
      'languageUnknown': 'Enkon',
      'allLanguages': 'Tout Lang',
      'languageDistribution': 'Distribyisyon Lang',
      'tracksByLanguage': 'Pist pa Lang',
      'noTracksInLanguage': 'Pa gen pist nan lang sa',
      'startLanguageAnalysis': 'Kòmanse Analiz Lang',
      'languageAnalysisProgress': 'Pwogrès analiz lang',
      'languageConfidence': 'Konfyans Lang',
      'detectLanguageAutomatically': 'Detekte Lang Otomatikman',
      'equalizer': 'Egalizè',
      'equalizerMain': 'Egalizè Prensipal',
      'equalizerReset': 'Egalizè reyajiste',
      'tabStats': 'Estatistik',
      'tabHistory': 'Istwa',
      'tabSuccess': 'Siksè',
      'tabEQ': 'EQ',
      'unlockedSuccess': 'Siksè deblòke',
      'inProgress': 'An pwogrè',
      'bassBoost': 'Bass Boost',
      'virtualizer': 'Virtualizer',
      'reset': 'Reyajiste',
      'reverb': 'Revèb',
      'amplifier': 'Anplifikatè',
      'audioEffects': 'Efè Odyo',
      'listeningHistory': 'Istorik koute',
      'saveListeningHistory': 'Anrejistre chante yo koute',
      'manageYourData': 'Gere done ou',
      'deleteHistory': 'Efase istorik la',
      'clearAllHistory': 'Efase tout istwa a',
      'historyDeleted': 'Istwa efase',

      // Playlists Screen
      'playlistRecentlyAdded': 'Ajoute d\u00e8ny\u00e8man',
      'playlistRecentlyPlayed': 'Koute d\u00e8ny\u00e8man',
      'playlistTopTracks': 'Pi bon m\u00f2so mwen',
      'myPlaylists': 'PLAYLIST MWEN',
      'systemPlaylist': 'Playlist sist\u00e8m',
      'newPlaylist': 'Nouvo playlist',
      'createNewPlaylist': 'Kreye yon nouvo playlist',
      'renamePlaylist': 'Chanje non playlist',
      'deletePlaylist': 'Efase playlist',
      'deletePlaylistConfirm': 'Efase \u00ab{name}\u00bb pou toujou\u00a0?',
      'rename': 'Chanje non',
      'delete': 'Efase',
      'playlistNameLabel': 'Non playlist',
      'playlistNameHint': 'Egz: Chante mwen renmen',
      'playlistDescLabel': 'Deskripsyon (opsyon\u00e8l)',
      'playlistDescHint': 'Yon ti deskripsyon\u2026',
      'playlistEmpty': 'Vid',
      'playlistOneSong': '1 chante',
      'playlistManySongs': '{count} chante',
      'playAll': 'Jwe tout',
      'neverPlayed': 'Jamais koute',
      'moreThanFiveMin': 'Plis de 5 min',
      'removeFromPlaylist': 'Retire nan playlist',

      // About Screen
      'featurePlayer': 'Lekt\u00e8 odyo rapid ak p\u00e8fom\u00e0n',
      'featureBackground': 'Lekti ary\u00e8-plan fliy',
      'featureClassification':
          'Klasifikasyon entèlijan pa kalite ak lang mizik',
      'featureStats': 'Estatistik koute p\u00e8sonèl (pi jwe, resan, favori)',
      'featureEdit': 'Edite enfòmasyon mizik (tit, atis, kouvèti, detay)',
      'featureModernUI': 'Entèfas modèn ak entyitif',
      'featureMultiLanguage':
          'Eksperyans miltilanng: Kreyòl / Français / English / Español',
      'featureNavigation': 'Navigasyon senp ak òganize',
      'aboutDesc1':
          'Mudoo se yon lektè odyo entèlijan nouvo jenerasyon ki fèt pou chanje fason ou koute ak òganize mizik ou. Pi plis pase yon senp lektè mizik, Mudoo analize, klase ak pèsonalize bibliyotèk odyo ou otomatikman pou ofri yon eksperyans koute modèn, fliy ak imersan.',
      'aboutDesc2':
          'Grasa motè entèlijan li, aplikasyon an eskane fichye odyo sou aparèy ou ak ekstrè enfòmasyon esansyèl otomatikman tankou tit, atis, albòm ak kouvèti. Mizik ou answit òganize klaèman pa lang, stil mizik ak preferans koute.',
      'aboutDesc3':
          'Mudoo adapte nan abitid ou. Aplikasyon an swiv estatistik koute ou, idantifye mòso favori ou, montre mizik ki pi koute yo ak kenbe istwa ou pou ou ka jwenn fasil sa ou renmen koute.',
    },
    'es': {
      'appName': 'Mudoo',
      'home': 'Inicio',
      'library': 'Biblioteca',
      'profile': 'Perfil',
      'player': 'Reproductor',
      'settings': 'Configuraci\u00f3n',
      'welcomeMessage': 'Bienvenido a Mudoo',
      'topPlayed': 'M\u00e1s escuchadas',
      'recentlyPlayed': 'Escuchadas recientemente',
      'favorites': 'Favoritos',
      'emptyLibrary': 'Biblioteca vac\u00eda',
      'emptyLibraryDesc':
          'Escanea tu dispositivo para descubrir\ntoda tu colecci\u00f3n musical',
      'scanMusic': 'Escanear mi m\u00fasica',
      'scanning': 'Escaneando...',
      'noRecentMusic': 'Sin m\u00fasica reciente',
      'noTopPlayed': 'Sin reproducciones registradas',
      'noFavoritesHint': 'Sin favoritos \u2014 pulsa \u2665 para agregar',
      'rescan': 'Re-escanear',
      'all': 'Todos',
      'nowPlaying': 'Reproduciendo ahora',
      'play': 'Reproducir',
      'pause': 'Pausa',
      'stop': 'Detener',
      'previous': 'Anterior',
      'next': 'Siguiente',
      'shuffle': 'Aleatorio',
      'repeat': 'Repetir',
      'queue': 'Cola',
      'addToQueue': 'Agregar a la cola',
      'addToPlaylist': 'Agregar a playlist',
      'volume': 'Volumen',
      'searchMusic': 'Buscar en tu biblioteca musical',
      'noMusicFound': 'No se encontraron archivos de m\u00fasica',
      'scanningMusic': 'Escaneando archivos de m\u00fasica...',
      'loadingMetadata': 'Cargando metadatos...',
      'errorLoadingMetadata': 'Error al cargar metadatos',
      'playlists': 'Playlists',
      'unknownArtist': 'Artista desconocido',
      'unknownAlbum': '\u00c1lbum desconocido',
      'appearance': 'Apariencia',
      'language': 'Idioma',
      'appLanguage': 'Idioma de la aplicaci\u00f3n',
      'interactions': 'Interacciones',
      'hapticFeedback': 'Vibraci\u00f3n / Retroalimentaci\u00f3n h\u00e1ptica',
      'hapticFeedbackDesc': 'Vibrar en cada pulsaci\u00f3n de bot\u00f3n',
      'systemSound': 'Sonido del sistema',
      'systemSoundDesc': 'Sonido de clic en cada interacci\u00f3n (iOS)',
      'notifications': 'Notificaciones',
      'pushNotifications': 'Notificaciones push',
      'pushNotificationsDesc': 'Recibir notificaciones de la aplicaci\u00f3n',
      'rescanAudio': 'Re-escanear archivos de audio',
      'rescanAudioDesc': 'Actualizar la biblioteca musical',
      'musicFolders': 'Carpetas de m\u00fasica',
      'musicFoldersDesc': 'Configurar las carpetas a escanear',
      'about': 'Acerca de',
      'aboutMudoo': 'Acerca de Mudoo',
      'discoverApp': 'Descubre la aplicaci\u00f3n',
      'appVersion': 'Versi\u00f3n de la aplicaci\u00f3n',
      'darkTheme': 'Tema oscuro',
      'lightTheme': 'Tema claro',
      'logout': 'Cerrar sesi\u00f3n',
      'logoutConfirmTitle': 'Cerrar sesi\u00f3n',
      'logoutConfirmMessage': '\u00bfSeguro que quieres cerrar sesi\u00f3n?',
      'cancel': 'Cancelar',
      'confirm': 'Confirmar',
      'scanCompleted': 'Escaneo completado',
      'duplicatesFound': '{count} duplicados encontrados',
      'confirmDelete': 'Confirmar eliminaci\u00f3n',
      'deleteDuplicates': 'Eliminar duplicados',
      'kompa': 'Kompa',
      'zouk': 'Zouk',
      'worship': 'Adoraci\u00f3n',
      'gospel': 'Gospel',
      'rap': 'Rap',
      'rnb': 'R&B',
      'techno': 'Techno',
      'others': 'Otros',
      'listeningHabits': 'H\u00e1bitos de escucha',
      'quickStats': 'Estad\u00edsticas r\u00e1pidas',
      'songsPlayed': 'Canciones escuchadas',
      'totalTime': 'Tiempo total',
      'favoriteSongs': 'Canciones favoritas',
      'history': 'Historial',
      'connectProfile': 'Con\u00e9ctate para acceder a tu perfil',
      'personalizedExperience': 'Disfruta una experiencia personalizada',
      'savePreferences': 'Guardar preferencias',
      'preferencesSaved': 'Preferencias guardadas',
      'termsOfUse': 'T\u00e9rminos de uso',
      'privacyPolicy': 'Pol\u00edtica de privacidad',
      'version': 'Versi\u00f3n',
      'downloads': 'Descargas',
      'personalData': 'Datos personales',
      'retry': 'Reintentar',
      'noInternetConnection': 'Sin conexi\u00f3n a internet',
      'error': 'Error',
      'success': '\u00c9xito',
      'lyrics': 'Letras',
      'lyricsUnavailable': 'Letras no disponibles',
      'lyricsAddHint': 'Añade tus letras con el botón Editar',
      'editLabel': 'Editar',
      'share': 'Compartir',
      'save': 'Guardar',
      'editMetadata': 'Editar metadatos',
      'metadataSaved': 'Metadatos guardados con \u00e9xito',
      'noMusic': 'Sin m\u00fasica',
      'tabGenres': 'G\u00e9neros',
      'tabArtists': 'Artistas',
      'tabAlbums': '\u00c1lbumes',
      'searchHint': 'Buscar t\u00edtulo, artista, \u00e1lbum...',
      'emptyLibraryRescan':
          'Use el bot\u00f3n Reescanear para analizar sus archivos de audio',
      'noResults': 'Sin resultados',
      'noGenresFound': 'No se detectaron g\u00e9neros',
      'noGenresDesc':
          'Los g\u00e9neros se extraer\u00e1n de los metadatos durante el escaneo',
      'noArtistsFound': 'No se encontraron artistas',
      'noArtistsDesc': 'Escanee su biblioteca para listar artistas',
      'noAlbumsFound': 'No se detectaron \u00e1lbumes',
      'noAlbumsDesc':
          'Los \u00e1lbumes se organizar\u00e1n autom\u00e1ticamente',
      'sortBy': 'Ordenar por',
      'sortByTitle': 'T\u00edtulo',
      'sortByArtist': 'Artista',
      'sortByAlbum': '\u00c1lbum',
      'sortByDuration': 'Duraci\u00f3n',
      'sortByDate': 'Fecha a\u00f1adida',
      'sortByYear': 'A\u00f1o',
      'sortByGenre': 'G\u00e9nero',
      'sortAsc': 'A \u2192 Z',
      'sortDesc': 'Z \u2192 A',
      'sortDirection': 'Direcci\u00f3n',
      'tabStatistics': 'Estad\u00edsticas',
      'favoriteGenres': 'G\u00e9neros favoritos',
      'badgesEarned': 'Insignias obtenidas',
      'personalInfo': 'Informaci\u00f3n personal',
      'privacySecurity': 'Privacidad y seguridad',
      'account': 'Cuenta',
      'listeningDays': 'D\u00edas de escucha',
      'top10MostPlayed': 'Top 10 m\u00e1s escuchadas',
      'duplicatesDetected': 'Duplicados detectados',
      'scanningInProgress': 'Escaneando\u2026',
      'smartAudioPlayer': 'Reproductor de audio inteligente',
      'keyFeatures': 'Caracter\u00edsticas principales',
      'appSlogan': 'Escucha mejor.\nOrganiza inteligentemente.',
      'appSloganSub': 'Descubre tu m\u00fasica de otra manera con Mudoo.',
      'download': 'Descargar',

      // i18n v2.1 — enrichissement Kreyòl
      'quickPlaylists': 'Listas rápidas',
      'recommended': 'Recomendado para ti',
      'listen': 'Escuchar',
      'musicTrack': 'Pista',
      'musicListening': 'Escucha',
      'libraryStyle': 'Estilo',
      'genre': 'Género',
      'keepAll': 'Guardar todo',
      'weeklyActivity': 'Actividad semanal',
      'seeAll': 'Ver todo',
      'yourMusicUniverse': 'Tu universo musical',
      'basedOnYourTaste': 'Basado en tus gustos',
      'bluetoothDevices': 'Dispositivos Bluetooth',
      'discovering': 'Descubriendo…',
      'tracks': 'Pistas',
      'listenCount': 'Reproducciones',
      'smartMix': 'Smart Mix',

      // i18n v2.2 — audio settings & UI
      'crossfade': 'Fundido cruzado',
      'normalization': 'Normalización',
      'autoStop': 'Parada automática',
      'notificationsControls': 'Controles de notificaciones',
      'byDefault': 'Por defecto',
      'cacheFiles': 'Archivos de caché',
      'widgetSettings': 'Configuración de Widgets',
      'clearCache': 'Vaciar caché',
      'newFeatures': 'Novedades',
      'level': 'Nivel',
      'compactMode': 'Modo compacto',

      // i18n v2.3 — vocabulary enrichment
      'hapticReturn': 'Vibración háptica',
      'notification': 'Notificación',
      'scan': 'Escanear',
      'french': 'Francés',
      'english': 'Inglés',
      'spanish': 'Español',

      // Audio Language Detection System
      'languageLibrary': 'Biblioteca de Idiomas',
      'languageDetection': 'Detección de Idioma',
      'analyzingLanguage': 'Analizando idioma...',
      'languageAnalysisComplete': 'Análisis de idioma completado',
      'languageCreole': 'Criollo',
      'languageEnglish': 'Inglés',
      'languageFrench': 'Francés',
      'languageSpanish': 'Español',
      'languageOther': 'Otro',
      'languageUnknown': 'Desconocido',
      'allLanguages': 'Todos los Idiomas',
      'languageDistribution': 'Distribución de Idiomas',
      'tracksByLanguage': 'Pistas por Idioma',
      'noTracksInLanguage': 'No hay pistas en este idioma',
      'startLanguageAnalysis': 'Iniciar Análisis de Idioma',
      'languageAnalysisProgress': 'Progreso del análisis de idioma',
      'languageConfidence': 'Confianza del Idioma',
      'detectLanguageAutomatically': 'Detectar Idioma Automáticamente',
      'equalizer': 'Ecualizador',
      'equalizerMain': 'Ecualizador Principal',
      'equalizerReset': 'Ecualizador restablecido',
      'tabStats': 'Estadísticas',
      'tabHistory': 'Historial',
      'tabSuccess': 'Logros',
      'tabEQ': 'EQ',
      'unlockedSuccess': 'Logros desbloqueados',
      'inProgress': 'En progreso',
      'bassBoost': 'Bass Boost',
      'virtualizer': 'Virtualizer',
      'reset': 'Restablecer',
      'reverb': 'Reverberación',
      'amplifier': 'Amplificador',
      'audioEffects': 'Efectos de Audio',
      'listeningHistory': 'Historial de escucha',
      'saveListeningHistory': 'Guardar pistas escuchadas',
      'manageYourData': 'Gestionar tus datos',
      'deleteHistory': 'Eliminar historial',
      'clearAllHistory': 'Borrar todo el historial',
      'historyDeleted': 'Historial eliminado',

      // Playlists Screen
      'playlistRecentlyAdded': 'A\u00f1adidas recientemente',
      'playlistRecentlyPlayed': 'Escuchadas recientemente',
      'playlistTopTracks': 'Mis mejores canciones',
      'myPlaylists': 'MIS LISTAS',
      'systemPlaylist': 'Lista del sistema',
      'newPlaylist': 'Nueva lista',
      'createNewPlaylist': 'Crear una nueva lista',
      'renamePlaylist': 'Renombrar lista',
      'deletePlaylist': 'Eliminar lista',
      'deletePlaylistConfirm':
          '\u00bfEliminar \u00ab{name}\u00bb permanentemente?',
      'rename': 'Renombrar',
      'delete': 'Eliminar',
      'playlistNameLabel': 'Nombre de lista',
      'playlistNameHint': 'Ej: Mis canciones favoritas',
      'playlistDescLabel': 'Descripci\u00f3n (opcional)',
      'playlistDescHint': 'Una breve descripci\u00f3n\u2026',
      'playlistEmpty': 'Vac\u00eda',
      'playlistOneSong': '1 canci\u00f3n',
      'playlistManySongs': '{count} canciones',
      'playAll': 'Reproducir todo',
      'neverPlayed': 'Nunca escuchado',
      'moreThanFiveMin': 'M\u00e1s de 5 min',
      'removeFromPlaylist': 'Quitar de la lista',

      // About Screen
      'featurePlayer': 'Reproductor de audio r\u00e1pido y potente',
      'featureBackground': 'Reproducci\u00f3n fluida en segundo plano',
      'featureClassification':
          'Clasificaci\u00f3n inteligente por g\u00e9neros e idiomas musicales',
      'featureStats':
          'Estad\u00edsticas de escucha personales (m\u00e1s reproducidas, recientes, favoritas)',
      'featureEdit':
          'Edici\u00f3n de informaci\u00f3n musical (t\u00edtulo, artista, portada, detalles)',
      'featureModernUI': 'Interfaz moderna e intuitiva',
      'featureMultiLanguage':
          'Experiencia multiling\u00fce: Kr\u00e8y\u00f2l / Fran\u00e7ais / English / Espa\u00f1ol',
      'featureNavigation': 'Navegaci\u00f3n simple y organizada',
      'aboutDesc1':
          'Mudoo es un reproductor de audio inteligente de nueva generaci\u00f3n dise\u00f1ado para transformar la manera en que escuchas y organizas tu m\u00fasica. M\u00e1s que un simple reproductor, Mudoo analiza, clasifica y personaliza autom\u00e1ticamente tu biblioteca de audio para ofrecer una experiencia de escucha moderna, fluida e inmersiva.',
      'aboutDesc2':
          'Gracias a su motor inteligente, la aplicaci\u00f3n escanea los archivos de audio en tu dispositivo y extrae autom\u00e1ticamente informaci\u00f3n esencial como el t\u00edtulo, el artista, el \u00e1lbum y la portada. Tu m\u00fasica se organiza luego de manera clara por idioma, estilo musical y preferencias de escucha.',
      'aboutDesc3':
          'Mudoo se adapta a tus h\u00e1bitos. La aplicaci\u00f3n rastrea tus estad\u00edsticas de escucha, identifica tus canciones favoritas, muestra las m\u00fasicas m\u00e1s reproducidas y conserva tu historial para que puedas encontrar f\u00e1cilmente lo que te gusta escuchar.',
    },
  };

  // ─── Public string getters ───────────────────────────────────
  String get appName => _t('appName');
  String get home => _t('home');
  String get library => _t('library');
  String get profile => _t('profile');
  String get player => _t('player');
  String get settings => _t('settings');
  String get welcomeMessage => _t('welcomeMessage');
  String get topPlayed => _t('topPlayed');
  String get recentlyPlayed => _t('recentlyPlayed');
  String get favorites => _t('favorites');
  String get emptyLibrary => _t('emptyLibrary');
  String get emptyLibraryDesc => _t('emptyLibraryDesc');
  String get scanMusic => _t('scanMusic');
  String get scanning => _t('scanning');
  String get noRecentMusic => _t('noRecentMusic');
  String get noTopPlayed => _t('noTopPlayed');
  String get noFavoritesHint => _t('noFavoritesHint');
  String get rescan => _t('rescan');
  String get all => _t('all');
  String get nowPlaying => _t('nowPlaying');
  String get play => _t('play');
  String get pause => _t('pause');
  String get stop => _t('stop');
  String get previous => _t('previous');
  String get next => _t('next');
  String get shuffle => _t('shuffle');
  String get repeat => _t('repeat');
  String get queue => _t('queue');
  String get addToQueue => _t('addToQueue');
  String get addToPlaylist => _t('addToPlaylist');
  String get volume => _t('volume');
  String get searchMusic => _t('searchMusic');
  String get noMusicFound => _t('noMusicFound');
  String get scanningMusic => _t('scanningMusic');
  String get loadingMetadata => _t('loadingMetadata');
  String get errorLoadingMetadata => _t('errorLoadingMetadata');
  String get playlists => _t('playlists');
  String get unknownArtist => _t('unknownArtist');
  String get unknownAlbum => _t('unknownAlbum');
  String get appearance => _t('appearance');
  String get language => _t('language');
  String get appLanguage => _t('appLanguage');
  String get interactions => _t('interactions');
  String get hapticFeedback => _t('hapticFeedback');
  String get hapticFeedbackDesc => _t('hapticFeedbackDesc');
  String get systemSound => _t('systemSound');
  String get systemSoundDesc => _t('systemSoundDesc');
  String get notifications => _t('notifications');
  String get pushNotifications => _t('pushNotifications');
  String get pushNotificationsDesc => _t('pushNotificationsDesc');
  String get rescanAudio => _t('rescanAudio');
  String get rescanAudioDesc => _t('rescanAudioDesc');
  String get musicFolders => _t('musicFolders');
  String get musicFoldersDesc => _t('musicFoldersDesc');
  String get about => _t('about');
  String get aboutMudoo => _t('aboutMudoo');
  String get discoverApp => _t('discoverApp');
  String get appVersion => _t('appVersion');
  String get darkTheme => _t('darkTheme');
  String get lightTheme => _t('lightTheme');
  String get logout => _t('logout');
  String get logoutConfirmTitle => _t('logoutConfirmTitle');
  String get logoutConfirmMessage => _t('logoutConfirmMessage');
  String get cancel => _t('cancel');
  String get confirm => _t('confirm');
  String get scanCompleted => _t('scanCompleted');
  String duplicatesFound(int count) =>
      _tp('duplicatesFound', {'count': '$count'});
  String get confirmDelete => _t('confirmDelete');

  /// Alias for [confirmDelete] — spec key name.
  String get confirmDeletion => _t('confirmDelete');
  String get deleteDuplicates => _t('deleteDuplicates');
  String get kompa => _t('kompa');
  String get zouk => _t('zouk');
  String get worship => _t('worship');
  String get gospel => _t('gospel');
  String get rap => _t('rap');
  String get rnb => _t('rnb');
  String get techno => _t('techno');
  String get others => _t('others');
  String get listeningHabits => _t('listeningHabits');
  String get quickStats => _t('quickStats');
  String get songsPlayed => _t('songsPlayed');
  String get totalTime => _t('totalTime');
  String get favoriteSongs => _t('favoriteSongs');
  String get history => _t('history');
  String get connectProfile => _t('connectProfile');
  String get personalizedExperience => _t('personalizedExperience');
  String get savePreferences => _t('savePreferences');
  String get preferencesSaved => _t('preferencesSaved');
  String get termsOfUse => _t('termsOfUse');
  String get privacyPolicy => _t('privacyPolicy');
  String get version => _t('version');
  String get downloads => _t('downloads');
  String get personalData => _t('personalData');
  String get retry => _t('retry');
  String get noInternetConnection => _t('noInternetConnection');
  String get error => _t('error');
  String get success => _t('success');
  String get lyrics => _t('lyrics');
  String get lyricsUnavailable => _t('lyricsUnavailable');
  String get lyricsAddHint => _t('lyricsAddHint');
  String get editLabel => _t('editLabel');
  String get share => _t('share');
  String get save => _t('save');
  String get editMetadata => _t('editMetadata');
  String get metadataSaved => _t('metadataSaved');
  String get noMusic => _t('noMusic');
  String get tabGenres => _t('tabGenres');
  String get tabArtists => _t('tabArtists');
  String get tabAlbums => _t('tabAlbums');
  String get searchHint => _t('searchHint');
  String get emptyLibraryRescan => _t('emptyLibraryRescan');
  String get noResults => _t('noResults');
  String get noGenresFound => _t('noGenresFound');
  String get noGenresDesc => _t('noGenresDesc');
  String get noArtistsFound => _t('noArtistsFound');
  String get noArtistsDesc => _t('noArtistsDesc');
  String get noAlbumsFound => _t('noAlbumsFound');
  String get noAlbumsDesc => _t('noAlbumsDesc');
  String get sortBy => _t('sortBy');
  String get sortByTitle => _t('sortByTitle');
  String get sortByArtist => _t('sortByArtist');
  String get sortByAlbum => _t('sortByAlbum');
  String get sortByDuration => _t('sortByDuration');
  String get sortByDate => _t('sortByDate');
  String get sortByYear => _t('sortByYear');
  String get sortByGenre => _t('sortByGenre');
  String get sortAsc => _t('sortAsc');
  String get sortDesc => _t('sortDesc');
  String get sortDirection => _t('sortDirection');
  String get tabStatistics => _t('tabStatistics');
  String get favoriteGenres => _t('favoriteGenres');
  String get badgesEarned => _t('badgesEarned');
  String get personalInfo => _t('personalInfo');
  String get privacySecurity => _t('privacySecurity');
  String get account => _t('account');
  String get listeningDays => _t('listeningDays');
  String get top10MostPlayed => _t('top10MostPlayed');
  String get duplicatesDetected => _t('duplicatesDetected');
  String get scanningInProgress => _t('scanningInProgress');
  String get smartAudioPlayer => _t('smartAudioPlayer');
  String get keyFeatures => _t('keyFeatures');
  String get appSlogan => _t('appSlogan');
  String get appSloganSub => _t('appSloganSub');
  String get download => _t('download');

  // Audio Language Detection System
  String get languageLibrary => _t('languageLibrary');
  String get languageDetection => _t('languageDetection');
  String get analyzingLanguage => _t('analyzingLanguage');
  String get languageAnalysisComplete => _t('languageAnalysisComplete');
  String get languageCreole => _t('languageCreole');
  String get languageEnglish => _t('languageEnglish');
  String get languageFrench => _t('languageFrench');
  String get languageSpanish => _t('languageSpanish');
  String get languageOther => _t('languageOther');
  String get languageUnknown => _t('languageUnknown');
  String get allLanguages => _t('allLanguages');
  String get languageDistribution => _t('languageDistribution');
  String get tracksByLanguage => _t('tracksByLanguage');
  String get noTracksInLanguage => _t('noTracksInLanguage');
  String get startLanguageAnalysis => _t('startLanguageAnalysis');
  String get languageAnalysisProgress => _t('languageAnalysisProgress');
  String get languageConfidence => _t('languageConfidence');
  String get detectLanguageAutomatically => _t('detectLanguageAutomatically');
  String get equalizer => _t('equalizer');
  String get equalizerMain => _t('equalizerMain');
  String get equalizerReset => _t('equalizerReset');
  String get tabStats => _t('tabStats');
  String get tabHistory => _t('tabHistory');
  String get tabSuccess => _t('tabSuccess');
  String get tabEQ => _t('tabEQ');
  String get unlockedSuccess => _t('unlockedSuccess');
  String get inProgress => _t('inProgress');
  String get bassBoost => _t('bassBoost');
  String get virtualizer => _t('virtualizer');
  String get reset => _t('reset');
  String get reverb => _t('reverb');
  String get amplifier => _t('amplifier');
  String get audioEffects => _t('audioEffects');
  String get listeningHistory => _t('listeningHistory');
  String get saveListeningHistory => _t('saveListeningHistory');
  String get manageYourData => _t('manageYourData');
  String get deleteHistory => _t('deleteHistory');
  String get clearAllHistory => _t('clearAllHistory');
  String get historyDeleted => _t('historyDeleted');

  // Playlists Screen
  String get playlistRecentlyAdded => _t('playlistRecentlyAdded');
  String get playlistRecentlyPlayed => _t('playlistRecentlyPlayed');
  String get playlistTopTracks => _t('playlistTopTracks');
  String get myPlaylists => _t('myPlaylists');
  String get systemPlaylist => _t('systemPlaylist');
  String get newPlaylist => _t('newPlaylist');
  String get createNewPlaylist => _t('createNewPlaylist');
  String get renamePlaylist => _t('renamePlaylist');
  String get deletePlaylist => _t('deletePlaylist');
  String deletePlaylistConfirm(String name) =>
      _tp('deletePlaylistConfirm', {'name': name});
  String get rename => _t('rename');
  String get delete => _t('delete');
  String get playlistNameLabel => _t('playlistNameLabel');
  String get playlistNameHint => _t('playlistNameHint');
  String get playlistDescLabel => _t('playlistDescLabel');
  String get playlistDescHint => _t('playlistDescHint');
  String get playlistEmpty => _t('playlistEmpty');
  String playlistSongsCount(int count) {
    if (count == 1) return _t('playlistOneSong');
    return _tp('playlistManySongs', {'count': '$count'});
  }

  String get playAll => _t('playAll');
  String get neverPlayed => _t('neverPlayed');
  String get moreThanFiveMin => _t('moreThanFiveMin');
  String get removeFromPlaylist => _t('removeFromPlaylist');

  // About Screen
  String get featurePlayer => _t('featurePlayer');
  String get featureBackground => _t('featureBackground');
  String get featureClassification => _t('featureClassification');
  String get featureStats => _t('featureStats');
  String get featureEdit => _t('featureEdit');
  String get featureModernUI => _t('featureModernUI');
  String get featureMultiLanguage => _t('featureMultiLanguage');
  String get featureNavigation => _t('featureNavigation');
  String get aboutDesc1 => _t('aboutDesc1');
  String get aboutDesc2 => _t('aboutDesc2');
  String get aboutDesc3 => _t('aboutDesc3');

  // ─── i18n v2.1 — enrichissement Kreyòl ─────────────────────
  String get quickPlaylists => _t('quickPlaylists');
  String get recommended => _t('recommended');
  String get listen => _t('listen');
  String get musicTrack => _t('musicTrack');
  String get musicListening => _t('musicListening');
  String get libraryStyle => _t('libraryStyle');
  String get genre => _t('genre');
  String get keepAll => _t('keepAll');
  String get weeklyActivity => _t('weeklyActivity');
  String get seeAll => _t('seeAll');
  String get yourMusicUniverse => _t('yourMusicUniverse');
  String get basedOnYourTaste => _t('basedOnYourTaste');
  String get bluetoothDevices => _t('bluetoothDevices');
  String get discovering => _t('discovering');
  String get tracks => _t('tracks');
  String get listenCount => _t('listenCount');
  String get smartMix => _t('smartMix');

  // ─── i18n v2.2 — audio settings & UI ────────────────────
  String get crossfade => _t('crossfade');
  String get normalization => _t('normalization');
  String get autoStop => _t('autoStop');
  String get notificationsControls => _t('notificationsControls');
  String get byDefault => _t('byDefault');
  String get cacheFiles => _t('cacheFiles');
  String get widgetSettings => _t('widgetSettings');
  String get clearCache => _t('clearCache');
  String get newFeatures => _t('newFeatures');
  String get level => _t('level');
  String get compactMode => _t('compactMode');

  // ─── i18n v2.3 — vocabulary enrichment ──────────────────
  String get hapticReturn => _t('hapticReturn');
  String get notification => _t('notification');
  String get scan => _t('scan');
  String get french => _t('french');
  String get english => _t('english');
  String get spanish => _t('spanish');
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
}
