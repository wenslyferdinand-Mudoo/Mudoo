import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// ============================================
/// PLAYER SCREEN - MUDOO
/// ============================================
/// Écran lecteur immersif avec contrôles néon
/// Cover, paroles, métadonnées

class PlayerScreen extends StatefulWidget {
  final Map<String, dynamic>? song;

  const PlayerScreen({super.key, this.song});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _playController;
  bool _isPlaying = false;
  bool _isShuffle = false;
  bool _isRepeat = false;
  bool _isFavorite = false;
  bool _showLyrics = false;
  double _progress = 0.35;

  final List<Map<String, String>> _lyrics = [
    {'time': '0:00', 'text': '♪ Instrumental ♪'},
    {'time': '0:15', 'text': 'Lanmou nou sé yon flanm ki pé brilé'},
    {'time': '0:30', 'text': 'San nou pa ka kontrann li'},
    {'time': '0:45', 'text': 'Chak jou ki pasé sé yon nouvo istwa'},
    {'time': '1:00', 'text': 'Ki nou ka ekri ansanm'},
  ];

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
    return Scaffold(
      backgroundColor: MudooTheme.background,
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(flex: 5, child: _buildCoverSection()),
                _buildSongInfo(context),
                Expanded(flex: 4, child: _buildControlsSection(context)),
              ],
            ),
          ),
          if (_showLyrics) _buildLyricsOverlay(context),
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
            MudooTheme.accent.withValues(alpha: 0.05),
            MudooTheme.background,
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
                color: MudooTheme.surface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: MudooTheme.onSurface,
                size: 24,
              ),
            ),
          ),
          Text(
            'EN LECTURE',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: MudooTheme.onSurfaceMuted,
              letterSpacing: 2,
            ),
          ),
          GestureDetector(
            onTap: () => _showMoreOptions(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: MudooTheme.surface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: const Icon(
                Icons.more_vert_rounded,
                color: MudooTheme.onSurface,
                size: 24,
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
        curve: Curves.easeOut,
        width: _isPlaying ? 280 : 260,
        height: _isPlaying ? 280 : 260,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          boxShadow: _isPlaying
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
                    color: MudooTheme.onSurfaceMuted.withValues(alpha: 0.5),
                  ),
                ),
              ),
              if (_isPlaying) _buildVisualizerOverlay(),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: MudooTheme.accent.withValues(
                      alpha: _isPlaying ? 0.5 : 0.2,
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
          color: MudooTheme.background.withValues(alpha: 0.8),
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

  Widget _buildSongInfo(BuildContext context) {
    final songTitle = widget.song?['title'] ?? 'Lanmou San Fin';
    final artistName = widget.song?['artist'] ?? "Kassav'";
    final albumName = widget.song?['album'] ?? 'Zouk Love';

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
                    color: MudooTheme.onBackground,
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
                    color: MudooTheme.onSurfaceMuted,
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
                    : MudooTheme.surface,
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
                color: _isFavorite ? MudooTheme.error : MudooTheme.onSurface,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildProgressBar(context),
          const SizedBox(height: 32),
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
                isLarge: true,
                onTap: () => _previousSong(),
              ),
              _buildPlayPauseButton(),
              _buildControlButton(
                icon: Icons.skip_next_rounded,
                isLarge: true,
                onTap: () => _nextSong(),
              ),
              _buildControlButton(
                icon: _isRepeat
                    ? Icons.repeat_one_rounded
                    : Icons.repeat_rounded,
                isActive: _isRepeat,
                onTap: () => setState(() => _isRepeat = !_isRepeat),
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

  Widget _buildProgressBar(BuildContext context) {
    return Column(
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: MudooTheme.accent,
            inactiveTrackColor: MudooTheme.surfaceVariant,
            thumbColor: MudooTheme.accent,
            overlayColor: MudooTheme.accent.withValues(alpha: 0.2),
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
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
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1:24',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: MudooTheme.onSurfaceMuted,
                ),
              ),
              Text(
                '3:45',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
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
          size: iconSize,
        ),
      ),
    );
  }

  Widget _buildPlayPauseButton() {
    return GestureDetector(
      onTap: _togglePlay,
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
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isActive
                  ? MudooTheme.secondaryAccent.withValues(alpha: 0.2)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
            ),
            child: Icon(
              icon,
              color: isActive
                  ? MudooTheme.secondaryAccent
                  : MudooTheme.onSurfaceMuted,
              size: 20,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: isActive
                  ? MudooTheme.secondaryAccent
                  : MudooTheme.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLyricsOverlay(BuildContext context) {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() => _showLyrics = false),
        child: Container(
          color: MudooTheme.background.withValues(alpha: 0.9),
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
                        color: MudooTheme.onSurfaceMuted,
                        onPressed: () => setState(() => _showLyrics = false),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    itemCount: _lyrics.length,
                    itemBuilder: (context, index) {
                      final line = _lyrics[index];
                      final isCurrent = index == 2;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              line['time']!,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: isCurrent
                                        ? MudooTheme.accent
                                        : MudooTheme.onSurfaceMuted,
                                  ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                line['text']!,
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(
                                      color: isCurrent
                                          ? MudooTheme.onBackground
                                          : MudooTheme.onSurface,
                                      fontWeight: isCurrent
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      height: 1.5,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMoreOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: MudooTheme.surface,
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
                color: MudooTheme.outline,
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
      leading: Icon(icon, color: MudooTheme.onSurface),
      title: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.bodyLarge?.copyWith(color: MudooTheme.onBackground),
      ),
      onTap: onTap,
    );
  }

  void _editMetadata(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: MudooTheme.surface,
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
              'Annuler',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: MudooTheme.onSurface),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.accent,
              foregroundColor: MudooTheme.onBackground,
            ),
            child: const Text('Sauvegarder'),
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

  void _previousSong() {
    debugPrint('Previous song');
  }

  void _nextSong() {
    debugPrint('Next song');
  }
}
