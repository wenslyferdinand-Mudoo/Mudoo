// cspell:disable
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/track_entity.dart';
import '../../services/unified_audio_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_extensions.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'futurist_now_playing_screen.dart';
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

  static const List<_NavItem> _navItems = [
    _NavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded),
    _NavItem(
      icon: Icons.library_music_outlined,
      selectedIcon: Icons.library_music_rounded,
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
        body: Stack(
          children: [
            // Écran actif
            IndexedStack(index: _currentIndex, children: _screens),

            // Mini Player — attached just above bottom nav
            Positioned(left: 0, right: 0, bottom: 8, child: _buildMiniPlayer()),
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

  Widget _buildCoverArt(TrackEntity track, bool isPlaying) {
    final hasArt = track.coverUrl != null && track.coverUrl!.isNotEmpty;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
        gradient: hasArt ? null : MudooTheme.accentGradient,
        boxShadow: isPlaying
            ? [
                BoxShadow(
                  color: MudooTheme.accent.withValues(alpha: 0.25),
                  blurRadius: 10,
                  spreadRadius: 0,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
        child: hasArt
            ? Image.file(
                File(track.coverUrl!),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.music_note_rounded,
                  color: context.adaptiveText,
                  size: 24,
                ),
              )
            : Icon(
                Icons.music_note_rounded,
                color: context.adaptiveText,
                size: 24,
              ),
      ),
    );
  }

  Widget _buildMiniPlayerContent(
    TrackEntity currentTrack,
    bool isPlaying,
    double progress,
  ) {
    return GestureDetector(
      onTap: () {
        HapticService().tap();
        _openFullPlayer(currentTrack);
      },
      onHorizontalDragEnd: (details) {
        if (details.primaryVelocity == null) return;
        if (details.primaryVelocity! < -300) {
          HapticService().tap();
          UnifiedAudioService.instance.next();
        } else if (details.primaryVelocity! > 300) {
          HapticService().tap();
          UnifiedAudioService.instance.previous();
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: context.adaptiveSurfaceElevated,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(
            color: MudooTheme.accent.withValues(alpha: 0.25),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 16,
              spreadRadius: 0,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: MudooTheme.accent.withValues(alpha: 0.07),
              blurRadius: 14,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(MudooTheme.radiusMd),
              ),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 300),
                builder: (_, v, __) => LinearProgressIndicator(
                  value: v,
                  backgroundColor: MudooTheme.outline.withValues(alpha: 0.3),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    MudooTheme.accent,
                  ),
                  minHeight: 2,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  // Cover art with real image
                  _buildCoverArt(currentTrack, isPlaying),
                  const SizedBox(width: 10),
                  // Info with animated track change
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween(
                                begin: const Offset(0.15, 0),
                                end: Offset.zero,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: Text(
                            currentTrack.title,
                            key: ValueKey(currentTrack.id),
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: context.adaptiveText,
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 2),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            currentTrack.artist,
                            key: ValueKey('${currentTrack.id}_a'),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: context.adaptiveMutedText),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Contrôles
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.skip_previous_rounded, size: 22),
                        color: context.adaptiveTextOnSurface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        onPressed: () {
                          HapticService().tap();
                          UnifiedAudioService.instance.previous();
                        },
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: MudooTheme.accentGradient,
                          shape: BoxShape.circle,
                          boxShadow: isPlaying
                              ? [
                                  BoxShadow(
                                    color: MudooTheme.accent.withValues(
                                      alpha: 0.38,
                                    ),
                                    blurRadius: 10,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                        child: IconButton(
                          icon: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              key: ValueKey(isPlaying),
                              size: 22,
                            ),
                          ),
                          padding: EdgeInsets.zero,
                          color: context.adaptiveText,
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
                        icon: const Icon(Icons.skip_next_rounded, size: 22),
                        color: context.adaptiveTextOnSurface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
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
    final labels = [l10n.home, l10n.library, l10n.profile];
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

  void _openFullPlayer(TrackEntity track) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => NowPlayingScreen(
          song: {'title': track.title, 'artist': track.artist},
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
