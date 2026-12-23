import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter/services.dart';
import 'package:audio_service/audio_service.dart' as audio_service;
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Services
import 'services/unified_audio_service.dart';
import 'services/app_event_service.dart';
import 'services/persistence_engine.dart';
import 'core/services/initialization_manager.dart';

// Core Engine - Event-driven workflow orchestrator & State Intelligence
import 'core_engine/core_engine.dart';

// Providers
import 'providers/locale_provider.dart';
import 'providers/theme_provider.dart';

// UI & Localization
import 'ui/theme/app_theme.dart';
import 'ui/screens/splash_screen.dart';
import 'localization/app_localizations.dart';
import 'core_engine/workflows/duplicate_workflow.dart';

/// Point d'entrée principal de l'application Mudoo
/// Navigator shared with external audio-intent handling.
final GlobalKey<NavigatorState> rootNavigatorKey =
    GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // L'overlay style sera défini dynamiquement dans MudooApp selon le thème

  // Initialiser tous les services de façon sécurisée — jamais de crash
  await InitializationManager().initialize();
  await _initializeAudioBackgroundService();
  _initializePersistenceServices();

  // Initialize and start the workflow orchestrator
  final orchestrator = _initOrchestrator();
  orchestrator.start();

  // Initialize and start the State Intelligence Layer
  final stateEngine = _initStateEngine(orchestrator.eventBus);
  stateEngine.start();

  runApp(
    ProviderScope(
      overrides: [
        orchestratorProvider.overrideWithValue(orchestrator),
        stateEngineProvider.overrideWithValue(stateEngine),
      ],
      child: const MudooApp(),
    ),
  );
}

/// Initialize the application event bus and its persistence subscriber.
/// This must run after UnifiedAudioService has completed initialization.
void _initializePersistenceServices() {
  try {
    AppEventService.instance.initialize();
    PersistenceEngine.instance.initialize();
    if (!PersistenceEngine.instance.isInitialized) {
      debugPrint(
        'PersistenceEngine initialization was skipped; persistence events are not subscribed.',
      );
    }
  } catch (error, stackTrace) {
    debugPrint('Persistence services initialization failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

/// Bind the already initialized singleton to the native audio_service host.
/// This runs once during application bootstrap, never from a widget lifecycle.
Future<void> _initializeAudioBackgroundService() async {
  if (!UnifiedAudioService.isInitialized) {
    await UnifiedAudioService.initialize();
  }
  try {
    await audio_service.AudioService.init(
      builder: () => UnifiedAudioService(),
      config: const audio_service.AudioServiceConfig(
        androidNotificationChannelId: 'com.mudoo.audio',
        androidNotificationChannelName: 'Mudoo Playback',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
        androidNotificationIcon: 'drawable/ic_notification',
      ),
    );
  } catch (error) {
    // Keep local playback available if the optional background host fails.
    debugPrint('Audio background host initialization failed: $error');
  }
}

/// Provider for accessing the State Engine throughout the app
final stateEngineProvider = Provider<StateEngine>((ref) {
  throw UnimplementedError('StateEngine not initialized');
});

/// Provider for accessing the orchestrator throughout the app
final orchestratorProvider = Provider<MudooOrchestrator>((ref) {
  throw UnimplementedError('Orchestrator not initialized');
});

/// Initialize the workflow orchestrator with all registered workflows
MudooOrchestrator _initOrchestrator() {
  final eventBus = EventBus();
  final registry = WorkflowRegistry();
  final resourceManager = ResourceManager();
  final scheduler = WorkflowScheduler(resourceManager: resourceManager);

  // Register workflows to event types
  registry.register(EventTypes.songPlayed, PlaybackWorkflow());
  registry.register(EventTypes.songPaused, PlaybackWorkflow());
  registry.register(EventTypes.songResumed, PlaybackWorkflow());
  registry.register(EventTypes.songSkipped, PlaybackWorkflow());

  registry.register(EventTypes.appOpened, AnalyticsWorkflow());
  registry.register(EventTypes.sessionStarted, AnalyticsWorkflow());
  registry.register(EventTypes.sessionEnded, AnalyticsWorkflow());
  registry.register(EventTypes.listeningTimeUpdated, AnalyticsWorkflow());

  registry.register(EventTypes.libraryScanStarted, ScanWorkflow());
  registry.register(EventTypes.libraryScanCompleted, ScanWorkflow());
  registry.register(EventTypes.newSongsAdded, ScanWorkflow());
  registry.register(EventTypes.duplicatesFound, ScanWorkflow());

  registry.register(EventTypes.newSongsAdded, DuplicateWorkflow());
  registry.register('SCAN_DUPLICATES_REQUESTED', DuplicateWorkflow());

  registry.register(EventTypes.userPreferenceDetected, AIPlaylistWorkflow());
  registry.register(EventTypes.sessionStarted, AIPlaylistWorkflow());

  final orchestrator = MudooOrchestrator(
    eventBus: eventBus,
    scheduler: scheduler,
    registry: registry,
  );

  return orchestrator;
}

/// Initialize the State Intelligence Layer
StateEngine _initStateEngine(EventBus eventBus) {
  final memory = StateMemory(maxHistorySize: 500);
  final analyzer = StateAnalyzer();
  final predictor = StatePredictor();
  final dispatcher = StateDispatcher(eventBus: eventBus);
  final rules = StateRules();

  final stateEngine = StateEngine(
    analyzer: analyzer,
    memory: memory,
    predictor: predictor,
    dispatcher: dispatcher,
    rules: rules,
  );

  return stateEngine;
}

class MudooApp extends ConsumerStatefulWidget {
  const MudooApp({super.key, this.home});

  /// Optional root widget for embedding and isolated UI tests.
  /// Production startup defaults to the permission-aware splash screen.
  final Widget? home;

  @override
  ConsumerState<MudooApp> createState() => _MudooAppState();
}

class _MudooAppState extends ConsumerState<MudooApp>
    with WidgetsBindingObserver {
  ThemeMode? _lastThemeMode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final themeMode = ref.watch(themeModeProvider);
    if (_lastThemeMode != themeMode) {
      _lastThemeMode = themeMode;
      _updateSystemUI(themeMode);
    }
  }

  @override
  void didChangePlatformBrightness() {
    // Handle system theme changes
    final brightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final themeMode = ref.read(themeModeProvider);
    if (themeMode == ThemeMode.system) {
      _updateSystemUI(ThemeMode.system, brightness: brightness);
    }
  }

  void _updateSystemUI(ThemeMode themeMode, {Brightness? brightness}) {
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            (brightness ??
                    WidgetsBinding
                        .instance
                        .platformDispatcher
                        .platformBrightness) ==
                Brightness.dark);

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: isDark
            ? MudooTheme.background
            : MudooTheme.lightBackground,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    final locale = ref.watch(localeProvider);

    // MudooMaterialLocalizationsDelegate handles ht→fr fallback internally,
    // so we pass the real locale directly — no Localizations.override needed.
    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: 'Mudoo',
      debugShowCheckedModeBanner: false,
      theme: MudooTheme.lightTheme,
      darkTheme: MudooTheme.darkTheme,
      themeMode: themeMode,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: widget.home ?? const SplashScreen(),
    );
  }
}
