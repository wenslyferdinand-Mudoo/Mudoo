import 'dart:math' as math;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/audio_model.dart';
import '../../../models/track_entity.dart';
import '../../../ui/theme/app_theme.dart';
import '../../../core/services/haptic_service.dart';
import '../../../services/unified_audio_service.dart';
import '../../../providers/audio_provider.dart';
import '../../screens/futurist_now_playing_screen.dart';
import '../../../localization/app_localizations.dart';

// ─── Local neon palette ───────────────────────────────────────────────────────
const Color _kCyan = Color(0xFF00D1FF);
const Color _kPink = Color(0xFFFF6B9D);

/// Variante d'affichage du widget lecteur.
enum PlayerWidgetVariant {
  /// Grande carte avec pochette, barre de progression, tous les contrôles.
  full,

  /// Barre compacte horizontale : titre + contrôles essentiels.
  mini,
}

// ─────────────────────────────────────────────────────────────────────────────
/// Widget lecteur de musique Mudoo — moderne, futuriste, production-ready.
/// Connecté à [audioStateProvider] via Riverpod.
/// Deux variantes : [PlayerWidgetVariant.full] et [PlayerWidgetVariant.mini].
// ─────────────────────────────────────────────────────────────────────────────
class MusicPlayerWidget extends ConsumerStatefulWidget {
  final PlayerWidgetVariant variant;

  const MusicPlayerWidget({super.key, this.variant = PlayerWidgetVariant.full});

  @override
  ConsumerState<MusicPlayerWidget> createState() => _MusicPlayerWidgetState();
}

class _MusicPlayerWidgetState extends ConsumerState<MusicPlayerWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _rotationController;
  late VoidCallback _playingListener;

  // Local favorite toggle (visual only — full persistence via PlayHistoryService)
  bool _liked = false;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    // Sync rotation to playing state — stored as field for proper cleanup
    _playingListener = () {
      if (!mounted) return;
      if (UnifiedAudioService.instance.isPlaying.value) {
        if (!_rotationController.isAnimating) _rotationController.repeat();
      } else {
        _rotationController.stop();
      }
    };
    UnifiedAudioService.instance.isPlaying.addListener(_playingListener);
    if (UnifiedAudioService.instance.isPlaying.value) {
      _rotationController.repeat();
    }
  }

  @override
  void dispose() {
    UnifiedAudioService.instance.isPlaying.removeListener(_playingListener);
    _rotationController.dispose();
    super.dispose();
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  String _fmtDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Widget _albumArt({required bool playing, required double size}) {
    final track = UnifiedAudioService.instance.currentTrack.value;
    final hasArt = track?.coverUrl != null && track!.coverUrl!.isNotEmpty;

    return AnimatedBuilder(
      animation: _rotationController,
      builder: (_, child) {
        return Transform.rotate(
          angle: _rotationController.value * 2 * math.pi,
          child: child,
        );
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [MudooTheme.surface, MudooTheme.surfaceVariant],
          ),
          border: Border.all(
            color: MudooTheme.accent.withValues(alpha: 0.6),
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: MudooTheme.accent.withValues(alpha: playing ? 0.4 : 0.15),
              blurRadius: playing ? 20 : 8,
              spreadRadius: playing ? 3 : 0,
            ),
            BoxShadow(
              color: _kCyan.withValues(alpha: playing ? 0.2 : 0.05),
              blurRadius: 30,
            ),
          ],
        ),
        child: ClipOval(
          child: hasArt
              ? Image.file(
                  File(track.coverUrl!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _artIcon(size),
                )
              : _artIcon(size),
        ),
      ),
    );
  }

  Widget _artIcon(double size) {
    return Center(
      child: Icon(
        Icons.music_note_rounded,
        color: MudooTheme.accent,
        size: size * 0.45,
      ),
    );
  }

  // ─── Play / Pause button ─────────────────────────────────────────────────

  Widget _playPauseButton({required bool playing, required double size}) {
    return GestureDetector(
      onTap: () {
        HapticService().action();
        final audioController = UnifiedAudioService.instance;
        if (playing) {
          audioController.pause();
        } else {
          audioController.play();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: playing
              ? MudooTheme.accentGradient
              : const LinearGradient(
                  colors: [MudooTheme.surfaceElevated, MudooTheme.surface],
                ),
          boxShadow: playing
              ? [
                  BoxShadow(
                    color: MudooTheme.accent.withValues(alpha: 0.5),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ]
              : null,
          border: Border.all(
            color: MudooTheme.accent.withValues(alpha: playing ? 0 : 0.5),
            width: 1.5,
          ),
        ),
        child: Icon(
          playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          color: MudooTheme.onBackground,
          size: size * 0.5,
        ),
      ),
    );
  }

  // ─── Shuffle icon color ───────────────────────────────────────────────────

  Color _shuffleColor(PlaybackMode mode) {
    return mode == PlaybackMode.shuffle
        ? MudooTheme.accent
        : MudooTheme.onSurfaceMuted;
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  BUILD — 100% reactive via AudioStateListener
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final audioController = UnifiedAudioService.instance;

    return AudioStateListener(
      builder: (context, state, ref) {
        if (widget.variant == PlayerWidgetVariant.mini) {
          return _buildMini(
            state.currentTrack,
            state.isPlaying,
            state.position,
            state.duration,
            state.playbackMode,
            audioController,
            context,
            l10n,
          );
        }
        return _buildFull(
          state.currentTrack,
          state.isPlaying,
          state.position,
          state.duration,
          state.playbackMode,
          audioController,
          context,
          l10n,
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  FULL VARIANT
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildFull(
    TrackEntity? track,
    bool isPlaying,
    Duration position,
    Duration duration,
    PlaybackMode playbackMode,
    UnifiedAudioService audioController,
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final durMs = duration.inMilliseconds;
    final posMs = position.inMilliseconds;
    final progress = durMs > 0 ? (posMs / durMs).clamp(0.0, 1.0) : 0.0;

    return GestureDetector(
      onTap: () {
        if (track != null) {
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
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MudooTheme.radiusXl),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A1A28), Color(0xFF0F0F1A)],
          ),
          border: Border.all(
            color: MudooTheme.accent.withValues(alpha: 0.25),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: MudooTheme.accent.withValues(alpha: 0.12),
              blurRadius: 24,
              spreadRadius: 0,
              offset: const Offset(0, 8),
            ),
            BoxShadow(color: _kCyan.withValues(alpha: 0.06), blurRadius: 40),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header bar ─────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MudooTheme.spaceMd,
                MudooTheme.spaceMd,
                MudooTheme.spaceMd,
                0,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MudooTheme.spaceSm,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(MudooTheme.radiusXs),
                      color: MudooTheme.accent.withValues(alpha: 0.15),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isPlaying
                                ? MudooTheme.success
                                : MudooTheme.onSurfaceMuted,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isPlaying ? l10n.nowPlaying : 'MUDOO',
                          style: const TextStyle(
                            color: MudooTheme.accent,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.settings_rounded,
                    size: 16,
                    color: MudooTheme.onSurfaceMuted,
                  ),
                ],
              ),
            ),

            // ── Pochette + info ─────────────────────────────
            Padding(
              padding: const EdgeInsets.all(MudooTheme.spaceMd),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _albumArt(playing: isPlaying, size: 72),
                  const SizedBox(width: MudooTheme.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track?.title ?? l10n.noMusic,
                          style: const TextStyle(
                            color: MudooTheme.onBackground,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          track != null
                              ? '${track.artist}  •  ${track.album}'
                              : l10n.noMusic,
                          style: const TextStyle(
                            color: MudooTheme.onSurfaceMuted,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        // mini progress inside info column
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: MudooTheme.outline,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isPlaying
                                  ? MudooTheme.accent
                                  : MudooTheme.onSurfaceMuted,
                            ),
                            minHeight: 3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Barre de progression avec timestamps ─────────
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: MudooTheme.spaceMd,
              ),
              child: Column(
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 5,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 14,
                      ),
                      activeTrackColor: MudooTheme.accent,
                      inactiveTrackColor: MudooTheme.outline,
                      thumbColor: MudooTheme.onBackground,
                      overlayColor: MudooTheme.accent.withValues(alpha: 0.2),
                    ),
                    child: Slider(
                      value: progress,
                      onChanged: track == null
                          ? null
                          : (v) {
                              final target = Duration(
                                milliseconds: (v * durMs).round(),
                              );
                              audioController.seek(target);
                            },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _fmtDuration(position),
                          style: const TextStyle(
                            color: MudooTheme.onSurfaceMuted,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          duration.inMilliseconds > 0
                              ? _fmtDuration(duration)
                              : '--:--',
                          style: const TextStyle(
                            color: MudooTheme.onSurfaceMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Contrôles ─────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MudooTheme.spaceSm,
                MudooTheme.spaceSm,
                MudooTheme.spaceSm,
                MudooTheme.spaceMd,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Shuffle
                  IconButton(
                    icon: Icon(
                      Icons.shuffle_rounded,
                      color: _shuffleColor(playbackMode),
                      size: 22,
                    ),
                    onPressed: () {
                      HapticService().tap();
                      audioController.toggleShuffle();
                    },
                  ),
                  // Previous
                  IconButton(
                    icon: const Icon(
                      Icons.skip_previous_rounded,
                      color: MudooTheme.onSurface,
                      size: 28,
                    ),
                    onPressed: () {
                      HapticService().tap();
                      audioController.previous();
                    },
                  ),
                  // Play / Pause
                  _playPauseButton(playing: isPlaying, size: 56),
                  // Next
                  IconButton(
                    icon: const Icon(
                      Icons.skip_next_rounded,
                      color: MudooTheme.onSurface,
                      size: 28,
                    ),
                    onPressed: () {
                      HapticService().tap();
                      audioController.next();
                    },
                  ),
                  // Like
                  IconButton(
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Icon(
                        _liked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        key: ValueKey(_liked),
                        color: _liked ? _kPink : MudooTheme.onSurfaceMuted,
                        size: 22,
                      ),
                    ),
                    onPressed: () {
                      HapticService().tap();
                      setState(() => _liked = !_liked);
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

  // ─────────────────────────────────────────────────────────────────────────
  //  MINI VARIANT
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildMini(
    TrackEntity? track,
    bool isPlaying,
    Duration position,
    Duration duration,
    PlaybackMode playbackMode,
    UnifiedAudioService audioController,
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final durMs = duration.inMilliseconds;
    final posMs = position.inMilliseconds;
    final progress = durMs > 0 ? (posMs / durMs).clamp(0.0, 1.0) : 0.0;

    return GestureDetector(
      onTap: () {
        if (track != null) {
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
        }
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E1E2E), Color(0xFF12121C)],
          ),
          border: Border.all(
            color: MudooTheme.accent.withValues(alpha: 0.2),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: MudooTheme.accent.withValues(alpha: 0.15),
              blurRadius: 16,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Thin progress at top
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(MudooTheme.radiusLg),
              ),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: MudooTheme.outline,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  MudooTheme.accent,
                ),
                minHeight: 2,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: MudooTheme.spaceSm,
                vertical: MudooTheme.spaceSm,
              ),
              child: Row(
                children: [
                  // Art
                  _albumArt(playing: isPlaying, size: 36),
                  const SizedBox(width: MudooTheme.spaceSm),
                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          track?.title ?? l10n.appName,
                          style: const TextStyle(
                            color: MudooTheme.onBackground,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          track?.artist ?? '—',
                          style: const TextStyle(
                            color: MudooTheme.onSurfaceMuted,
                            fontSize: 10,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Controls
                  _miniIconBtn(
                    icon: Icons.shuffle_rounded,
                    color: _shuffleColor(playbackMode),
                    onTap: () {
                      HapticService().tap();
                      audioController.toggleShuffle();
                    },
                  ),
                  _miniIconBtn(
                    icon: Icons.skip_previous_rounded,
                    onTap: () {
                      HapticService().tap();
                      audioController.previous();
                    },
                  ),
                  _playPauseButton(playing: isPlaying, size: 36),
                  _miniIconBtn(
                    icon: Icons.skip_next_rounded,
                    onTap: () {
                      HapticService().tap();
                      audioController.next();
                    },
                  ),
                  _miniIconBtn(
                    icon: _liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: _liked ? _kPink : MudooTheme.onSurfaceMuted,
                    onTap: () {
                      HapticService().tap();
                      setState(() => _liked = !_liked);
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

  Widget _miniIconBtn({
    required IconData icon,
    Color color = MudooTheme.onSurface,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }
}
