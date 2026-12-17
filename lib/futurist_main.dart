import 'dart:async';
import 'package:flutter/material.dart';
import 'core/futurist_theme.dart';
import 'widgets/futurist_widgets.dart';
// NOTE: Futurist screens not implemented yet - using standard screens
// import 'screens/futurist_home_screen.dart';
// import 'screens/futurist_library_screen.dart';
// import 'screens/futurist_player_screen.dart';
// import 'screens/futurist_profile_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/library_screen.dart';
// import 'ui/screens/search_screen.dart';  // Désactivé - non utilisé
import 'ui/screens/profile_screen.dart';
import 'models/audio_model.dart';
import 'core/logger.dart';
import 'services/audio_service.dart';

/// Application principale Mudoo avec interface semi-futuriste
/// Design moderne, néon, effets glow et animations fluides
class MudooFuturistApp extends StatelessWidget {
  const MudooFuturistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mudoo - Lecteur Musical Intelligent',
      debugShowCheckedModeBanner: false,

      // Thème semi-futuriste
      theme: FuturistTheme.darkTheme,

      // Localisation
      localizationsDelegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('fr', 'FR'),
        Locale('en', 'US'),
        Locale('ht'), // Haitian Creole - fallback to French
      ],

      // Page d'accueil
      home: const MudooFuturistHomePage(),
    );
  }
}

/// Page principale avec navigation semi-futuriste
class MudooFuturistHomePage extends StatefulWidget {
  const MudooFuturistHomePage({super.key});

  @override
  State<MudooFuturistHomePage> createState() => _MudooFuturistHomePageState();
}

class _MudooFuturistHomePageState extends State<MudooFuturistHomePage>
    with TickerProviderStateMixin {
  late AnimationController _splashController;
  late AnimationController _mainController;

  final int _currentIndex = 0;
  bool _showSplash = true;
  Song? _currentPlayingSong;

  // Audio service integration
  final AudioPlayerService _audioService = AudioPlayerService.instance;
  StreamSubscription<PlayerState>? _audioStateSubscription;

  // Écrans - Utilisation des écrans standard pendant développement futurist
  final List<Widget> _screens = [
    const HomeScreen(),
    const LibraryScreen(),
    const SearchScreen(),
    const ProfileScreen(),
  ];

  // Animations
  late Animation<double> _splashFadeAnimation;
  late Animation<double> _splashScaleAnimation;
  late Animation<double> _mainFadeAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startSplashAnimation();
    _initializeAudioListeners();
  }

  @override
  void dispose() {
    _splashController.dispose();
    _mainController.dispose();

    // Cancel audio state subscription to prevent memory leaks
    _audioStateSubscription?.cancel();

    super.dispose();
  }

  void _initializeAnimations() {
    // Splash animation
    _splashController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _splashFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _splashController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeInOut),
      ),
    );

    _splashScaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _splashController,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );

    // Main content animation
    _mainController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _mainFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _mainController, curve: Curves.easeInOut),
    );
  }

  void _startSplashAnimation() {
    _splashController.forward();

    // Transition vers l'application principale
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        setState(() => _showSplash = false);
        _mainController.forward();
      }
    });
  }

  void _initializeAudioListeners() {
    // Initialize audio service if not already done
    _audioService
        .initialize()
        .then((_) {
          // Subscribe to audio state changes
          _audioStateSubscription = _audioService.stateStream.listen((
            playerState,
          ) {
            if (mounted) {
              setState(() {
                _currentPlayingSong = playerState.currentSong;
              });
            }
          });

          // Set initial current song if available
          final currentState = _audioService.currentState;
          if (currentState.currentSong != null && mounted) {
            setState(() {
              _currentPlayingSong = currentState.currentSong;
            });
          }
        })
        .catchError((error) {
          Logger.error('Failed to initialize audio service: $error');
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: _showSplash ? _buildSplashScreen() : _buildMainApp(),
    );
  }

  Widget _buildSplashScreen() {
    return AnimatedBuilder(
      animation: _splashController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _splashFadeAnimation,
          child: ScaleTransition(
            scale: _splashScaleAnimation,
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.5,
                  colors: [
                    FuturistTheme.neonPurple.withValues(alpha: 0.3),
                    FuturistTheme.neonBlue.withValues(alpha: 0.2),
                    const Color(0xFF0A0A0F),
                  ],
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo Mudoo avec effet glow
                    AnimatedBuilder(
                      animation: _splashController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _splashController.value * 0.1,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: FuturistTheme.primaryGradient,
                              boxShadow: [
                                BoxShadow(
                                  color: FuturistTheme.neonPurple.withValues(
                                    alpha: _splashFadeAnimation.value * 0.6,
                                  ),
                                  blurRadius: 30,
                                  spreadRadius: 0,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.music_note,
                              color: Colors.white,
                              size: 60,
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 40),

                    // Titre avec animation
                    AnimatedBuilder(
                      animation: _splashController,
                      builder: (context, child) {
                        return FadeTransition(
                          opacity: _splashFadeAnimation,
                          child: SlideTransition(
                            position:
                                Tween<Offset>(
                                  begin: const Offset(0, 0.5),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: _splashController,
                                    curve: const Interval(
                                      0.3,
                                      0.8,
                                      curve: Curves.easeOutBack,
                                    ),
                                  ),
                                ),
                            child: Column(
                              children: [
                                const Text(
                                  'MUDOO',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 48,
                                    fontWeight: FontWeight.w200,
                                    letterSpacing: 4.0,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Lecteur Musical Intelligent',
                                  style: TextStyle(
                                    color: FuturistTheme.neonBlue.withValues(
                                      alpha: 0.8,
                                    ),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w300,
                                    letterSpacing: 2.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 60),

                    // Indicateur de chargement
                    AnimatedBuilder(
                      animation: _splashController,
                      builder: (context, child) {
                        return FadeTransition(
                          opacity: _splashFadeAnimation,
                          child: SizedBox(
                            width: 200,
                            child: LinearProgressIndicator(
                              value: _splashController.value,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.1,
                              ),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                FuturistTheme.neonBlue,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMainApp() {
    return AnimatedBuilder(
      animation: _mainController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _mainFadeAnimation,
          child: Stack(
            children: [
              // Écran principal
              IndexedStack(index: _currentIndex, children: _screens),

              // Mini-lecteur flottant (si une chanson est en lecture)
              if (_currentPlayingSong != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 80, // Au-dessus de la barre de navigation
                  child: _buildMiniPlayer(),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMiniPlayer() {
    return GestureDetector(
      onTap: _openPlayer,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: FuturistTheme.neonBlue.withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: FuturistTheme.neonBlue.withValues(alpha: 0.3),
              blurRadius: 20,
              spreadRadius: 0,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            // Cover art
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: [
                    FuturistTheme.neonPurple.withValues(alpha: 0.3),
                    FuturistTheme.neonBlue.withValues(alpha: 0.3),
                  ],
                ),
                border: Border.all(
                  color: FuturistTheme.neonBlue.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  _currentPlayingSong!.albumArt,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.music_note,
                      color: FuturistTheme.neonBlue.withValues(alpha: 0.7),
                      size: 24,
                    );
                  },
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Informations de la chanson
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _currentPlayingSong!.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _currentPlayingSong!.artist,
                    style: TextStyle(
                      color: FuturistTheme.neonBlue.withValues(alpha: 0.8),
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Boutons de contrôle
            Row(
              children: [
                // Pause/Play
                GestureDetector(
                  onTap: _togglePlayPause,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: FuturistTheme.primaryGradient,
                      boxShadow: [
                        BoxShadow(
                          color: FuturistTheme.neonPurple.withValues(
                            alpha: 0.4,
                          ),
                          blurRadius: 12,
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: Icon(
                      _audioService.isPlaying.value
                          ? Icons.pause
                          : Icons.play_arrow,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Suivant
                GestureDetector(
                  onTap: _playNext,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.1),
                          Colors.white.withValues(alpha: 0.05),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      Icons.skip_next,
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openPlayer() {
    // Navigate to player screen when implemented
    // For now, show a placeholder navigation
    Logger.info('Open player - Navigation to player screen');

    // Future implementation:
    // Navigator.push(
    //   context,
    //   MaterialPageRoute(builder: (context) => FuturistPlayerScreen()),
    // );
  }

  void _togglePlayPause() {
    if (_audioService.isPlaying.value) {
      _audioService.pause();
    } else {
      _audioService.play();
    }
    Logger.info('Toggle play/pause');
  }

  void _playNext() {
    _audioService.next();
    Logger.info('Play next song');
  }
}

/// Écran de recherche semi-futuriste
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Header de recherche
              Row(
                children: [
                  Expanded(
                    child: FuturistSearchBar(
                      hintText: 'Rechercher musique, artistes...',
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _isSearching = value.isNotEmpty;
                        });
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Contenu de recherche
              Expanded(
                child: _isSearching
                    ? _buildSearchResults()
                    : _buildSearchSuggestions(),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: FuturistBottomNavigation(
        currentIndex: 2,
        onTap: _onBottomNavTap,
      ),
    );
  }

  Widget _buildSearchSuggestions() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Recherches populaires',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 16),
          // Suggestions de recherche
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                [
                  'Daft Punk',
                  'The Weeknd',
                  'Electronic',
                  'Chill',
                  'Workout',
                  'Focus',
                ].map((tag) {
                  return GestureDetector(
                    onTap: () {
                      _searchController.text = tag;
                      setState(() => _isSearching = true);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            FuturistTheme.neonBlue.withValues(alpha: 0.2),
                            FuturistTheme.neonBlue.withValues(alpha: 0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: FuturistTheme.neonBlue.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        tag,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    // Placeholder for search results
    // Future implementation: Connect to audio library for actual search
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search,
            color: FuturistTheme.neonBlue.withValues(alpha: 0.5),
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            'Search functionality coming soon',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 18,
              fontWeight: FontWeight.w300,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Connect to audio library to enable search',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.4),
              fontSize: 14,
              fontWeight: FontWeight.w300,
            ),
          ),
        ],
      ),
    );
  }

  void _onBottomNavTap(int index) {
    if (index != 2) {
      Navigator.pop(context);
    }
  }
}
