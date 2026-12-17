/// Constantes de l'application Mudoo
/// Contient toutes les valeurs constantes utilisées dans l'application
class AppConstants {
  // Informations sur l'application
  static const String appName = 'Mudoo';
  static const String appVersion = '1.0.0';

  // Couleurs principales
  static const int primaryColorValue = 0xFF6C5CE7;
  static const int backgroundColorValue = 0xFF1C1C2E;
  static const int surfaceColorValue = 0xFF2D2D44;
  static const int accentColorValue = 0xFFA29BFE;

  // Routes de navigation
  static const String homeRoute = '/home';
  static const String playerRoute = '/player';
  static const String libraryRoute = '/library';
  static const String profileRoute = '/profile';

  // Limites et valeurs par défaut
  static const int maxSearchResults = 50;
  static const int defaultVolume = 70;
  static const int crossfadeDuration = 3000; // millisecondes

  // Préférences utilisateur
  static const String prefDarkMode = 'dark_mode';
  static const String prefAutoPlay = 'auto_play';
  static const String prefAudioQuality = 'audio_quality';
  static const String prefNotifications = 'notifications';

  // Formats audio supportés
  static const List<String> supportedFormats = [
    'mp3',
    'flac',
    'wav',
    'aac',
    'm4a',
    'ogg',
  ];

  // Messages d'erreur
  static const String errorNoInternet = 'Aucune connexion Internet';
  static const String errorAudioNotFound = 'Fichier audio non trouvé';
  static const String errorPlaybackFailed = 'Échec de la lecture';
  static const String errorAuthFailed = "Échec de l'authentification";

  // Animations
  static const Duration defaultAnimationDuration = Duration(milliseconds: 300);
  static const Duration longAnimationDuration = Duration(milliseconds: 500);
  static const Duration shortAnimationDuration = Duration(milliseconds: 150);
}
