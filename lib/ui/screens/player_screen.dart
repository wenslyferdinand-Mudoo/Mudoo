// cspell:disable
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_model.dart';
import '../../services/unified_audio_service.dart';
import '../../models/track_entity.dart';
import '../../providers/lyrics_provider.dart';
import '../../features/lyrics/lyrics_model.dart';
import '../theme/app_theme.dart';
import '../theme/theme_extensions.dart';

/// ============================================
/// PLAYER SCREEN - MUDOO (SYNCHRONISÉ TEMPS RÉEL)
/// ============================================
/// Écran lecteur immersif avec synchronisation audio temps réel
/// Architecture: UI → Riverpod Providers → AudioPlayerHandler → AudioService

class PlayerScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? song;

  const PlayerScreen({super.key, this.song});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _playController;
  bool _isFavorite = false;
  bool _showLyrics = false;

  @override
  void initState() {
    super.initState();
    _playController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _isFavorite = widget.song?['isFavorite'] as bool? ?? false;
  }

  @override
  void dispose() {
    _playController.dispose();
    super.dispose();
  }

  /// Met à jour l'animation en fonction de l'état réel du player
  void _updatePlayAnimation(bool isPlaying) {
    if (isPlaying) {
      _playController.forward();
    } else {
      _playController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioService = UnifiedAudioService.instance;

    // Use ValueListenableBuilder for real-time sync with UnifiedAudioService
    return ValueListenableBuilder<TrackEntity?>(
      valueListenable: audioService.currentTrack,
      builder: (context, currentTrack, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: audioService.isPlaying,
          builder: (context, isPlaying, _) {
            return ValueListenableBuilder<Duration>(
              valueListenable: audioService.position,
              builder: (context, position, _) {
                return ValueListenableBuilder<Duration>(
                  valueListenable: audioService.duration,
                  builder: (context, duration, _) {
                    // Update animation based on actual playing state
                    _updatePlayAnimation(isPlaying);

                    return Scaffold(
                      backgroundColor: context.adaptiveBackground,
                      body: Stack(
                        children: [
                          _buildBackground(),
                          SafeArea(
                            child: Column(
                              children: [
                                _buildHeader(context),
                                Expanded(
                                  flex: 5,
                                  child: _buildCoverSection(isPlaying),
                                ),
                                _buildSongInfo(context, currentTrack),
                                Expanded(
                                  flex: 4,
                                  child: _buildControlsSection(
                                    context,
                                    isPlaying,
                                    position,
                                    duration,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_showLyrics)
                            _buildLyricsOverlay(
                              context,
                              currentTrack,
                              position,
                            ),
                        ],
                      ),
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

  Widget _buildBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            MudooTheme.accent.withValues(alpha: 0.05),
            context.adaptiveBackground,
            MudooTheme.accent.withValues(alpha: 0.05),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.adaptiveSurface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: context.adaptiveTextOnSurface,
                size: 24,
              ),
            ),
          ),
          Text(
            'EN LECTURE',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: context.adaptiveMutedText,
              letterSpacing: 2,
            ),
          ),
          GestureDetector(
            onTap: () => _showMoreOptions(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: context.adaptiveSurface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: Icon(
                Icons.more_vert_rounded,
                color: context.adaptiveTextOnSurface,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverSection(bool isPlaying) {
    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        width: isPlaying ? 280 : 260,
        height: isPlaying ? 280 : 260,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          boxShadow: isPlaying
              ? [
                  BoxShadow(
                    color: MudooTheme.accent.withValues(alpha: 0.3),
                    blurRadius: 40,
                    spreadRadius: 10,
                  ),
                  BoxShadow(
                    color: MudooTheme.secondaryAccent.withValues(alpha: 0.2),
                    blurRadius: 60,
                    spreadRadius: 20,
                  ),
                ]
              : MudooTheme.shadowLg,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      MudooTheme.accent.withValues(alpha: 0.3),
                      MudooTheme.secondaryAccent.withValues(alpha: 0.3),
                      MudooTheme.tertiaryAccent.withValues(alpha: 0.2),
                    ],
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.music_note_rounded,
                    size: 80,
                    color: context.adaptiveMutedText.withValues(alpha: 0.5),
                  ),
                ),
              ),
              if (isPlaying) _buildVisualizerOverlay(),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: MudooTheme.accent.withValues(
                      alpha: isPlaying ? 0.5 : 0.2,
                    ),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVisualizerOverlay() {
    return Positioned(
      bottom: 20,
      left: 20,
      right: 20,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.adaptiveBackground.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(8, (index) {
            return AnimatedContainer(
              duration: Duration(milliseconds: 200 + index * 50),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 4,
              height: 10 + (index % 3) * 8.0,
              decoration: BoxDecoration(
                color: MudooTheme.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildSongInfo(BuildContext context, TrackEntity? currentTrack) {
    // Use actual song data from audio service, fallback to widget.song
    final songTitle =
        currentTrack?.title ??
        (widget.song?['title'] as String?) ??
        'Lanmou San Fin';
    final artistName =
        currentTrack?.artist ??
        (widget.song?['artist'] as String?) ??
        "Kassav'";
    final albumName =
        currentTrack?.album ??
        (widget.song?['album'] as String?) ??
        'Zouk Love';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  songTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: context.adaptiveText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  artistName,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: MudooTheme.accent),
                ),
                const SizedBox(height: 4),
                Text(
                  albumName,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.adaptiveMutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          GestureDetector(
            onTap: () {
              setState(() {
                _isFavorite = !_isFavorite;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isFavorite
                    ? MudooTheme.error.withValues(alpha: 0.2)
                    : context.adaptiveSurface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: _isFavorite ? MudooTheme.error : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Icon(
                _isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: _isFavorite
                    ? MudooTheme.error
                    : context.adaptiveTextOnSurface,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsSection(
    BuildContext context,
    bool isPlaying,
    Duration position,
    Duration? duration,
  ) {
    final audioService = UnifiedAudioService.instance;
    final playbackMode = audioService.playbackMode.value;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildProgressBar(context, position, duration),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildControlButton(
                icon: Icons.shuffle_rounded,
                isActive: playbackMode == PlaybackMode.shuffle,
                onTap: () => audioService.toggleShuffle(),
              ),
              _buildControlButton(
                icon: Icons.skip_previous_rounded,
                isLarge: true,
                onTap: () => audioService.previous(),
              ),
              _buildPlayPauseButton(isPlaying),
              _buildControlButton(
                icon: Icons.skip_next_rounded,
                isLarge: true,
                onTap: () => audioService.next(),
              ),
              _buildControlButton(
                icon: playbackMode == PlaybackMode.repeatOne
                    ? Icons.repeat_one_rounded
                    : Icons.repeat_rounded,
                isActive:
                    playbackMode == PlaybackMode.repeatAll ||
                    playbackMode == PlaybackMode.repeatOne,
                onTap: () => audioService.toggleRepeat(),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSecondaryButton(
                icon: Icons.lyrics_rounded,
                label: 'Paroles',
                isActive: _showLyrics,
                onTap: () => setState(() => _showLyrics = !_showLyrics),
              ),
              const SizedBox(width: 24),
              _buildSecondaryButton(
                icon: Icons.edit_rounded,
                label: 'Éditer',
                onTap: () => _editMetadata(context),
              ),
              const SizedBox(width: 24),
              _buildSecondaryButton(
                icon: Icons.share_rounded,
                label: 'Partager',
                onTap: () => _shareSong(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(
    BuildContext context,
    Duration position,
    Duration? duration,
  ) {
    // Calculate progress value (0.0 to 1.0)
    final double progress = duration != null && duration.inMilliseconds > 0
        ? position.inMilliseconds / duration.inMilliseconds
        : 0.0;

    // Format time display
    String formatDuration(Duration d) {
      final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
      final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
      return '$minutes:$seconds';
    }

    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: MudooTheme.accent,
            inactiveTrackColor: context.adaptiveSurfaceVariant,
            thumbColor: MudooTheme.accent,
            overlayColor: MudooTheme.accent.withValues(alpha: 0.2),
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
          ),
          child: Slider(
            value: progress.clamp(0.0, 1.0),
            onChanged: (value) {
              // Seek to position when user drags
              if (duration != null) {
                final newPosition = Duration(
                  milliseconds: (value * duration.inMilliseconds).round(),
                );
                UnifiedAudioService.instance.seek(newPosition);
              }
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatDuration(position),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.adaptiveMutedText,
                ),
              ),
              Text(
                duration != null ? formatDuration(duration) : '0:00',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.adaptiveMutedText,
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
    bool isLarge = false,
    required VoidCallback onTap,
  }) {
    final buttonSize = isLarge ? 56.0 : 48.0;
    final iconSize = isLarge ? 28.0 : 24.0;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: buttonSize,
        height: buttonSize,
        decoration: BoxDecoration(
          color: isActive
              ? MudooTheme.accent.withValues(alpha: 0.2)
              : context.adaptiveSurface,
          shape: BoxShape.circle,
          border: Border.all(
            color: isActive ? MudooTheme.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Icon(
          icon,
          color: isActive ? MudooTheme.accent : context.adaptiveTextOnSurface,
          size: iconSize,
        ),
      ),
    );
  }

  Widget _buildPlayPauseButton(bool isPlaying) {
    return GestureDetector(
      onTap: () {
        if (isPlaying) {
          UnifiedAudioService.instance.pause();
        } else {
          UnifiedAudioService.instance.play();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          gradient: MudooTheme.accentGradient,
          shape: BoxShape.circle,
          boxShadow: MudooTheme.glowAccent,
        ),
        child: AnimatedIcon(
          icon: AnimatedIcons.play_pause,
          progress: _playController,
          color: context.adaptiveText,
          size: 36,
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
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isActive
                  ? MudooTheme.secondaryAccent.withValues(alpha: 0.2)
                  : context.adaptiveSurface,
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
            ),
            child: Icon(
              icon,
              color: isActive
                  ? MudooTheme.secondaryAccent
                  : context.adaptiveMutedText,
              size: 20,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isActive
                  ? MudooTheme.secondaryAccent
                  : context.adaptiveMutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLyricsOverlay(
    BuildContext context,
    TrackEntity? track,
    Duration position,
  ) {
    if (track == null) return const SizedBox.shrink();

    final lyricsAsync = ref.watch(lyricsProvider(track.id));

    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showLyrics = false),
        child: Container(
          color: context.adaptiveBackground.withValues(alpha: 0.9),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Paroles',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        color: context.adaptiveMutedText,
                        onPressed: () => setState(() => _showLyrics = false),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: lyricsAsync.when(
                    data:
                        (lyrics) =>
                            (lyrics == null)
                                ? Center(
                                  child: Text(
                                    'Pas de paroles disponibles',
                                    style: TextStyle(
                                      color: context.adaptiveMutedText,
                                    ),
                                  ),
                                )
                                : lyrics.isSynced
                                ? _buildSyncedLyrics(
                                  lyrics,
                                  lyrics.activeIndexAt(position.inMilliseconds),
                                )
                                : _buildPlainLyrics(lyrics),
                    loading:
                        () => const Center(child: CircularProgressIndicator()),
                    error:
                        (e, _) => Center(
                          child: Text(
                            'Erreur lors du chargement des paroles',
                            style: TextStyle(color: MudooTheme.error),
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

  Widget _buildSyncedLyrics(Lyrics lyrics, int activeIndex) {
    final lines = lyrics.lines;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      itemCount: lines.length,
      itemBuilder: (context, index) {
        final line = lines[index];
        final isCurrent = index == activeIndex;

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatTimestamp(line.timestampMs),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color:
                      isCurrent ? MudooTheme.accent : context.adaptiveMutedText,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  line.text,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color:
                        isCurrent
                            ? context.adaptiveText
                            : context.adaptiveTextOnSurface,
                    fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlainLyrics(Lyrics lyrics) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      child: Text(
        lyrics.content,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: context.adaptiveTextOnSurface,
          height: 1.8,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  String _formatTimestamp(int ms) {
    final d = Duration(milliseconds: ms);
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60);
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _showMoreOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.adaptiveSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MudooTheme.radiusLg),
        ),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.adaptiveOutline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            _buildMenuItem(
              icon: Icons.queue_music_rounded,
              label: 'Ajouter à la file d\'attente',
              onTap: () => Navigator.pop(context),
            ),
            _buildMenuItem(
              icon: Icons.playlist_add_rounded,
              label: 'Ajouter à une playlist',
              onTap: () => Navigator.pop(context),
            ),
            _buildMenuItem(
              icon: Icons.download_rounded,
              label: 'Télécharger',
              onTap: () => Navigator.pop(context),
            ),
            _buildMenuItem(
              icon: Icons.info_outline_rounded,
              label: 'Informations sur le fichier',
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: context.adaptiveTextOnSurface),
      title: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.bodyLarge?.copyWith(color: context.adaptiveText),
      ),
      onTap: onTap,
    );
  }

  void _editMetadata(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.adaptiveSurface,
        title: Text(
          'Éditer les métadonnées',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTextField(context, label: 'Titre'),
            const SizedBox(height: 16),
            _buildTextField(context, label: 'Artiste'),
            const SizedBox(height: 16),
            _buildTextField(context, label: 'Album'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              AppLocalizations.of(context).cancel,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: context.adaptiveTextOnSurface,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.accent,
              foregroundColor: MudooTheme.onBackground,
            ),
            child: Text(AppLocalizations.of(context).save),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(BuildContext context, {required String label}) {
    return TextField(
      style: Theme.of(
        context,
      ).textTheme.bodyLarge?.copyWith(color: MudooTheme.onBackground),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: MudooTheme.onSurface),
        filled: true,
        fillColor: MudooTheme.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          borderSide: const BorderSide(color: MudooTheme.accent, width: 1.5),
        ),
      ),
    );
  }

  void _shareSong() {
    debugPrint('Sharing song...');
  }
}
