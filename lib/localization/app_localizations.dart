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
      'recentSearches': 'Recent Searches',
      'suggestions': 'Suggestions',
      'clearRecentSearches': 'Clear',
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

      // Phase 2 Sprint A — Multi-select
      'selectAll': 'Select all',
      'deselectAll': 'Deselect all',
      'selectedCount': '{count} selected',
      'deleteSelected': 'Delete selected',
      'addSelectedToPlaylist': 'Add to playlist',
      'favoriteSelected': 'Add to favorites',
      'selectionMode': 'Selection mode',
      'cancelSelection': 'Cancel',
      'deleteFromDevice': 'Delete from device',
      'deleteFromDeviceDesc':
          'This will permanently delete the file from your device. This action cannot be undone.',
      'coverArtFetching': 'Searching for cover art\u2026',
      'coverArtUpdated': 'Cover art updated',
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
      'rescan': 'Re-escanner',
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
      'recentSearches': 'Recherches récentes',
      'suggestions': 'Suggestions',
      'clearRecentSearches': 'Effacer',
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
      'rescanAudio': 'Re-escanner les fichiers audio',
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

      // Phase 2 Sprint A — Multi-sélection
      'selectAll': 'Tout sélectionner',
      'deselectAll': 'Tout désélectionner',
      'selectedCount': '{count} sélectionné(s)',
      'deleteSelected': 'Supprimer la sélection',
      'addSelectedToPlaylist': 'Ajouter à une playlist',
      'favoriteSelected': 'Ajouter aux favoris',
      'selectionMode': 'Mode sélection',
      'cancelSelection': 'Annuler',
      'deleteFromDevice': 'Supprimer du t\u00e9l\u00e9phone',
      'deleteFromDeviceDesc':
          'Ce fichier sera supprim\u00e9 d\u00e9finitivement de votre appareil. Cette action est irr\u00e9versible.',
      'coverArtFetching': 'Recherche de cover en ligne\u2026',
      'coverArtUpdated': 'Cover mise \u00e0 jour',
    },
    'ht': {
      'appName': 'Mudoo',
      'home': 'Akèy',
      'library': 'Bibliyotèk',
      'profile': 'Pwofil',
      'player': 'Lektè',
      'settings': 'Paramèt',
      'welcomeMessage': 'Byenveni nan Mudoo',
      'topPlayed': 'Pi plis koute',
      'recentlyPlayed': 'Dènyèman koute',
      'favorites': 'Favori',
      'emptyLibrary': 'Bibliyotèk vid',
      'emptyLibraryDesc': 'Eskane aparèy ou pou dekouvri\nkolèksyon mizik ou a',
      'scanMusic': 'Eskane mizik mwen',
      'scanning': 'Eskan ap fèt...',
      'noRecentMusic': 'Pa gen mizik resan',
      'noTopPlayed': 'Pa gen koute anrejistre',
      'noFavoritesHint': 'Pa gen favori — peze  pour ajoute',
      'rescan': 'Eskane ankò',
      'all': 'Tout',
      'nowPlaying': 'Ap jwe kounye a',
      'play': 'Jwe',
      'pause': 'Poz',
      'stop': 'Kanpe',
      'previous': 'Anvan',
      'next': 'Aprè',
      'shuffle': 'Melanje',
      'repeat': 'Repete',
      'queue': 'Dosye',
      'addToQueue': 'Ajoute nan dosye',
      'addToPlaylist': 'Ajoute nan playlist',
      'volume': 'Volim',
      'searchMusic': 'Chèche nan bibliyotèk mizik ou',
      'recentSearches': 'Rechèch Resan',
      'suggestions': 'Sijesyon',
      'clearRecentSearches': 'Efase',
      'noMusicFound': 'Pa jwenn fichè mizik',
      'scanningMusic': 'Ap eskane fichè mizik...',
      'loadingMetadata': 'Chajman metadata...',
      'errorLoadingMetadata': 'Erè nan chajman metadata',
      'playlists': 'Playlist',
      'unknownArtist': 'Atis enkoni',
      'unknownAlbum': 'Album enkoni',
      'appearance': 'Aparans',
      'language': 'Lang',
      'appLanguage': 'Lang aplikasyon an',
      'interactions': 'Entèraksyon',
      'hapticFeedback': 'Vibrasyon / Retou haptik',
      'hapticFeedbackDesc': 'Vibre chèk fwa ou peze yon bouton',
      'systemSound': 'Son sistèm',
      'systemSoundDesc': 'Son klik pou chèk entèraksyon (iOS)',
      'notifications': 'Notifikasyon',
      'pushNotifications': 'Notifikasyon push',
      'pushNotificationsDesc': 'Resevwa notifikasyon aplikasyon',
      'rescanAudio': 'Eskane fichè odyo ankò',
      'rescanAudioDesc': 'Mete bibliyotèk mizik a ajou',
      'musicFolders': 'Dosye mizik',
      'musicFoldersDesc': 'Konfigure dosye pou eskane',
      'about': 'Konsènan',
      'aboutMudoo': 'Konsènan Mudoo',
      'discoverApp': 'Dekouvri aplikasyon an',
      'appVersion': 'Vèsyon aplikasyon',
      'darkTheme': 'Tèm nwa',
      'lightTheme': 'Tèm klè',
      'logout': 'Dekonekte',
      'logoutConfirmTitle': 'Dekonekte',
      'logoutConfirmMessage': 'Ou vle dekonekte?',
      'cancel': 'Anile',
      'confirm': 'Konfime',
      'scanCompleted': 'Eskan an fini',
      'duplicatesFound': '{count} doublon jwenn',
      'confirmDelete': 'Konfime sipresyon',
      'deleteDuplicates': 'Efase doublon yo',
      'kompa': 'Konpa',
      'zouk': 'Zouk',
      'worship': 'Lwanj',
      'gospel': 'Levanjil',
      'rap': 'Rap',
      'rnb': 'R&B',
      'techno': 'Tekno',
      'others': 'Lòt',
      'listeningHabits': 'Abitid koute',
      'quickStats': 'Estatistik rapid',
      'songsPlayed': 'Chante koute',
      'totalTime': 'Tan total',
      'favoriteSongs': 'Chante favori',
      'history': 'Istwa',
      'connectProfile': 'Konekte pou jwenn pwofil ou',
      'personalizedExperience': 'Jwi yon eksperyans pèsonalize',
      'savePreferences': 'Sove preferans',
      'preferencesSaved': 'Preferans sovgade',
      'termsOfUse': 'Kondisyon itilizasyon',
      'privacyPolicy': 'Politik konfidansyalite',
      'version': 'Vèsyon',
      'downloads': 'Telechajman',
      'personalData': 'Done pèsonèl',
      'retry': 'Eseye ankò',
      'noInternetConnection': 'Pa gen koneksyon entènèt',
      'error': 'Erè',
      'success': 'Sikstè',
      'lyrics': 'Pawòl',
      'lyricsUnavailable': 'Pawòl pa disponib',
      'lyricsAddHint': 'Ajoute pawòl ou yo ak bouton Èdite a',
      'editLabel': 'Èdite',
      'share': 'Pataje',
      'save': 'Sove',
      'editMetadata': 'Èdite metadonnen',
      'metadataSaved': 'Metadonnen sove avèk sikstè',
      'noMusic': 'Pa gen mizik',
      'tabGenres': 'Kalite',
      'tabArtists': 'Atis',
      'tabAlbums': 'Albòm',
      'searchHint': 'Chèche tit, atis, albòm...',
      'emptyLibraryRescan': 'Itilize bouton Reskan pou analize fichè odyo ou',
      'noResults': 'Pa gen rezilta',
      'noGenresFound': 'Pa gen kalite detekte',
      'noGenresDesc': 'Kalite yo pral ekstrè nan metadonnen pandan eskanè',
      'noArtistsFound': 'Pa gen atis jwenn',
      'noArtistsDesc': 'Eskanè bibliyotèk ou pou liste atis yo',
      'noAlbumsFound': 'Pa gen albòm detekte',
      'noAlbumsDesc': 'Albòm yo pral òganize otomatikman',
      'sortBy': 'Trie pa',
      'sortByTitle': 'Tit',
      'sortByArtist': 'Atis',
      'sortByAlbum': 'Albòm',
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
      'personalInfo': 'Enfòmasyon pèsonèl',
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

      // Phase 2 Sprint A — Chwa Miltp
      'selectAll': 'Chwazi tout',
      'deselectAll': 'Dechwazi tout',
      'selectedCount': '{count} chwazi',
      'deleteSelected': 'Efase chwazi yo',
      'addSelectedToPlaylist': 'Ajoute nan playlist',
      'favoriteSelected': 'Ajoute nan favori',
      'selectionMode': 'Mòd seleksyon',
      'cancelSelection': 'Anile',
      'deleteFromDevice': 'Efase nan telefòn',
      'deleteFromDeviceDesc':
          'Fichye sa a ap efase pou toutan nan aparèy ou. Ou pa kapab defèt aksyon sa a.',
      'coverArtFetching': 'N ap ch\u00e8che imaj kov\u00e8ti\u2026',
      'coverArtUpdated': 'Imaj kov\u00e8ti akòde',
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
      'noFavoritesHint': 'Sin favoritos \u2014 pulsa  para agregar',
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
      'recentSearches': 'Búsquedas recientes',
      'suggestions': 'Sugerencias',
      'clearRecentSearches': 'Borrar',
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

      // Phase 2 Sprint A — Selección múltiple
      'selectAll': 'Seleccionar todo',
      'deselectAll': 'Deseleccionar todo',
      'selectedCount': '{count} seleccionado(s)',
      'deleteSelected': 'Eliminar selecci\u00f3n',
      'addSelectedToPlaylist': 'Agregar a playlist',
      'favoriteSelected': 'Agregar a favoritos',
      'selectionMode': 'Modo selecci\u00f3n',
      'cancelSelection': 'Cancelar',
      'deleteFromDevice': 'Eliminar del dispositivo',
      'deleteFromDeviceDesc':
          'Este archivo se eliminar\u00e1 permanentemente de tu dispositivo. Esta acci\u00f3n no se puede deshacer.',
      'coverArtFetching': 'Buscando portada\u2026',
      'coverArtUpdated': 'Portada actualizada',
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
  String get recentSearches => _t('recentSearches');
  String get suggestions => _t('suggestions');
  String get clearRecentSearches => _t('clearRecentSearches');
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

  // ─── Phase 2 Sprint A — Multi-select ────────────────────
  String get selectAll => _t('selectAll');
  String get deselectAll => _t('deselectAll');
  String selectedCount(int count) => _tp('selectedCount', {'count': '$count'});
  String get deleteSelected => _t('deleteSelected');
  String get addSelectedToPlaylist => _t('addSelectedToPlaylist');
  String get favoriteSelected => _t('favoriteSelected');
  String get selectionMode => _t('selectionMode');
  String get cancelSelection => _t('cancelSelection');
  String get deleteFromDevice => _t('deleteFromDevice');
  String get deleteFromDeviceDesc => _t('deleteFromDeviceDesc');
  String get coverArtFetching => _t('coverArtFetching');
  String get coverArtUpdated => _t('coverArtUpdated');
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
