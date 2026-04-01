import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../providers/audio_provider.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'now_playing_screen.dart';
import 'profile_screen.dart';

/// ============================================
/// MAIN SCREEN - NAVIGATION MUDOO
/// ============================================
/// Conteneur principal avec navigation inférieure
/// Intègre: Home, Library, Profile + Mini Player

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeScreen(),
    const LibraryScreen(),
    const ProfileScreen(),
  ];

  final List<_NavItem> _navItems = const [
    _NavItem(
      label: 'Accueil',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    _NavItem(
      label: 'Bibliothèque',
      icon: Icons.library_music_outlined,
      selectedIcon: Icons.library_music_rounded,
    ),
    _NavItem(
      label: 'Profil',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: MudooTheme.background,
        body: Stack(
          children: [
            // Écran actif
            IndexedStack(index: _currentIndex, children: _screens),

            // Mini Player (visible uniquement si une chanson est en cours)
            Positioned(
              left: 0,
              right: 0,
              bottom: 64,
              child: _buildMiniPlayer(),
            ),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildMiniPlayer() {
    final audioState = ref.watch(audioStateProvider);
    final currentSong = audioState.currentSong;
    final isPlaying = audioState.isPlaying;

    if (currentSong == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        HapticService().tap();
        _openFullPlayer(currentSong);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: MudooTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(
            color: MudooTheme.accent.withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            ...MudooTheme.shadowLg,
            BoxShadow(
              color: MudooTheme.accent.withValues(alpha: 0.1),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          children: [
            // Cover miniature
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: MudooTheme.accentGradient,
                borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
              ),
              child: const Icon(
                Icons.music_note_rounded,
                color: MudooTheme.onBackground,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    currentSong.title,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: MudooTheme.onBackground,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currentSong.artist,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: MudooTheme.onSurfaceMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // Contrôles
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.skip_previous_rounded),
                  color: MudooTheme.onSurface,
                  onPressed: () {
                    HapticService().tap();
                    ref.read(audioStateProvider.notifier).previous();
                  },
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    gradient: MudooTheme.accentGradient,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    color: MudooTheme.onBackground,
                    onPressed: () {
                      HapticService().action();
                      if (isPlaying) {
                        ref.read(audioStateProvider.notifier).pause();
                      } else {
                        ref.read(audioStateProvider.notifier).play();
                      }
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.skip_next_rounded),
                  color: MudooTheme.onSurface,
                  onPressed: () {
                    HapticService().tap();
                    ref.read(audioStateProvider.notifier).next();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: MudooTheme.surface,
        border: Border(top: BorderSide(color: MudooTheme.outline, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_navItems.length, (index) {
              final item = _navItems[index];
              final isSelected = index == _currentIndex;

              return GestureDetector(
                onTap: () {
                  HapticService().tap();
                  setState(() {
                    _currentIndex = index;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? MudooTheme.accent.withValues(alpha: 0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSelected ? item.selectedIcon : item.icon,
                        color: isSelected
                            ? MudooTheme.accent
                            : MudooTheme.onSurfaceMuted,
                        size: 24,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: isSelected
                              ? MudooTheme.accent
                              : MudooTheme.onSurfaceMuted,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  void _openFullPlayer(dynamic song) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NowPlayingScreen(
          song: song != null
              ? {'title': song.title, 'artist': song.artist}
              : null,
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}
