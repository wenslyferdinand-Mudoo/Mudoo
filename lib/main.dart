import 'package:flutter/material.dart';
// import 'package:firebase_core/firebase_core.dart'; // TODO: Ajouter firebase_core au pubspec
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/player_screen.dart';
import 'screens/profile_screen.dart';
import 'services/audio_service.dart';
import 'services/auth_service.dart';
import 'models/audio_model.dart';

/// Point d'entrée principal de l'application Mudoo
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialiser Firebase (décommenter après ajout de firebase_core)
  // await Firebase.initializeApp();
  
  // Initialiser les services
  await AudioService().initialize();
  // await AuthService().initialize(); // Décommenter quand AuthService est prêt
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AudioProvider()),
        // ChangeNotifierProvider(create: (_) => AuthProvider()), // Décommenter quand AuthService est prêt
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const MudooApp(),
    ),
  );
}

/// Application principale Mudoo
class MudooApp extends StatelessWidget {
  const MudooApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          title: 'Mudoo',
          debugShowCheckedModeBanner: false,
          
          // Thèmes
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          
          // Route initiale
          initialRoute: '/',
          
          // Routes de l'application
          routes: {
            '/': (context) => const MainScreen(),
            '/home': (context) => const HomeScreen(),
            '/library': (context) => const LibraryScreen(),
            '/player': (context) => const PlayerScreen(),
            '/profile': (context) => const ProfileScreen(),
          },
          
          // Gestion des routes dynamiques
          onGenerateRoute: (settings) {
            switch (settings.name) {
              case '/player':
                return MaterialPageRoute(
                  builder: (context) => const PlayerScreen(),
                );
              default:
                return null;
            }
          },
          
          // Page d'erreur
          onUnknownRoute: (settings) {
            return MaterialPageRoute(
              builder: (context) => Scaffold(
                body: Center(
                  child: Text(
                    'Page non trouvée: ${settings.name}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Écran principal avec navigation
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  
  final List<Widget> _screens = [
    const HomeScreen(),
    const LibraryScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: const Color(0xFF2D2D44),
        selectedItemColor: const Color(0xFF6C5CE7),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Accueil',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music),
            label: 'Bibliothèque',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

/// Provider pour la gestion de l'état audio
class AudioProvider extends ChangeNotifier {
  final AudioService _audioService = AudioService();
  
  PlayerState _state = const PlayerState();
  List<Song> _queue = [];
  
  // Getters
  PlayerState get state => _state;
  List<Song> get queue => _queue;
  Song? get currentSong => _state.currentSong;
  
  AudioProvider() {
    _init();
  }
  
  void _init() {
    _audioService.stateStream.listen((newState) {
      _state = newState;
      notifyListeners();
    });
  }
  
  // Actions
  void playSong(Song song) {
    _audioService.playSong(song);
  }
  
  void playPause() {
    if (_state.playbackState == PlaybackState.playing) {
      _audioService.pause();
    } else {
      _audioService.resume();
    }
  }
  
  void next() {
    _audioService.next();
  }
  
  void previous() {
    _audioService.previous();
  }
  
  void seekTo(int position) {
    _audioService.seekTo(position);
  }
  
  void setVolume(double volume) {
    _audioService.setVolume(volume);
  }
  
  void toggleShuffle() {
    _audioService.setPlaybackMode(PlaybackMode.shuffle);
  }
  
  void toggleRepeat() {
    _audioService.setPlaybackMode(PlaybackMode.repeatAll);
  }
}

/// Provider pour la gestion de l'authentification
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  
  User? _user;
  bool _isLoading = true;
  String? _error;
  
  // Getters
  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _user != null;
  String? get error => _error;
  
  AuthProvider() {
    // Initialisation du provider d'authentification
  }
  
  // Actions
  Future<void> signIn(String email, String password) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      await _authService.signIn(email: email, password: password);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> signUp(String email, String password, String displayName) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      await _authService.signUp(username: displayName, email: email, password: password);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> signOut() async {
    await _authService.signOut();
  }
  
  Future<void> resetPassword(String email) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      await _authService.resetPassword(email);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  void clearError() {
    _error = null;
    notifyListeners();
  }
}

/// Provider pour la gestion du thème
class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  
  ThemeMode get themeMode => _themeMode;
  
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  
  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }
  
  void toggleTheme() {
    if (_themeMode == ThemeMode.light) {
      _themeMode = ThemeMode.dark;
    } else if (_themeMode == ThemeMode.dark) {
      _themeMode = ThemeMode.system;
    } else {
      // Si system, bascule vers l'opposé de la luminosité actuelle
      final brightness = WidgetsBinding.instance.window.platformBrightness;
      _themeMode = brightness == Brightness.dark 
          ? ThemeMode.light 
          : ThemeMode.dark;
    }
    notifyListeners();
  }
  
  void setDarkMode(bool isDark) {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}

/// Classe User pour l'authentification
class User {
  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final DateTime? createdAt;
  
  User({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.createdAt,
  });
}