import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Services
import 'services/audio_player_handler.dart';
import 'services/audio_service.dart' show AudioService;
import 'services/hive_database_service.dart';
import 'services/media_library_service.dart';
import 'services/database_service.dart';

// Providers
import 'providers/audio_provider.dart';

// UI
import 'ui/theme/app_theme.dart';
import 'ui/screens/main_screen.dart';

/// Point d'entrée principal de l'application Mudoo
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Configuration de l'orientation
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Configuration de la barre système
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: MudooTheme.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Initialiser les services
  await _initializeServices();

  // Démarrer l'application avec Riverpod
  runApp(
    const ProviderScope(
      child: MudooApp(),
    ),
  );
}

/// Initialiser tous les services requis
Future<void> _initializeServices() async {
  // 1. Hive Database (stockage rapide)
  await HiveDatabaseService().initialize();

  // 2. SQLite Database (données structurées)
  await DatabaseService().initialize();

  // 3. Media Library Service (scan musique)
  try {
    await MediaLibraryService().initialize();
  } catch (e) {
    print('MediaLibrary initialization warning: $e');
  }

  // 4. Audio Service (lecture audio)
  await AudioService().initialize();
}

/// Widget racine de l'application
class MudooApp extends ConsumerStatefulWidget {
  const MudooApp({super.key});

  @override
  ConsumerState<MudooApp> createState() => _MudooAppState();
}

class _MudooAppState extends ConsumerState<MudooApp> {
  AudioPlayerHandler? _audioHandler;

  @override
  void initState() {
    super.initState();
    _initAudioService();
  }

  Future<void> _initAudioService() async {
    // Initialiser le service audio en arrière-plan
    _audioHandler = await AudioService.init(
      builder: () => AudioPlayerHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.mudoo.audio',
        androidNotificationChannelName: 'Lecture audio',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: false,
        androidNotificationIcon: 'drawable/ic_notification',
      ),
    );

    // Connecter le handler au provider
    if (_audioHandler != null) {
      ref.read(audioStateProvider.notifier).initialize(_audioHandler!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mudoo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: MudooTheme.background,
        colorScheme: const ColorScheme.dark(
          primary: MudooTheme.accent,
          secondary: MudooTheme.secondaryAccent,
          surface: MudooTheme.surface,
          background: MudooTheme.background,
          onSurface: MudooTheme.onSurface,
        ),
      ),
      home: const MainScreen(),
    );
  }

  @override
  void dispose() {
    _audioHandler?.dispose();
    super.dispose();
  }
}
