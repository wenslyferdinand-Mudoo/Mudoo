import 'package:flutter/material.dart';
import '../core/futurist_theme.dart';
import '../models/audio_model.dart';

/// Card audio semi-futuriste avec effets glow et animations
class FuturistAudioCard extends StatefulWidget {
  final Song song;
  final VoidCallback onTap;
  final VoidCallback? onPlay;
  final bool isPlaying;
  final bool showPlayButton;

  const FuturistAudioCard({
    super.key,
    required this.song,
    required this.onTap,
    this.onPlay,
    this.isPlaying = false,
    this.showPlayButton = true,
  });

  @override
  State<FuturistAudioCard> createState() => _FuturistAudioCardState();
}

class _FuturistAudioCardState extends State<FuturistAudioCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: GestureDetector(
            onTapDown: (_) => _animationController.forward(),
            onTapUp: (_) => _animationController.reverse(),
            onTapCancel: () => _animationController.reverse(),
            onTap: widget.onTap,
            child: FuturistTheme.glowCard(
              glowColor: widget.isPlaying
                  ? FuturistTheme.neonBlue
                  : FuturistTheme.neonPurple,
              elevation: widget.isPlaying ? 12 : 8,
              child: Container(
                height: 120,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Cover art avec effet glow
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: LinearGradient(
                          colors: [
                            FuturistTheme.neonPurple.withValues(alpha: 0.3),
                            FuturistTheme.neonBlue.withValues(alpha: 0.3),
                          ],
                        ),
                        border: Border.all(
                          color: widget.isPlaying
                              ? FuturistTheme.neonBlue.withValues(alpha: 0.5)
                              : FuturistTheme.neonPurple.withValues(alpha: 0.3),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                (widget.isPlaying
                                        ? FuturistTheme.neonBlue
                                        : FuturistTheme.neonPurple)
                                    .withValues(alpha: _glowAnimation.value),
                            blurRadius: 15,
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          widget.song.albumArt,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(
                              Icons.music_note,
                              color: FuturistTheme.neonBlue.withValues(
                                alpha: 0.7,
                              ),
                              size: 32,
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(width: 16),

                    // Informations de la chanson
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.song.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.song.artist,
                            style: TextStyle(
                              color: FuturistTheme.neonBlue.withValues(
                                alpha: 0.8,
                              ),
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.song.album,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: 12,
                              fontWeight: FontWeight.w300,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    // Bouton play avec effet néon
                    if (widget.showPlayButton)
                      GestureDetector(
                        onTap: widget.onPlay,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: widget.isPlaying
                                ? const LinearGradient(
                                    colors: [
                                      FuturistTheme.neonBlue,
                                      Color(0xFF3A7BD5),
                                    ],
                                  )
                                : FuturistTheme.primaryGradient,
                            boxShadow: [
                              BoxShadow(
                                color:
                                    (widget.isPlaying
                                            ? FuturistTheme.neonBlue
                                            : FuturistTheme.neonPurple)
                                        .withValues(alpha: 0.6),
                                blurRadius: 12,
                                spreadRadius: 0,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(
                            widget.isPlaying ? Icons.pause : Icons.play_arrow,
                            color: Colors.white,
                            size: 24,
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
}

/// Header semi-futuriste avec logo et notifications
class FuturistHeader extends StatelessWidget {
  final String title;
  final Widget? action;
  final bool showNotification;
  final int notificationCount;
  final VoidCallback? onNotificationTap;

  const FuturistHeader({
    super.key,
    required this.title,
    this.action,
    this.showNotification = true,
    this.notificationCount = 0,
    this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF0A0A0F),
            const Color(0xFF0A0A0F).withValues(alpha: 0.8),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Row(
        children: [
          // Logo Mudoo avec effet glow
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: FuturistTheme.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: FuturistTheme.neonPurple.withValues(alpha: 0.4),
                  blurRadius: 12,
                  spreadRadius: 0,
                ),
              ],
            ),
            child: const Icon(Icons.music_note, color: Colors.white, size: 24),
          ),

          const SizedBox(width: 12),

          // Titre
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w200,
                letterSpacing: 1.2,
              ),
            ),
          ),

          // Action personnalisée ou notifications
          if (action != null)
            action!
          else if (showNotification)
            FuturistTheme.notificationBadge(
              count: notificationCount,
              showDot: notificationCount == 0,
              child: GestureDetector(
                onTap: onNotificationTap,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: FuturistTheme.neonBlue.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    Icons.notifications_outlined,
                    color: FuturistTheme.neonBlue.withValues(alpha: 0.8),
                    size: 24,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Barre de navigation semi-futuriste
class FuturistBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const FuturistBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F0F1E), Color(0xFF0A0A0F)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        border: Border(
          top: BorderSide(
            color: FuturistTheme.neonPurple.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home,
            label: 'Accueil',
            index: 0,
          ),
          _buildNavItem(
            icon: Icons.library_music_outlined,
            activeIcon: Icons.library_music,
            label: 'Bibliothèque',
            index: 1,
          ),
          _buildNavItem(
            icon: Icons.search_outlined,
            activeIcon: Icons.search,
            label: 'Rechercher',
            index: 2,
          ),
          _buildNavItem(
            icon: Icons.person_outline,
            activeIcon: Icons.person,
            label: 'Profil',
            index: 3,
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
  }) {
    final isActive = currentIndex == index;

    return GestureDetector(
      onTap: () => onTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: isActive
              ? LinearGradient(
                  colors: [
                    FuturistTheme.neonBlue.withValues(alpha: 0.2),
                    FuturistTheme.neonBlue.withValues(alpha: 0.1),
                  ],
                )
              : null,
          border: isActive
              ? Border.all(
                  color: FuturistTheme.neonBlue.withValues(alpha: 0.5),
                  width: 1,
                )
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive
                  ? FuturistTheme.neonBlue
                  : Colors.white.withValues(alpha: 0.6),
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isActive
                    ? FuturistTheme.neonBlue
                    : Colors.white.withValues(alpha: 0.6),
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Barre de recherche semi-futuriste
class FuturistSearchBar extends StatefulWidget {
  final String hintText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final TextEditingController? controller;

  const FuturistSearchBar({
    super.key,
    required this.hintText,
    this.onChanged,
    this.onClear,
    this.controller,
  });

  @override
  State<FuturistSearchBar> createState() => _FuturistSearchBarState();
}

class _FuturistSearchBarState extends State<FuturistSearchBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _glowAnimation;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _glowAnimation = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: const LinearGradient(
              colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: _isFocused
                  ? FuturistTheme.neonBlue.withValues(alpha: 0.8)
                  : FuturistTheme.neonPurple.withValues(alpha: 0.3),
              width: _isFocused ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color:
                    (_isFocused
                            ? FuturistTheme.neonBlue
                            : FuturistTheme.neonPurple)
                        .withValues(alpha: _glowAnimation.value),
                blurRadius: _isFocused ? 20 : 10,
                spreadRadius: 0,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: widget.controller,
            onChanged: widget.onChanged,
            onTap: () {
              setState(() => _isFocused = true);
              _animationController.forward();
            },
            onSubmitted: (_) {
              setState(() => _isFocused = false);
              _animationController.reverse();
            },
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontWeight: FontWeight.w300,
                letterSpacing: 0.5,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: _isFocused
                    ? FuturistTheme.neonBlue
                    : Colors.white.withValues(alpha: 0.6),
                size: 24,
              ),
              suffixIcon: widget.controller?.text.isNotEmpty == true
                  ? GestureDetector(
                      onTap: () {
                        widget.controller?.clear();
                        widget.onClear?.call();
                      },
                      child: Icon(
                        Icons.clear,
                        color: FuturistTheme.neonPink.withValues(alpha: 0.8),
                        size: 20,
                      ),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.5,
            ),
          ),
        );
      },
    );
  }
}
