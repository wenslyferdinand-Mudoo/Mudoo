import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:audio_service/audio_service.dart' as audio_service;
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Services
import 'services/audio_player_handler.dart';
import 'core/services/initialization_manager.dart';

// Providers
import 'providers/audio_provider.dart';
import 'providers/theme_provider.dart';

// UI & Localization
import 'ui/theme/app_theme.dart';
import 'ui/screens/main_screen.dart';
import 'localization/app_localizations.dart';

/// Point d'entrée principal de l'application Mudoo
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: MudooTheme.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Initialiser tous les services de façon sécurisée — jamais de crash
  await InitializationManager().initialize();

  runApp(const ProviderScope(child: MudooApp()));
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
    _audioHandler = await audio_service.AudioService.init(
      builder: () => AudioPlayerHandler(),
      config: const audio_service.AudioServiceConfig(
        androidNotificationChannelId: 'com.mudoo.audio',
        androidNotificationChannelName: 'Audio playback',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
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
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Mudoo',
      debugShowCheckedModeBanner: false,
      theme: MudooTheme.lightTheme,
      darkTheme: MudooTheme.darkTheme,
      themeMode: themeMode,
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: const MainScreen(),
    );
  }

  @override
  void dispose() {
    _audioHandler?.dispose();
    super.dispose();
  }
}
