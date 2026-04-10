import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_generated_en.dart';
import 'app_localizations_generated_es.dart';
import 'app_localizations_generated_fr.dart';
import 'app_localizations_generated_ht.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizationsGenerated
/// returned by `AppLocalizationsGenerated.of(context)`.
///
/// Applications need to include `AppLocalizationsGenerated.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations_generated.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizationsGenerated.localizationsDelegates,
///   supportedLocales: AppLocalizationsGenerated.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizationsGenerated.supportedLocales
/// property.
abstract class AppLocalizationsGenerated {
  AppLocalizationsGenerated(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizationsGenerated of(BuildContext context) {
    return Localizations.of<AppLocalizationsGenerated>(
      context,
      AppLocalizationsGenerated,
    )!;
  }

  static const LocalizationsDelegate<AppLocalizationsGenerated> delegate =
      _AppLocalizationsGeneratedDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('ht'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Mudoo'**
  String get appName;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @library.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get library;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @player.
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get player;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @welcomeMessage.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Mudoo'**
  String get welcomeMessage;

  /// No description provided for @topPlayed.
  ///
  /// In en, this message translates to:
  /// **'Most Played'**
  String get topPlayed;

  /// No description provided for @recentlyPlayed.
  ///
  /// In en, this message translates to:
  /// **'Recently Played'**
  String get recentlyPlayed;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @emptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'Empty Library'**
  String get emptyLibrary;

  /// No description provided for @emptyLibraryDesc.
  ///
  /// In en, this message translates to:
  /// **'Scan your device to discover\nyour entire music collection'**
  String get emptyLibraryDesc;

  /// No description provided for @scanMusic.
  ///
  /// In en, this message translates to:
  /// **'Scan my music'**
  String get scanMusic;

  /// No description provided for @scanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning...'**
  String get scanning;

  /// No description provided for @noRecentMusic.
  ///
  /// In en, this message translates to:
  /// **'No recent music'**
  String get noRecentMusic;

  /// No description provided for @noTopPlayed.
  ///
  /// In en, this message translates to:
  /// **'No plays recorded'**
  String get noTopPlayed;

  /// No description provided for @noFavoritesHint.
  ///
  /// In en, this message translates to:
  /// **'No favorites — press ♥ to add some'**
  String get noFavoritesHint;

  /// No description provided for @rescan.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get rescan;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get nowPlaying;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @shuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffle;

  /// No description provided for @repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeat;

  /// No description provided for @queue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queue;

  /// No description provided for @addToQueue.
  ///
  /// In en, this message translates to:
  /// **'Add to Queue'**
  String get addToQueue;

  /// No description provided for @addToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add to Playlist'**
  String get addToPlaylist;

  /// No description provided for @volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// No description provided for @searchMusic.
  ///
  /// In en, this message translates to:
  /// **'Search your music library'**
  String get searchMusic;

  /// No description provided for @noMusicFound.
  ///
  /// In en, this message translates to:
  /// **'No music files found'**
  String get noMusicFound;

  /// No description provided for @scanningMusic.
  ///
  /// In en, this message translates to:
  /// **'Scanning music files...'**
  String get scanningMusic;

  /// No description provided for @loadingMetadata.
  ///
  /// In en, this message translates to:
  /// **'Loading metadata...'**
  String get loadingMetadata;

  /// No description provided for @errorLoadingMetadata.
  ///
  /// In en, this message translates to:
  /// **'Error loading metadata'**
  String get errorLoadingMetadata;

  /// No description provided for @playlists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get playlists;

  /// No description provided for @unknownArtist.
  ///
  /// In en, this message translates to:
  /// **'Unknown Artist'**
  String get unknownArtist;

  /// No description provided for @unknownAlbum.
  ///
  /// In en, this message translates to:
  /// **'Unknown Album'**
  String get unknownAlbum;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @appLanguage.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get appLanguage;

  /// No description provided for @interactions.
  ///
  /// In en, this message translates to:
  /// **'Interactions'**
  String get interactions;

  /// No description provided for @hapticFeedback.
  ///
  /// In en, this message translates to:
  /// **'Vibration / Haptic feedback'**
  String get hapticFeedback;

  /// No description provided for @hapticFeedbackDesc.
  ///
  /// In en, this message translates to:
  /// **'Vibrate on every button press'**
  String get hapticFeedbackDesc;

  /// No description provided for @systemSound.
  ///
  /// In en, this message translates to:
  /// **'System sound'**
  String get systemSound;

  /// No description provided for @systemSoundDesc.
  ///
  /// In en, this message translates to:
  /// **'Click sound on interactions (iOS)'**
  String get systemSoundDesc;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @pushNotifications.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get pushNotifications;

  /// No description provided for @pushNotificationsDesc.
  ///
  /// In en, this message translates to:
  /// **'Receive app notifications'**
  String get pushNotificationsDesc;

  /// No description provided for @rescanAudio.
  ///
  /// In en, this message translates to:
  /// **'Rescan audio files'**
  String get rescanAudio;

  /// No description provided for @rescanAudioDesc.
  ///
  /// In en, this message translates to:
  /// **'Update the music library'**
  String get rescanAudioDesc;

  /// No description provided for @musicFolders.
  ///
  /// In en, this message translates to:
  /// **'Music folders'**
  String get musicFolders;

  /// No description provided for @musicFoldersDesc.
  ///
  /// In en, this message translates to:
  /// **'Configure folders to scan'**
  String get musicFoldersDesc;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @aboutMudoo.
  ///
  /// In en, this message translates to:
  /// **'About Mudoo'**
  String get aboutMudoo;

  /// No description provided for @discoverApp.
  ///
  /// In en, this message translates to:
  /// **'Discover the app'**
  String get discoverApp;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get appVersion;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark theme'**
  String get darkTheme;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light theme'**
  String get lightTheme;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to logout?'**
  String get logoutConfirmMessage;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @scanCompleted.
  ///
  /// In en, this message translates to:
  /// **'Scan completed'**
  String get scanCompleted;

  /// No description provided for @duplicatesFound.
  ///
  /// In en, this message translates to:
  /// **'{count} duplicates found'**
  String duplicatesFound(int count);

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Confirm deletion'**
  String get confirmDelete;

  /// No description provided for @deleteDuplicates.
  ///
  /// In en, this message translates to:
  /// **'Delete duplicates'**
  String get deleteDuplicates;

  /// No description provided for @kompa.
  ///
  /// In en, this message translates to:
  /// **'Kompa'**
  String get kompa;

  /// No description provided for @zouk.
  ///
  /// In en, this message translates to:
  /// **'Zouk'**
  String get zouk;

  /// No description provided for @worship.
  ///
  /// In en, this message translates to:
  /// **'Worship'**
  String get worship;

  /// No description provided for @gospel.
  ///
  /// In en, this message translates to:
  /// **'Gospel'**
  String get gospel;

  /// No description provided for @rap.
  ///
  /// In en, this message translates to:
  /// **'Rap'**
  String get rap;

  /// No description provided for @rnb.
  ///
  /// In en, this message translates to:
  /// **'R&B'**
  String get rnb;

  /// No description provided for @techno.
  ///
  /// In en, this message translates to:
  /// **'Techno'**
  String get techno;

  /// No description provided for @others.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get others;

  /// No description provided for @listeningHabits.
  ///
  /// In en, this message translates to:
  /// **'Listening Habits'**
  String get listeningHabits;

  /// No description provided for @quickStats.
  ///
  /// In en, this message translates to:
  /// **'Quick Stats'**
  String get quickStats;

  /// No description provided for @songsPlayed.
  ///
  /// In en, this message translates to:
  /// **'Songs Played'**
  String get songsPlayed;

  /// No description provided for @totalTime.
  ///
  /// In en, this message translates to:
  /// **'Total Time'**
  String get totalTime;

  /// No description provided for @favoriteSongs.
  ///
  /// In en, this message translates to:
  /// **'Favorite Songs'**
  String get favoriteSongs;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @connectProfile.
  ///
  /// In en, this message translates to:
  /// **'Connect to access your profile'**
  String get connectProfile;

  /// No description provided for @personalizedExperience.
  ///
  /// In en, this message translates to:
  /// **'Enjoy a personalized experience'**
  String get personalizedExperience;

  /// No description provided for @savePreferences.
  ///
  /// In en, this message translates to:
  /// **'Save preferences'**
  String get savePreferences;

  /// No description provided for @preferencesSaved.
  ///
  /// In en, this message translates to:
  /// **'Preferences saved'**
  String get preferencesSaved;

  /// No description provided for @termsOfUse.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use'**
  String get termsOfUse;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @downloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloads;

  /// No description provided for @personalData.
  ///
  /// In en, this message translates to:
  /// **'Personal Data'**
  String get personalData;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @noInternetConnection.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get noInternetConnection;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get success;

  /// No description provided for @lyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get lyrics;

  /// No description provided for @lyricsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Lyrics unavailable'**
  String get lyricsUnavailable;

  /// No description provided for @editLabel.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editLabel;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @editMetadata.
  ///
  /// In en, this message translates to:
  /// **'Edit Metadata'**
  String get editMetadata;

  /// No description provided for @metadataSaved.
  ///
  /// In en, this message translates to:
  /// **'Metadata saved successfully'**
  String get metadataSaved;

  /// No description provided for @noMusic.
  ///
  /// In en, this message translates to:
  /// **'No music'**
  String get noMusic;

  /// No description provided for @tabGenres.
  ///
  /// In en, this message translates to:
  /// **'Genres'**
  String get tabGenres;

  /// No description provided for @tabArtists.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get tabArtists;

  /// No description provided for @tabAlbums.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get tabAlbums;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search title, artist, album...'**
  String get searchHint;

  /// No description provided for @emptyLibraryRescan.
  ///
  /// In en, this message translates to:
  /// **'Use the Rescan button to analyze your audio files'**
  String get emptyLibraryRescan;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noResults;

  /// No description provided for @noGenresFound.
  ///
  /// In en, this message translates to:
  /// **'No genres detected'**
  String get noGenresFound;

  /// No description provided for @noGenresDesc.
  ///
  /// In en, this message translates to:
  /// **'Genres will be extracted from metadata during scan'**
  String get noGenresDesc;

  /// No description provided for @noArtistsFound.
  ///
  /// In en, this message translates to:
  /// **'No artists found'**
  String get noArtistsFound;

  /// No description provided for @noArtistsDesc.
  ///
  /// In en, this message translates to:
  /// **'Scan your library to list artists'**
  String get noArtistsDesc;

  /// No description provided for @noAlbumsFound.
  ///
  /// In en, this message translates to:
  /// **'No albums detected'**
  String get noAlbumsFound;

  /// No description provided for @noAlbumsDesc.
  ///
  /// In en, this message translates to:
  /// **'Albums will be organized automatically'**
  String get noAlbumsDesc;

  /// No description provided for @sortByTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get sortByTitle;

  /// No description provided for @sortByArtist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get sortByArtist;

  /// No description provided for @sortByAlbum.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get sortByAlbum;

  /// No description provided for @sortByDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get sortByDuration;

  /// No description provided for @tabStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get tabStatistics;

  /// No description provided for @favoriteGenres.
  ///
  /// In en, this message translates to:
  /// **'Favorite Genres'**
  String get favoriteGenres;

  /// No description provided for @badgesEarned.
  ///
  /// In en, this message translates to:
  /// **'Badges Earned'**
  String get badgesEarned;

  /// No description provided for @personalInfo.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get personalInfo;

  /// No description provided for @privacySecurity.
  ///
  /// In en, this message translates to:
  /// **'Privacy & Security'**
  String get privacySecurity;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @listeningDays.
  ///
  /// In en, this message translates to:
  /// **'Listening days'**
  String get listeningDays;

  /// No description provided for @top10MostPlayed.
  ///
  /// In en, this message translates to:
  /// **'Top 10 Most Played'**
  String get top10MostPlayed;

  /// No description provided for @duplicatesDetected.
  ///
  /// In en, this message translates to:
  /// **'Duplicates detected'**
  String get duplicatesDetected;

  /// No description provided for @scanningInProgress.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get scanningInProgress;

  /// No description provided for @smartAudioPlayer.
  ///
  /// In en, this message translates to:
  /// **'Smart Audio Player'**
  String get smartAudioPlayer;

  /// No description provided for @keyFeatures.
  ///
  /// In en, this message translates to:
  /// **'Key Features'**
  String get keyFeatures;

  /// No description provided for @appSlogan.
  ///
  /// In en, this message translates to:
  /// **'Listen better.\nOrganize smartly.'**
  String get appSlogan;

  /// No description provided for @appSloganSub.
  ///
  /// In en, this message translates to:
  /// **'Discover your music differently with Mudoo.'**
  String get appSloganSub;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @confirmDeletion.
  ///
  /// In en, this message translates to:
  /// **'Confirm deletion'**
  String get confirmDeletion;

  /// No description provided for @crossfade.
  ///
  /// In en, this message translates to:
  /// **'Crossfade'**
  String get crossfade;

  /// No description provided for @normalization.
  ///
  /// In en, this message translates to:
  /// **'Normalization'**
  String get normalization;

  /// No description provided for @autoStop.
  ///
  /// In en, this message translates to:
  /// **'Auto stop'**
  String get autoStop;

  /// No description provided for @hapticReturn.
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get hapticReturn;

  /// No description provided for @notification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get notification;

  /// No description provided for @scan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get scan;

  /// No description provided for @notificationControls.
  ///
  /// In en, this message translates to:
  /// **'Notification controls'**
  String get notificationControls;

  /// No description provided for @cachedFiles.
  ///
  /// In en, this message translates to:
  /// **'Cached files'**
  String get cachedFiles;

  /// No description provided for @widgetSettings.
  ///
  /// In en, this message translates to:
  /// **'Widget settings'**
  String get widgetSettings;

  /// No description provided for @clearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get clearCache;

  /// No description provided for @listeningHistory.
  ///
  /// In en, this message translates to:
  /// **'Listening history'**
  String get listeningHistory;

  /// No description provided for @deleteHistory.
  ///
  /// In en, this message translates to:
  /// **'Delete history'**
  String get deleteHistory;

  /// No description provided for @whatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get whatsNew;

  /// No description provided for @level.
  ///
  /// In en, this message translates to:
  /// **'Level'**
  String get level;

  /// No description provided for @yourMusicUniverse.
  ///
  /// In en, this message translates to:
  /// **'Your music universe'**
  String get yourMusicUniverse;

  /// No description provided for @amplifier.
  ///
  /// In en, this message translates to:
  /// **'Amplifier'**
  String get amplifier;

  /// No description provided for @compactMode.
  ///
  /// In en, this message translates to:
  /// **'Compact mode'**
  String get compactMode;

  /// No description provided for @french.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get french;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @spanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get spanish;
}

class _AppLocalizationsGeneratedDelegate
    extends LocalizationsDelegate<AppLocalizationsGenerated> {
  const _AppLocalizationsGeneratedDelegate();

  @override
  Future<AppLocalizationsGenerated> load(Locale locale) {
    return SynchronousFuture<AppLocalizationsGenerated>(
      lookupAppLocalizationsGenerated(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'fr', 'ht'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsGeneratedDelegate old) => false;
}

AppLocalizationsGenerated lookupAppLocalizationsGenerated(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsGeneratedEn();
    case 'es':
      return AppLocalizationsGeneratedEs();
    case 'fr':
      return AppLocalizationsGeneratedFr();
    case 'ht':
      return AppLocalizationsGeneratedHt();
  }

  throw FlutterError(
    'AppLocalizationsGenerated.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
