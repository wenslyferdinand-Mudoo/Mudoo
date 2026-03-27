import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'profile_screen.dart';
import '../widgets/common/section_header_widget.dart';

/// ============================================
/// MAIN SCREEN - NAVIGATION MUDOO
/// ============================================
/// Conteneur principal avec navigation inférieure
/// Intègre: Home, Library, Profile + Mini Player

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  bool _showMiniPlayer = true;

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
            IndexedStack(
              index: _currentIndex,
              children: _screens,
            ),

            // Mini Player
            if (_showMiniPlayer)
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
    return GestureDetector(
      onTap: () => _openFullPlayer(),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: MudooTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(
            color: MudooTheme.accent.withOpacity(0.3),
            width: 1,
          ),
          boxShadow: [
            ...MudooTheme.shadowLg,
            BoxShadow(
              color: MudooTheme.accent.withOpacity(0.1),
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
                    'Lanmou San Fin',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: MudooTheme.onBackground,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Kassav'",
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
                  onPressed: _previous,
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: MudooTheme.accentGradient,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.pause_rounded),
                    color: MudooTheme.onBackground,
                    onPressed: _playPause,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.skip_next_rounded),
                  color: MudooTheme.onSurface,
                  onPressed: _next,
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
      decoration: BoxDecoration(
        color: MudooTheme.surface,
        border: Border(
          top: BorderSide(
            color: MudooTheme.outline,
            width: 1,
          ),
        ),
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
                  setState(() {
                    _currentIndex = index;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? MudooTheme.accent.withOpacity(0.1)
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
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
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

  void _openFullPlayer() {
    debugPrint('Opening full player...');
  }

  void _playPause() {
    debugPrint('Play/Pause');
  }

  void _previous() {
    debugPrint('Previous track');
  }

  void _next() {
    debugPrint('Next track');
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
