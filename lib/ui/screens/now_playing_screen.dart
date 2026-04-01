import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/play_history_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_model.dart' show PlaybackMode;
import '../../providers/audio_provider.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// NOW PLAYING SCREEN - MUDOO
/// ============================================
/// Lecteur principal avec cover, waveform,
/// contrôles et options avancées

class NowPlayingScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? song;

  const NowPlayingScreen({super.key, this.song});

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen>
    with TickerProviderStateMixin {
  late AnimationController _playController;
  late AnimationController _rotationController;
  late AnimationController _waveController;
  bool _showLyrics = false;

  @override
  void initState() {
    super.initState();

    _playController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _rotationController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    );
    _waveController = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    );

    final isPlaying = ref.read(audioStateProvider).isPlaying;
    if (isPlaying) _startAnimations();
  }

  @override
  void dispose() {
    _playController.dispose();
    _rotationController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  void _startAnimations() {
    _playController.forward();
    if (!_rotationController.isAnimating) _rotationController.repeat();
    if (!_waveController.isAnimating) _waveController.repeat();
  }

  void _stopAnimations() {
    _playController.reverse();
    _rotationController.stop();
    _waveController.stop();
  }

  String _formatDuration(int ms) {
    if (ms <= 0) return '00:00';
    final d = Duration(milliseconds: ms);
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final audioState = ref.watch(audioStateProvider);
    final notifier = ref.read(audioStateProvider.notifier);

    // Sync animations with real play state
    ref.listen<bool>(isPlayingProvider, (_, playing) {
      if (playing) {
        _startAnimations();
      } else {
        _stopAnimations();
      }
    });

    final title =
        audioState.currentSong?.title ??
        widget.song?['title'] as String? ??
        'Aucune musique';
    final artist =
        audioState.currentSong?.artist ??
        widget.song?['artist'] as String? ??
        '—';
    final isPlaying = audioState.isPlaying;
    final posMs = audioState.position.inMilliseconds;
    final durMs = audioState.duration?.inMilliseconds ?? 0;
    final safeDur = durMs > 0 ? durMs : 1;
    final progress = (posMs / safeDur).clamp(0.0, 1.0).toDouble();
    final isFav =
        audioState.currentSong != null &&
        PlayHistoryService().isFavorite(audioState.currentSong!.id);

    return Scaffold(
      backgroundColor: MudooTheme.background,
      body: Stack(
        children: [
          _buildBackground(isPlaying),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(l10n),
                Expanded(flex: 3, child: _buildCoverSection(isPlaying)),
                _buildSongInfo(title, artist, isFav, audioState),
                Expanded(
                  flex: 2,
                  child: _buildControlsSection(
                    notifier,
                    audioState,
                    progress,
                    posMs,
                    safeDur,
                    isPlaying,
                  ),
                ),
              ],
            ),
          ),
          if (_showLyrics) _buildLyricsOverlay(),
        ],
      ),
    );
  }

  Widget _buildBackground(bool isPlaying) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            MudooTheme.accent.withValues(alpha: isPlaying ? 0.14 : 0.04),
            MudooTheme.background,
            MudooTheme.background,
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(MudooTheme.spaceSm),
              decoration: BoxDecoration(
                color: MudooTheme.surface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: MudooTheme.onSurface,
              ),
            ),
          ),
          Text(
            l10n.nowPlaying.toUpperCase(),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: MudooTheme.onSurfaceMuted,
              letterSpacing: 2,
            ),
          ),
          GestureDetector(
            onTap: () => _showMoreOptions(),
            child: Container(
              padding: const EdgeInsets.all(MudooTheme.spaceSm),
              decoration: BoxDecoration(
                color: MudooTheme.surface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: const Icon(
                Icons.more_vert_rounded,
                color: MudooTheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverSection(bool isPlaying) {
    return Center(
      child: AnimatedBuilder(
        animation: Listenable.merge([_rotationController, _waveController]),
        builder: (context, _) {
          final t = _waveController.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              // Pulsing glow rings (only when playing)
              if (isPlaying) ...[
                _buildGlowRing(280, 0.05 + 0.03 * math.sin(t * 2 * math.pi)),
                _buildGlowRing(
                  250,
                  0.08 + 0.05 * math.sin(t * 2 * math.pi + 1.0),
                ),
                _buildGlowRing(
                  225,
                  0.12 + 0.06 * math.sin(t * 2 * math.pi + 2.0),
                ),
              ],

              // Vinyl disc (rotating when playing)
              Transform.rotate(
                angle: _rotationController.value * 2 * math.pi,
                child: _buildVinylDisc(),
              ),

              // Center hole with icon
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: MudooTheme.background,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: MudooTheme.accent.withValues(alpha: 0.7),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.music_note_rounded,
                  color: MudooTheme.accent,
                  size: 24,
                ),
              ),

              // Waveform bars (bottom, only when playing)
              if (isPlaying)
                Positioned(bottom: 12, child: _buildWaveformBars(t)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGlowRing(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: MudooTheme.accent.withValues(alpha: alpha.clamp(0.0, 1.0)),
          width: 1.5,
        ),
      ),
    );
  }

  Widget _buildVinylDisc() {
    return Container(
      width: 220,
      height: 220,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF0D0D1A),
        boxShadow: [
          BoxShadow(
            color: MudooTheme.accent.withValues(alpha: 0.35),
            blurRadius: 35,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Groove rings
          ...List.generate(6, (i) {
            final ringSize = 200.0 - i * 28.0;
            return Container(
              width: ringSize,
              height: ringSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: i.isEven
                      ? MudooTheme.accent.withValues(alpha: 0.07)
                      : MudooTheme.onBackground.withValues(alpha: 0.03),
                  width: 1,
                ),
              ),
            );
          }),
          // Accent radial glow at center
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  MudooTheme.accent.withValues(alpha: 0.25),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaveformBars(double t) {
    const barCount = 9;
    const maxH = 24.0;
    const minH = 3.0;
    final amplitudes = [0.5, 0.8, 1.0, 0.9, 0.6, 0.85, 1.0, 0.7, 0.55];
    final offsets = [0.0, 0.6, 1.2, 1.8, 2.4, 3.0, 3.6, 4.2, 4.8];

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(barCount, (i) {
        final h =
            minH +
            (maxH - minH) *
                amplitudes[i] *
                ((math.sin(t * 2 * math.pi + offsets[i]) + 1) / 2);
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 2),
          width: 4,
          height: h,
          decoration: BoxDecoration(
            color: MudooTheme.accent.withValues(
              alpha: 0.6 + 0.4 * amplitudes[i],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }

  Widget _buildSongInfo(
    String title,
    String artist,
    bool isFav,
    AudioState audioState,
  ) {
    final album = audioState.currentSong?.album ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceLg,
        vertical: MudooTheme.spaceSm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: MudooTheme.onBackground,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  artist,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: MudooTheme.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (album.isNotEmpty && album != 'Unknown Album')
                  Text(
                    album,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: MudooTheme.onSurfaceMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () async {
              HapticService().tap();
              if (audioState.currentSong != null) {
                await PlayHistoryService().toggleFavorite(
                  audioState.currentSong!.id,
                );
                setState(() {});
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(MudooTheme.spaceSm),
              decoration: BoxDecoration(
                color: isFav
                    ? MudooTheme.error.withValues(alpha: 0.15)
                    : MudooTheme.surface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                border: Border.all(
                  color: isFav
                      ? MudooTheme.error.withValues(alpha: 0.5)
                      : Colors.transparent,
                ),
              ),
              child: Icon(
                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: isFav ? MudooTheme.error : MudooTheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsSection(
    AudioStateNotifier notifier,
    AudioState audioState,
    double progress,
    int posMs,
    int durMs,
    bool isPlaying,
  ) {
    final isShuffle = audioState.playbackMode == PlaybackMode.shuffle;
    final isRepeatOne = audioState.playbackMode == PlaybackMode.repeatOne;
    final isRepeat =
        audioState.playbackMode == PlaybackMode.repeatAll || isRepeatOne;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceLg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildProgressBar(notifier, progress, posMs, durMs),
          const SizedBox(height: MudooTheme.spaceLg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildControlButton(
                icon: Icons.shuffle_rounded,
                isActive: isShuffle,
                onTap: () {
                  HapticService().tap();
                  notifier.setPlaybackMode(
                    isShuffle ? PlaybackMode.normal : PlaybackMode.shuffle,
                  );
                },
              ),
              _buildControlButton(
                icon: Icons.skip_previous_rounded,
                size: 32,
                onTap: () {
                  HapticService().tap();
                  notifier.previous();
                },
              ),
              _buildPlayPauseButton(isPlaying, notifier),
              _buildControlButton(
                icon: Icons.skip_next_rounded,
                size: 32,
                onTap: () {
                  HapticService().tap();
                  notifier.next();
                },
              ),
              _buildControlButton(
                icon: isRepeatOne
                    ? Icons.repeat_one_rounded
                    : Icons.repeat_rounded,
                isActive: isRepeat,
                onTap: () {
                  HapticService().tap();
                  if (!isRepeat) {
                    notifier.setPlaybackMode(PlaybackMode.repeatAll);
                  } else if (!isRepeatOne) {
                    notifier.setPlaybackMode(PlaybackMode.repeatOne);
                  } else {
                    notifier.setPlaybackMode(PlaybackMode.normal);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: MudooTheme.spaceLg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSecondaryButton(
                icon: Icons.lyrics_rounded,
                label: 'Paroles',
                isActive: _showLyrics,
                onTap: () => setState(() => _showLyrics = !_showLyrics),
              ),
              const SizedBox(width: MudooTheme.spaceLg),
              _buildSecondaryButton(
                icon: Icons.edit_rounded,
                label: 'Éditer',
                onTap: () {},
              ),
              const SizedBox(width: MudooTheme.spaceLg),
              _buildSecondaryButton(
                icon: Icons.share_rounded,
                label: 'Partager',
                onTap: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(
    AudioStateNotifier notifier,
    double progress,
    int posMs,
    int durMs,
  ) {
    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: MudooTheme.accent,
            inactiveTrackColor: MudooTheme.outline,
            thumbColor: MudooTheme.accent,
            overlayColor: MudooTheme.accent.withValues(alpha: 0.2),
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
          ),
          child: Slider(
            value: progress,
            onChanged: (value) {
              final seekMs = (value * durMs).round();
              notifier.seek(Duration(milliseconds: seekMs));
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(posMs),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: MudooTheme.onSurfaceMuted,
                ),
              ),
              Text(
                _formatDuration(durMs > 1 ? durMs : 0),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: MudooTheme.onSurfaceMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    bool isActive = false,
    double size = 24,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size == 32 ? 56 : 48,
        height: size == 32 ? 56 : 48,
        decoration: BoxDecoration(
          color: isActive
              ? MudooTheme.accent.withValues(alpha: 0.2)
              : MudooTheme.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: isActive ? MudooTheme.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Icon(
          icon,
          color: isActive ? MudooTheme.accent : MudooTheme.onSurface,
          size: size,
        ),
      ),
    );
  }

  Widget _buildPlayPauseButton(bool isPlaying, AudioStateNotifier notifier) {
    return GestureDetector(
      onTap: () {
        HapticService().action();
        if (isPlaying) {
          notifier.pause();
        } else {
          notifier.play();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          gradient: MudooTheme.accentGradient,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: MudooTheme.accent.withValues(
                alpha: isPlaying ? 0.65 : 0.3,
              ),
              blurRadius: isPlaying ? 45 : 18,
              spreadRadius: isPlaying ? 8 : 2,
            ),
          ],
        ),
        child: AnimatedIcon(
          icon: AnimatedIcons.play_pause,
          progress: _playController,
          color: MudooTheme.onBackground,
          size: 40,
        ),
      ),
    );
  }

  Widget _buildSecondaryButton({
    required IconData icon,
    required String label,
    bool isActive = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(MudooTheme.spaceSm),
            decoration: BoxDecoration(
              color: isActive
                  ? MudooTheme.accent.withValues(alpha: 0.2)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
            ),
            child: Icon(
              icon,
              color: isActive ? MudooTheme.accent : MudooTheme.onSurfaceMuted,
              size: 22,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isActive ? MudooTheme.accent : MudooTheme.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLyricsOverlay() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showLyrics = false),
        child: Container(
          color: MudooTheme.background.withValues(alpha: 0.95),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(MudooTheme.spaceMd),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Paroles',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        color: MudooTheme.onSurfaceMuted,
                        onPressed: () => setState(() => _showLyrics = false),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      'Paroles non disponibles',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: MudooTheme.onSurfaceMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: MudooTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MudooTheme.radiusLg),
        ),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(MudooTheme.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: MudooTheme.outline,
                borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
              ),
            ),
            const SizedBox(height: MudooTheme.spaceLg),
            ListTile(
              leading: const Icon(
                Icons.queue_music_rounded,
                color: MudooTheme.onSurface,
              ),
              title: Text(
                'Ajouter à la file',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(
                Icons.playlist_add_rounded,
                color: MudooTheme.onSurface,
              ),
              title: Text(
                'Ajouter à playlist',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(
                Icons.download_rounded,
                color: MudooTheme.onSurface,
              ),
              title: Text(
                'Télécharger',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}
