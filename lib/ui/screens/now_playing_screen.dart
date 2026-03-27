import 'package:flutter/material.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// NOW PLAYING SCREEN - MUDOO
/// ============================================
/// Lecteur principal avec cover, waveform,
/// contrôles et options avancées

class NowPlayingScreen extends StatefulWidget {
  final Map<String, dynamic>? song;

  const NowPlayingScreen({super.key, this.song});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _playController;
  bool _isPlaying = false;
  bool _isShuffle = false;
  bool _isRepeat = false;
  bool _showLyrics = false;
  double _progress = 0.35;

  @override
  void initState() {
    super.initState();
    _playController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _playController.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _playController.forward();
      } else {
        _playController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: MudooTheme.background,
      body: Stack(
        children: [
          // Background gradient
          _buildBackground(),

          // Content
          SafeArea(
            child: Column(
              children: [
                // Header
                _buildHeader(l10n),

                // Cover art
                Expanded(
                  flex: 3,
                  child: _buildCoverSection(),
                ),

                // Song info
                _buildSongInfo(),

                // Controls
                Expanded(
                  flex: 2,
                  child: _buildControlsSection(l10n),
                ),
              ],
            ),
          ),

          // Lyrics overlay
          if (_showLyrics) _buildLyricsOverlay(),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            MudooTheme.accent.withOpacity(0.05),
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

  Widget _buildCoverSection() {
    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        width: _isPlaying ? 280 : 260,
        height: _isPlaying ? 280 : 260,
        decoration: BoxDecoration(
          gradient: MudooTheme.accentGradient,
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          boxShadow: _isPlaying
              ? [
                  BoxShadow(
                    color: MudooTheme.accent.withOpacity(0.3),
                    blurRadius: 40,
                    spreadRadius: 10,
                  ),
                ]
              : MudooTheme.shadowLg,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          child: Center(
            child: Icon(
              Icons.music_note_rounded,
              size: 100,
              color: MudooTheme.onBackground.withOpacity(0.5),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSongInfo() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceLg,
        vertical: MudooTheme.spaceMd,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Titre de la musique',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: MudooTheme.onBackground,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: MudooTheme.spaceSm),
                Text(
                  'Artiste',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: MudooTheme.accent,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.all(MudooTheme.spaceSm),
              decoration: BoxDecoration(
                color: MudooTheme.surface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
              ),
              child: const Icon(
                Icons.favorite_border_rounded,
                color: MudooTheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsSection(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceLg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Progress bar
          _buildProgressBar(),
          const SizedBox(height: MudooTheme.spaceLg),

          // Main controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildControlButton(
                icon: Icons.shuffle_rounded,
                isActive: _isShuffle,
                onTap: () => setState(() => _isShuffle = !_isShuffle),
              ),
              _buildControlButton(
                icon: Icons.skip_previous_rounded,
                size: 32,
                onTap: () {},
              ),
              _buildPlayPauseButton(),
              _buildControlButton(
                icon: Icons.skip_next_rounded,
                size: 32,
                onTap: () {},
              ),
              _buildControlButton(
                icon: _isRepeat ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                isActive: _isRepeat,
                onTap: () => setState(() => _isRepeat = !_isRepeat),
              ),
            ],
          ),
          const SizedBox(height: MudooTheme.spaceLg),

          // Secondary actions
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

  Widget _buildProgressBar() {
    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: MudooTheme.accent,
            inactiveTrackColor: MudooTheme.outline,
            thumbColor: MudooTheme.accent,
            overlayColor: MudooTheme.accent.withOpacity(0.2),
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 6,
            ),
          ),
          child: Slider(
            value: _progress,
            onChanged: (value) {
              setState(() {
                _progress = value;
              });
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1:24',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: MudooTheme.onSurfaceMuted,
                ),
              ),
              Text(
                '3:45',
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
          color: isActive ? MudooTheme.accent.withOpacity(0.2) : MudooTheme.surface,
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

  Widget _buildPlayPauseButton() {
    return GestureDetector(
      onTap: _togglePlay,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          gradient: MudooTheme.accentGradient,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: MudooTheme.accent.withOpacity(0.4),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: AnimatedIcon(
          icon: AnimatedIcons.play_pause,
          progress: _playController,
          color: MudooTheme.onBackground,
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
            padding: const EdgeInsets.all(MudooTheme.spaceSm),
            decoration: BoxDecoration(
              color: isActive
                  ? MudooTheme.accent.withOpacity(0.2)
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
          color: MudooTheme.background.withOpacity(0.95),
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
      shape: RoundedRectangleBorder(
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
              leading: Icon(Icons.queue_music_rounded, color: MudooTheme.onSurface),
              title: Text(
                'Ajouter à la file',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: Icon(Icons.playlist_add_rounded, color: MudooTheme.onSurface),
              title: Text(
                'Ajouter à playlist',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: Icon(Icons.download_rounded, color: MudooTheme.onSurface),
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
