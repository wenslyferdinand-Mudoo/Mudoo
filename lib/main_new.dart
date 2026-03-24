import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'models/audio_model.dart';
import 'services/audio_service.dart';
import 'services/auth_service.dart';
import 'screens/home_screen.dart';
import 'screens/player_screen.dart';
import 'screens/library_screen.dart';
import 'screens/profile_screen.dart';
import 'widgets/mini_player.dart';

/// Point d'entrée principal de l'application Mudoo
/// Application de lecteur musical intelligent et privé
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialiser les services
  await AudioService().initialize();
  await AuthService().initialize();
  
  runApp(const MudooApp());
}

/// Application principale Mudoo
class MudooApp extends StatelessWidget {
  const MudooApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mudoo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const MainScreen(),
    );
  }
}

/// Écran principal avec navigation et mini-lecteur
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late AudioService _audioService;
  
  int _currentIndex = 0;
  bool _showMiniPlayer = false;

  @override
  void initState() {
    super.initState();
    _audioService = AudioService();
    
    // Écouter les changements d'état du lecteur
    _audioService.stateStream.listen((state) {
      setState(() {
        _showMiniPlayer = state.currentSong != null && 
                         state.playbackState != PlaybackState.stopped;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FloatingMiniPlayer(
        showCloseButton: false,
        onExpand: () => _navigateToPlayer(),
        child: IndexedStack(
          index: _currentIndex,
          children: [
            const HomeScreen(),
            const LibraryScreen(),
            const ProfileScreen(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  /// Construire la barre de navigation inférieure
  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C2E),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Mini player (si visible)
          if (_showMiniPlayer)
            const CompactMiniPlayer(),
          
          // Bottom navigation bar
          BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            backgroundColor: const Color(0xFF1C1C2E),
            selectedItemColor: const Color(0xFF6C5CE7),
            unselectedItemColor: Colors.white70,
            type: BottomNavigationBarType.fixed,
            elevation: 0,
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
        ],
      ),
    );
  }

  /// Naviguer vers l'écran du lecteur
  void _navigateToPlayer() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const PlayerScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.0, 1.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;

          final tween = Tween(begin: begin, end: end);
          final curvedAnimation = CurvedAnimation(
            parent: animation,
            curve: curve,
          );

          return SlideTransition(
            position: tween.animate(curvedAnimation),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }
}
