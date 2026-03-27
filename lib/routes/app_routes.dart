import 'package:flutter/material.dart';
import '../ui/screens/splash_screen.dart';
import '../ui/screens/home_screen.dart';
import '../ui/screens/library_screen.dart';
import '../ui/screens/now_playing_screen.dart';
import '../ui/screens/music_details_screen.dart';
import '../ui/screens/metadata_editor_screen.dart';
import '../ui/screens/search_screen.dart';
import '../ui/screens/statistics_screen.dart';
import '../ui/screens/settings_screen.dart';

/// ============================================
/// APP ROUTES - MUDOO
/// ============================================
/// Configuration des routes de l'application

class AppRoutes {
  // Route names
  static const String splash = '/';
  static const String home = '/home';
  static const String library = '/library';
  static const String nowPlaying = '/now-playing';
  static const String musicDetails = '/music-details';
  static const String metadataEditor = '/metadata-editor';
  static const String search = '/search';
  static const String statistics = '/statistics';
  static const String settings = '/settings';

  /// Route map for MaterialApp
  static Map<String, WidgetBuilder> get routes => {
    splash: (context) => const SplashScreen(),
    home: (context) => const HomeScreen(),
    library: (context) => const LibraryScreen(),
    search: (context) => const SearchScreen(),
    statistics: (context) => const StatisticsScreen(),
    settings: (context) => const SettingsScreen(),
  };

  /// Generate routes with arguments
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case nowPlaying:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (context) => NowPlayingScreen(song: args),
        );
      case musicDetails:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (context) => MusicDetailsScreen(song: args),
        );
      case metadataEditor:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (context) => MetadataEditorScreen(song: args),
        );
      default:
        return null;
    }
  }

  /// Navigate to home screen (replace all)
  static void navigateToHome(BuildContext context) {
    Navigator.pushReplacementNamed(context, home);
  }

  /// Navigate to library
  static void navigateToLibrary(BuildContext context) {
    Navigator.pushNamed(context, library);
  }

  /// Navigate to now playing
  static void navigateToNowPlaying(
    BuildContext context, {
    Map<String, dynamic>? song,
  }) {
    Navigator.pushNamed(
      context,
      nowPlaying,
      arguments: song,
    );
  }

  /// Navigate to music details
  static void navigateToMusicDetails(
    BuildContext context, {
    Map<String, dynamic>? song,
  }) {
    Navigator.pushNamed(
      context,
      musicDetails,
      arguments: song,
    );
  }

  /// Navigate to metadata editor
  static void navigateToMetadataEditor(
    BuildContext context, {
    Map<String, dynamic>? song,
  }) {
    Navigator.pushNamed(
      context,
      metadataEditor,
      arguments: song,
    );
  }

  /// Navigate to search
  static void navigateToSearch(BuildContext context) {
    Navigator.pushNamed(context, search);
  }

  /// Navigate to statistics
  static void navigateToStatistics(BuildContext context) {
    Navigator.pushNamed(context, statistics);
  }

  /// Navigate to settings
  static void navigateToSettings(BuildContext context) {
    Navigator.pushNamed(context, settings);
  }
}
