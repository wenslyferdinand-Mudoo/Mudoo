// cspell:disable
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/track_entity.dart';
import '../../services/unified_audio_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_extensions.dart';
import '../widgets/common/marquee_text.dart';
import '../widgets/common/playing_indicator.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'futurist_now_playing_screen.dart';
import 'playlists_screen.dart';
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
    const PlaylistsScreen(),
    const ProfileScreen(),
  ];

  static const List<_NavItem> _navItems = [
    _NavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded),
    _NavItem(
      icon: Icons.library_music_outlined,
      selectedIcon: Icons.library_music_rounded,
    ),
    _NavItem(
      icon: Icons.queue_music_outlined,
      selectedIcon: Icons.queue_music_rounded,
    ),
    _NavItem(
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.isDarkMode
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: context.adaptiveBackground,
        body: Column(
          children: [
            // Écran actif
            Expanded(
              child: IndexedStack(index: _currentIndex, children: _screens),
            ),

            // Mini Player (visible uniquement si une chanson est en cours)
            _buildMiniPlayer(),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildMiniPlayer() {
    if (!UnifiedAudioService.isInitialized) return const SizedBox.shrink();

    final audioService = UnifiedAudioService.instance;

    return ValueListenableBuilder(
      valueListenable: audioService.currentTrack,
      builder: (context, currentTrack, _) {
        if (currentTrack == null) return const SizedBox.shrink();

        return ValueListenableBuilder<bool>(
          valueListenable: audioService.isPlaying,
          builder: (context, isPlaying, _) {
            return ValueListenableBuilder<Duration>(
              valueListenable: audioService.position,
              builder: (context, position, _) {
                return ValueListenableBuilder<Duration>(
                  valueListenable: audioService.duration,
                  builder: (context, duration, _) {
                    final durMs = duration.inMilliseconds;
                    final posMs = position.inMilliseconds;
                    final progress = durMs > 0
                        ? (posMs / durMs).clamp(0.0, 1.0)
                        : 0.0;
                    return _buildMiniPlayerContent(
                      currentTrack,
                      isPlaying,
                      progress,
                      posMs,
                      durMs,
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildMiniPlayerContent(
    TrackEntity currentTrack,
    bool isPlaying,
    double progress,
    int posMs,
    int durMs,
  ) {
    return GestureDetector(
      onTap: () {
        HapticService().tap();
        _openFullPlayer(currentTrack);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: context.adaptiveSurfaceElevated,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(MudooTheme.radiusMd),
              ),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: MudooTheme.outline.withValues(alpha: 0.3),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MudooTheme.accent,
                ),
                minHeight: 2,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  // Cover miniature — animated bars while playing
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: MudooTheme.accent,
                      borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                    ),
                    child: isPlaying
                        ? const Center(
                            child: PlayingBarsIndicator(
                              color: Colors.white,
                              height: 16,
                              barWidth: 3,
                              gap: 3,
                            ),
                          )
                        : const Icon(
                            Icons.music_note_rounded,
                            color: Colors.white,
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
                        MarqueeText(
                          currentTrack.displayTitle,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: context.adaptiveText,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          durMs > 0
                              ? '${currentTrack.displayArtist} · ${_fmtMs(posMs)} / ${_fmtMs(durMs)}'
                              : currentTrack.displayArtist,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: context.adaptiveMutedText),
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
                        color: context.adaptiveTextOnSurface,
                        onPressed: () {
                          HapticService().tap();
                          UnifiedAudioService.instance.previous();
                        },
                      ),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: MudooTheme.accent,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          color: Colors.white,
                          onPressed: () {
                            HapticService().action();
                            if (isPlaying) {
                              UnifiedAudioService.instance.pause();
                            } else {
                              UnifiedAudioService.instance.play();
                            }
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.skip_next_rounded),
                        color: context.adaptiveTextOnSurface,
                        onPressed: () {
                          HapticService().tap();
                          UnifiedAudioService.instance.next();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    final l10n = AppLocalizations.of(context);
    final labels = [l10n.home, l10n.library, l10n.playlists, l10n.profile];
    return Container(
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        border: Border(
          top: BorderSide(color: context.adaptiveOutline, width: 1),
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
                            : context.adaptiveMutedText,
                        size: 24,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        labels[index],
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: isSelected
                              ? MudooTheme.accent
                              : context.adaptiveMutedText,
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

  String _fmtMs(int ms) {
    final d = Duration(milliseconds: ms);
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _openFullPlayer(TrackEntity track) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => NowPlayingScreen(
          song: {'title': track.displayTitle, 'artist': track.displayArtist},
        ),
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;

  const _NavItem({required this.icon, required this.selectedIcon});
}
