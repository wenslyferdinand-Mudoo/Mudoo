import 'package:flutter/material.dart';
import '../models/audio_model.dart';
import '../core/utils.dart';

/// Widget AudioCard polyvalent pour afficher les chansons
/// Compatible avec ListView et GridView
class AudioCard extends StatefulWidget {
  final Song song;
  final VoidCallback onTap;
  final VoidCallback? onPlay;
  final VoidCallback? onFavorite;
  final bool isPlaying;
  final bool isFavorite;
  final bool showIndex;
  final int? index;
  final double? width;
  final double? height;
  final CardType cardType;
  final bool showDuration;
  final bool showAlbum;

  const AudioCard({
    super.key,
    required this.song,
    required this.onTap,
    this.onPlay,
    this.onFavorite,
    this.isPlaying = false,
    this.isFavorite = false,
    this.showIndex = false,
    this.index,
    this.width,
    this.height,
    this.cardType = CardType.list,
    this.showDuration = true,
    this.showAlbum = true,
  });

  @override
  State<AudioCard> createState() => _AudioCardState();
}

class _AudioCardState extends State<AudioCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<double> _playButtonScale;
  final bool _isHovered = false;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.8).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _playButtonScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.cardType) {
      case CardType.grid:
        return _buildGridCard();
      case CardType.list:
        return _buildListCard();
      case CardType.compact:
        return _buildCompactCard();
    }
  }

  /// Construire la carte pour GridView
  Widget _buildGridCard() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: GestureDetector(
              onTap: _handleTap,
              onTapDown: _handleTapDown,
              onTapUp: _handleTapUp,
              onTapCancel: _handleTapCancel,
              child: Container(
                width: widget.width,
                height: widget.height,
                decoration: BoxDecoration(
                  color: const Color(0xFF2D2D44),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    if (_isHovered || _isPressed)
                      BoxShadow(
                        color: AppUtils.getGenreColor(
                          widget.song.genre,
                        ).withValues(alpha: 0.3),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color: widget.isPlaying
                        ? const Color(0xFF6C5CE7)
                        : Colors.white.withValues(alpha: 0.1),
                    width: widget.isPlaying ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cover art
                    Expanded(
                      flex: 3,
                      child: Stack(
                        children: [
                          _buildCoverArt(),
                          // Bouton play rapide
                          Positioned(
                            bottom: 8,
                            right: 8,
                            child: _buildPlayButton(),
                          ),
                          // Indicateur de lecture
                          if (widget.isPlaying)
                            Positioned(
                              top: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF6C5CE7),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.play_arrow,
                                      color: Colors.white,
                                      size: 12,
                                    ),
                                    SizedBox(width: 2),
                                    Text(
                                      'EN LECTURE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          // Bouton favori
                          if (widget.onFavorite != null)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: GestureDetector(
                                onTap: widget.onFavorite,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    widget.isFavorite
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: widget.isFavorite
                                        ? Colors.red
                                        : Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Informations
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Titre
                            Text(
                              widget.song.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            // Artiste
                            Text(
                              widget.song.artist,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (widget.showAlbum) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.song.album,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  fontSize: 10,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const Spacer(),
                            // Durée
                            if (widget.showDuration)
                              Text(
                                AppUtils.formatDuration(widget.song.duration),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 10,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Construire la carte pour ListView
  Widget _buildListCard() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: GestureDetector(
              onTap: _handleTap,
              onTapDown: _handleTapDown,
              onTapUp: _handleTapUp,
              onTapCancel: _handleTapCancel,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D2D44),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    if (_isHovered || _isPressed)
                      BoxShadow(
                        color: AppUtils.getGenreColor(
                          widget.song.genre,
                        ).withValues(alpha: 0.3),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                  border: Border(
                    left: BorderSide(
                      color: widget.isPlaying
                          ? const Color(0xFF6C5CE7)
                          : AppUtils.getGenreColor(widget.song.genre),
                      width: widget.isPlaying ? 4 : 3,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      // Index ou cover art
                      if (widget.showIndex && widget.index != null)
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppUtils.getGenreColor(
                              widget.song.genre,
                            ).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              '${widget.index}',
                              style: TextStyle(
                                color: AppUtils.getGenreColor(
                                  widget.song.genre,
                                ),
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppUtils.getGenreColor(widget.song.genre),
                                AppUtils.getGenreColor(
                                  widget.song.genre,
                                ).withValues(alpha: 0.7),
                              ],
                            ),
                          ),
                          child: Stack(
                            children: [
                              Center(
                                child: Icon(
                                  AppUtils.getGenreIcon(widget.song.genre),
                                  color: Colors.white.withValues(alpha: 0.8),
                                  size: 24,
                                ),
                              ),
                              if (widget.isPlaying)
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      color: Colors.black.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.play_arrow,
                                        color: Color(0xFF6C5CE7),
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      const SizedBox(width: 12),
                      // Informations
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Titre
                            Text(
                              widget.song.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            // Artiste et album
                            Text(
                              widget.song.artist,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (widget.showAlbum) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.song.album,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Actions
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Durée
                          if (widget.showDuration)
                            Text(
                              AppUtils.formatDuration(widget.song.duration),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 12,
                              ),
                            ),
                          const SizedBox(height: 8),
                          // Bouton play
                          _buildCompactPlayButton(),
                          const SizedBox(height: 8),
                          // Bouton favori
                          if (widget.onFavorite != null)
                            GestureDetector(
                              onTap: widget.onFavorite,
                              child: Icon(
                                widget.isFavorite
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: widget.isFavorite
                                    ? Colors.red
                                    : Colors.white70,
                                size: 20,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Construire la carte compacte
  Widget _buildCompactCard() {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: GestureDetector(
              onTap: _handleTap,
              onTapDown: _handleTapDown,
              onTapUp: _handleTapUp,
              onTapCancel: _handleTapCancel,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 2),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  color: widget.isPlaying
                      ? const Color(0xFF6C5CE7).withAlpha(25)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    // Index
                    if (widget.showIndex && widget.index != null)
                      SizedBox(
                        width: 30,
                        child: Text(
                          '${widget.index}',
                          style: TextStyle(
                            color: widget.isPlaying
                                ? const Color(0xFF6C5CE7)
                                : Colors.white.withValues(alpha: 0.6),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    // Informations
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.song.title,
                            style: TextStyle(
                              color: widget.isPlaying
                                  ? const Color(0xFF6C5CE7)
                                  : Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${widget.song.artist} • ${widget.song.album}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // Durée et actions
                    Row(
                      children: [
                        if (widget.showDuration)
                          Text(
                            AppUtils.formatDuration(widget.song.duration),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 12,
                            ),
                          ),
                        const SizedBox(width: 8),
                        _buildCompactPlayButton(),
                        if (widget.onFavorite != null) ...[
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: widget.onFavorite,
                            child: Icon(
                              widget.isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: widget.isFavorite
                                  ? Colors.red
                                  : Colors.white70,
                              size: 18,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Construire le cover art
  Widget _buildCoverArt() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppUtils.getGenreColor(widget.song.genre),
            AppUtils.getGenreColor(widget.song.genre).withValues(alpha: 0.7),
          ],
        ),
      ),
      child: Stack(
        children: [
          // Icône du genre
          Center(
            child: Icon(
              AppUtils.getGenreIcon(widget.song.genre),
              color: Colors.white.withValues(alpha: 0.8),
              size: 40,
            ),
          ),
          // Overlay effet de profondeur
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.8,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.2),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Construire le bouton play
  Widget _buildPlayButton() {
    return AnimatedScale(
      scale: _isPressed ? _playButtonScale.value : 1.0,
      duration: const Duration(milliseconds: 100),
      child: GestureDetector(
        onTap: widget.onPlay ?? widget.onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFF6C5CE7),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6C5CE7).withValues(alpha: 0.3),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Icon(
            widget.isPlaying ? Icons.pause : Icons.play_arrow,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }

  /// Construire le bouton play compact
  Widget _buildCompactPlayButton() {
    return GestureDetector(
      onTap: widget.onPlay ?? widget.onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: widget.isPlaying
              ? const Color(0xFF6C5CE7)
              : Colors.white.withValues(alpha: 0.1),
          shape: BoxShape.circle,
          border: Border.all(
            color: widget.isPlaying
                ? const Color(0xFF6C5CE7)
                : Colors.white.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Icon(
          widget.isPlaying ? Icons.pause : Icons.play_arrow,
          color: widget.isPlaying ? Colors.white : Colors.white70,
          size: 16,
        ),
      ),
    );
  }

  /// Gestion des interactions
  void _handleTap() {
    widget.onTap();
    _animatePress();
  }

  void _handleTapDown(TapDownDetails details) {
    setState(() {
      _isPressed = true;
    });
    _animationController.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() {
      _isPressed = false;
    });
    _animationController.reverse();
  }

  void _handleTapCancel() {
    setState(() {
      _isPressed = false;
    });
    _animationController.reverse();
  }

  void _animatePress() {
    _animationController.forward().then((_) {
      _animationController.reverse();
    });
  }
}

/// Types de cartes disponibles
enum CardType { grid, list, compact }

/// Widget spécialisé pour GridView
class GridAudioCard extends StatelessWidget {
  final Song song;
  final VoidCallback onTap;
  final VoidCallback? onPlay;
  final VoidCallback? onFavorite;
  final bool isPlaying;
  final bool isFavorite;
  final double? width;
  final double? height;

  const GridAudioCard({
    super.key,
    required this.song,
    required this.onTap,
    this.onPlay,
    this.onFavorite,
    this.isPlaying = false,
    this.isFavorite = false,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return AudioCard(
      song: song,
      onTap: onTap,
      onPlay: onPlay,
      onFavorite: onFavorite,
      isPlaying: isPlaying,
      isFavorite: isFavorite,
      width: width,
      height: height,
      cardType: CardType.grid,
      showDuration: true,
      showAlbum: true,
    );
  }
}

/// Widget spécialisé pour ListView
class ListAudioCard extends StatelessWidget {
  final Song song;
  final VoidCallback onTap;
  final VoidCallback? onPlay;
  final VoidCallback? onFavorite;
  final bool isPlaying;
  final bool isFavorite;
  final double? width;

  const ListAudioCard({
    super.key,
    required this.song,
    required this.onTap,
    this.onPlay,
    this.onFavorite,
    this.isPlaying = false,
    this.isFavorite = false,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return AudioCard(
      song: song,
      onTap: onTap,
      onPlay: onPlay,
      onFavorite: onFavorite,
      isPlaying: isPlaying,
      isFavorite: isFavorite,
      width: width,
      cardType: CardType.list,
      showDuration: true,
      showAlbum: true,
    );
  }
}

/// Widget spécialisé pour vue compacte
class CompactAudioCard extends StatelessWidget {
  final Song song;
  final VoidCallback onTap;
  final VoidCallback? onPlay;
  final VoidCallback? onFavorite;
  final bool isPlaying;
  final bool isFavorite;
  final int? index;
  final double? width;

  const CompactAudioCard({
    super.key,
    required this.song,
    required this.onTap,
    this.onPlay,
    this.onFavorite,
    this.isPlaying = false,
    this.isFavorite = false,
    this.index,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return AudioCard(
      song: song,
      onTap: onTap,
      onPlay: onPlay,
      onFavorite: onFavorite,
      isPlaying: isPlaying,
      isFavorite: isFavorite,
      index: index,
      width: width,
      cardType: CardType.compact,
      showIndex: index != null,
      showDuration: true,
      showAlbum: false,
    );
  }
}
