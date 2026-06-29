import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/track_entity.dart';
import '../../../providers/audio_provider.dart';
import '../../../ui/theme/app_theme.dart';
import '../../../core/services/haptic_service.dart';
import '../../screens/now_playing_screen.dart';

/// ============================================
/// MINI PLAYER WIDGET — MUDOO
/// ============================================
/// Barre de lecture persistante en bas de l'écran,
/// affichée dès qu'une chanson est en cours.
/// Connecté à audioStateProvider via Riverpod.

class MiniPlayer extends ConsumerStatefulWidget {
  const MiniPlayer({super.key});

  @override
  ConsumerState<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends ConsumerState<MiniPlayer>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentTrack = ref.watch(currentTrackStreamProvider).valueOrNull;
    final isPlaying = ref.watch(isPlayingProvider).valueOrNull ?? false;
    final position = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final duration = ref.watch(durationProvider).valueOrNull ?? Duration.zero;

    if (isPlaying) {
      if (!_waveController.isAnimating) _waveController.repeat();
    } else {
      _waveController.stop();
    }

    if (currentTrack == null) return const SizedBox.shrink();

    final durMs = duration.inMilliseconds;
    final posMs = position.inMilliseconds;
    final progress = durMs > 0 ? (posMs / durMs).clamp(0.0, 1.0) : 0.0;

    return _buildMiniPlayer(
      context,
      currentTrack,
      isPlaying,
      progress,
    );
  }

  Widget _buildMiniPlayer(
    BuildContext context,
    TrackEntity track,
    bool isPlaying,
    double progress,
  ) {
    return GestureDetector(
      onTap: () {
        HapticService().tap();
        Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const NowPlayingScreen(),
            transitionsBuilder: (_, anim, __, child) => SlideTransition(
              position: Tween(begin: const Offset(0, 1), end: Offset.zero)
                  .animate(
                    CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
                  ),
              child: child,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: MudooTheme.spaceMd,
          vertical: MudooTheme.spaceSm,
        ),
        decoration: BoxDecoration(
          color: MudooTheme.surface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          border: Border.all(
            color: MudooTheme.accent.withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: MudooTheme.accent.withValues(alpha: 0.15),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Progress bar thin
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(MudooTheme.radiusLg),
              ),
              child: LinearProgressIndicator(
                value: progress.toDouble(),
                backgroundColor: MudooTheme.outline,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MudooTheme.accent,
                ),
                minHeight: 2,
              ),
            ),
            // Content row
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: MudooTheme.spaceMd,
                vertical: MudooTheme.spaceSm,
              ),
              child: Row(
                children: [
                  // Animated art
                  _buildArtWidget(isPlaying),
                  const SizedBox(width: MudooTheme.spaceMd),
                  // Song info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          track.title,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: MudooTheme.onBackground,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          track.artist,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: MudooTheme.accent),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Controls
                  IconButton(
                    icon: const Icon(Icons.skip_previous_rounded, size: 22),
                    color: MudooTheme.onSurface,
                    onPressed: () {
                      HapticService().tap();
                      ref.read(audioControlProvider).previous();
                    },
                  ),
                  GestureDetector(
                    onTap: () {
                      HapticService().action();
                      ref.read(audioControlProvider).playPause();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: MudooTheme.accentGradient,
                        shape: BoxShape.circle,
                        boxShadow: isPlaying ? MudooTheme.glowAccent : null,
                      ),
                      child: Icon(
                        isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: MudooTheme.onBackground,
                        size: 24,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next_rounded, size: 22),
                    color: MudooTheme.onSurface,
                    onPressed: () {
                      HapticService().tap();
                      ref.read(audioControlProvider).next();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArtWidget(bool isPlaying) {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (_, __) {
        final t = _waveController.value;
        return Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: MudooTheme.background,
            border: Border.all(
              color: MudooTheme.accent.withValues(
                alpha: isPlaying ? 0.5 + 0.3 * math.sin(t * 2 * math.pi) : 0.3,
              ),
              width: 2,
            ),
          ),
          child: const Icon(
            Icons.music_note_rounded,
            color: MudooTheme.accent,
            size: 20,
          ),
        );
      },
    );
  }
}
