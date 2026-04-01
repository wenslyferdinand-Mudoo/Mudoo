// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../core/mudoo_theme.dart';

/// ============================================
/// MUDOO WIDGETS - Design Semi-Futuriste
/// ============================================
/// Widgets réutilisables pour l'application Mudoo
/// Style: Néon, moderne, animations fluides

// ==========================================
// BOUTONS NÉON
// ==========================================

class NeonButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final NeonButtonVariant variant;
  final NeonButtonSize size;
  final bool isLoading;
  final bool isGlow;

  const NeonButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = NeonButtonVariant.primary,
    this.size = NeonButtonSize.medium,
    this.isLoading = false,
    this.isGlow = true,
  });

  @override
  State<NeonButton> createState() => _NeonButtonState();
}

class _NeonButtonState extends State<NeonButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
    _controller.forward();
  }

  void _onTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  void _onTapCancel() {
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  Color get _backgroundColor {
    switch (widget.variant) {
      case NeonButtonVariant.primary:
        return MudooTheme.neonBlue;
      case NeonButtonVariant.secondary:
        return MudooTheme.neonPurple;
      case NeonButtonVariant.tertiary:
        return MudooTheme.neonTurquoise;
      case NeonButtonVariant.outline:
        return Colors.transparent;
      case NeonButtonVariant.ghost:
        return Colors.transparent;
    }
  }

  Color get _textColor {
    switch (widget.variant) {
      case NeonButtonVariant.primary:
      case NeonButtonVariant.secondary:
      case NeonButtonVariant.tertiary:
        return MudooTheme.backgroundDark;
      case NeonButtonVariant.outline:
      case NeonButtonVariant.ghost:
        return MudooTheme.textPrimary;
    }
  }

  BoxBorder? get _border {
    if (widget.variant == NeonButtonVariant.outline) {
      return Border.all(
        color: _isPressed ? MudooTheme.neonBlue : MudooTheme.grey600,
        width: 2,
      );
    }
    return null;
  }

  List<BoxShadow> get _shadows {
    if (!widget.isGlow || widget.variant == NeonButtonVariant.ghost) {
      return [];
    }
    if (_isPressed) {
      switch (widget.variant) {
        case NeonButtonVariant.primary:
          return [MudooTheme.shadowNeonBlue];
        case NeonButtonVariant.secondary:
          return [MudooTheme.shadowNeonPurple];
        case NeonButtonVariant.tertiary:
          return [MudooTheme.shadowNeonTurquoise];
        default:
          return [];
      }
    }
    return [];
  }

  EdgeInsets get _padding {
    switch (widget.size) {
      case NeonButtonSize.small:
        return const EdgeInsets.symmetric(horizontal: 16, vertical: 8);
      case NeonButtonSize.medium:
        return const EdgeInsets.symmetric(horizontal: 24, vertical: 12);
      case NeonButtonSize.large:
        return const EdgeInsets.symmetric(horizontal: 32, vertical: 16);
    }
  }

  double get _fontSize {
    switch (widget.size) {
      case NeonButtonSize.small:
        return 12;
      case NeonButtonSize.medium:
        return 14;
      case NeonButtonSize.large:
        return 16;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.isLoading ? null : widget.onPressed,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              padding: _padding,
              decoration: BoxDecoration(
                color: _backgroundColor,
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                border: _border,
                boxShadow: _shadows,
              ),
              child: widget.isLoading
                  ? SizedBox(
                      width: _fontSize,
                      height: _fontSize,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(_textColor),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(
                            widget.icon,
                            color: _textColor,
                            size: _fontSize + 4,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          widget.label,
                          style: MudooTheme.labelLarge.copyWith(
                            color: _textColor,
                            fontSize: _fontSize,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

enum NeonButtonVariant { primary, secondary, tertiary, outline, ghost }

enum NeonButtonSize { small, medium, large }

// ==========================================
// CARTE DE MUSIQUE NÉON
// ==========================================

class MusicCard extends StatefulWidget {
  final String? coverUrl;
  final String title;
  final String artist;
  final String? album;
  final int? playCount;
  final bool isFavorite;
  final bool isPlaying;
  final double? progress;
  final VoidCallback? onTap;
  final VoidCallback? onPlay;
  final VoidCallback? onFavorite;
  final VoidCallback? onShare;
  final VoidCallback? onMore;

  const MusicCard({
    super.key,
    this.coverUrl,
    required this.title,
    required this.artist,
    this.album,
    this.playCount,
    this.isFavorite = false,
    this.isPlaying = false,
    this.progress,
    this.onTap,
    this.onPlay,
    this.onFavorite,
    this.onShare,
    this.onMore,
  });

  @override
  State<MusicCard> createState() => _MusicCardState();
}

class _MusicCardState extends State<MusicCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onEnter(PointerEvent details) {
    setState(() => _isHovered = true);
    _controller.forward();
  }

  void _onExit(PointerEvent details) {
    setState(() => _isHovered = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: _onEnter,
      onExit: _onExit,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            gradient: MudooTheme.gradientCard,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            border: Border.all(
              color: _isHovered || widget.isPlaying
                  ? MudooTheme.neonBlue.withOpacity(0.5)
                  : MudooTheme.grey700,
              width: _isHovered || widget.isPlaying ? 2 : 1,
            ),
            boxShadow: _isHovered
                ? [MudooTheme.shadowMd, MudooTheme.shadowNeonBlue]
                : [MudooTheme.shadowSm],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd - 1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cover avec overlay
                Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [MudooTheme.grey700, MudooTheme.grey800],
                          ),
                        ),
                        child: widget.coverUrl != null
                            ? Image.network(
                                widget.coverUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return _buildPlaceholder();
                                },
                              )
                            : _buildPlaceholder(),
                      ),
                    ),
                    // Overlay au survol
                    AnimatedOpacity(
                      opacity: _isHovered ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              MudooTheme.backgroundDark.withOpacity(0.8),
                            ],
                          ),
                        ),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildActionButton(
                                icon: widget.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                onTap: widget.onPlay,
                                isPrimary: true,
                              ),
                              const SizedBox(width: 8),
                              _buildActionButton(
                                icon: widget.isFavorite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                onTap: widget.onFavorite,
                                color: widget.isFavorite
                                    ? MudooTheme.neonPink
                                    : null,
                              ),
                              const SizedBox(width: 8),
                              _buildActionButton(
                                icon: Icons.share_rounded,
                                onTap: widget.onShare,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Badge lecture en cours
                    if (widget.isPlaying)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: MudooTheme.neonBlue,
                            borderRadius: BorderRadius.circular(
                              MudooTheme.radiusSm,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildWaveAnimation(),
                              const SizedBox(width: 4),
                              Text(
                                'PLAYING',
                                style: MudooTheme.labelSmall.copyWith(
                                  color: MudooTheme.backgroundDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // Indicateur plays
                    if (widget.playCount != null && widget.playCount! > 0)
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: MudooTheme.backgroundDark.withOpacity(0.8),
                            borderRadius: BorderRadius.circular(
                              MudooTheme.radiusSm,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.play_arrow_rounded,
                                size: 12,
                                color: MudooTheme.neonTurquoise,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _formatPlayCount(widget.playCount!),
                                style: MudooTheme.labelSmall.copyWith(
                                  color: MudooTheme.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                // Informations
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: MudooTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.artist,
                        style: MudooTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (widget.album != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          widget.album!,
                          style: MudooTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                // Barre de progression
                if (widget.progress != null)
                  LinearProgressIndicator(
                    value: widget.progress,
                    backgroundColor: MudooTheme.grey700,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      MudooTheme.neonBlue,
                    ),
                    minHeight: 2,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            MudooTheme.neonBlue.withOpacity(0.3),
            MudooTheme.neonPurple.withOpacity(0.3),
          ],
        ),
      ),
      child: const Center(
        child: Icon(
          Icons.music_note_rounded,
          size: 48,
          color: MudooTheme.textSecondary,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    VoidCallback? onTap,
    bool isPrimary = false,
    Color? color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: isPrimary ? 48 : 36,
        height: isPrimary ? 48 : 36,
        decoration: BoxDecoration(
          color: isPrimary
              ? MudooTheme.neonBlue
              : MudooTheme.backgroundDark.withOpacity(0.8),
          borderRadius: BorderRadius.circular(isPrimary ? 24 : 18),
          boxShadow: isPrimary ? [MudooTheme.shadowNeonBlue] : null,
        ),
        child: Icon(
          icon,
          color:
              color ??
              (isPrimary ? MudooTheme.backgroundDark : MudooTheme.textPrimary),
          size: isPrimary ? 24 : 18,
        ),
      ),
    );
  }

  Widget _buildWaveAnimation() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildWaveBar(0.6),
        const SizedBox(width: 2),
        _buildWaveBar(0.9),
        const SizedBox(width: 2),
        _buildWaveBar(0.5),
      ],
    );
  }

  Widget _buildWaveBar(double height) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: 2,
      height: 8 * height,
      decoration: BoxDecoration(
        color: MudooTheme.backgroundDark,
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }

  String _formatPlayCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}

// ==========================================
// BARRE DE PROGRESSION NÉON
// ==========================================

class NeonProgressBar extends StatelessWidget {
  final double progress;
  final double? buffered;
  final ValueChanged<double>? onSeek;
  final bool showTime;
  final String? currentTime;
  final String? totalTime;

  const NeonProgressBar({
    super.key,
    required this.progress,
    this.buffered,
    this.onSeek,
    this.showTime = true,
    this.currentTime,
    this.totalTime,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Barre de progression
        GestureDetector(
          onTapDown: onSeek != null
              ? (details) {
                  final RenderBox box = context.findRenderObject() as RenderBox;
                  final position = details.localPosition;
                  final percent = (position.dx / box.size.width).clamp(
                    0.0,
                    1.0,
                  );
                  onSeek?.call(percent);
                }
              : null,
          child: Container(
            height: 6,
            decoration: BoxDecoration(
              color: MudooTheme.grey800,
              borderRadius: BorderRadius.circular(3),
            ),
            child: Stack(
              children: [
                // Buffered
                if (buffered != null)
                  FractionallySizedBox(
                    widthFactor: buffered,
                    child: Container(
                      decoration: BoxDecoration(
                        color: MudooTheme.grey600,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                // Progress
                FractionallySizedBox(
                  widthFactor: progress.clamp(0, 1),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [MudooTheme.neonBlue, MudooTheme.neonTurquoise],
                      ),
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: [
                        BoxShadow(
                          color: MudooTheme.neonBlue.withOpacity(0.5),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
                // Thumb
                Positioned(
                  left:
                      (progress.clamp(0, 1) *
                          (MediaQuery.of(context).size.width - 64)) -
                      8,
                  top: -5,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: MudooTheme.neonTurquoise,
                      shape: BoxShape.circle,
                      boxShadow: [
                        MudooTheme.shadowNeonTurquoise,
                        BoxShadow(
                          color: MudooTheme.neonTurquoise.withOpacity(0.3),
                          blurRadius: 12,
                          spreadRadius: 4,
                        ),
                      ],
                      border: Border.all(
                        color: MudooTheme.backgroundDark,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Temps
        if (showTime && (currentTime != null || totalTime != null))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(currentTime ?? '0:00', style: MudooTheme.labelMedium),
                Text(totalTime ?? '0:00', style: MudooTheme.labelMedium),
              ],
            ),
          ),
      ],
    );
  }
}

// ==========================================
// CHIP / BADGE NÉON
// ==========================================

class NeonChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  final IconData? icon;
  final NeonChipStyle style;

  const NeonChip({
    super.key,
    required this.label,
    this.isSelected = false,
    this.onTap,
    this.icon,
    this.style = NeonChipStyle.filled,
  });

  @override
  Widget build(BuildContext context) {
    final isFilled = style == NeonChipStyle.filled;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (isFilled
                    ? MudooTheme.neonBlue
                    : MudooTheme.neonBlue.withOpacity(0.2))
              : (isFilled ? MudooTheme.grey800 : Colors.transparent),
          borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
          border: Border.all(
            color: isSelected
                ? MudooTheme.neonBlue
                : (isFilled ? Colors.transparent : MudooTheme.grey600),
            width: isFilled ? 0 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: MudooTheme.neonBlue.withOpacity(0.3),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected
                    ? (isFilled
                          ? MudooTheme.backgroundDark
                          : MudooTheme.neonBlue)
                    : MudooTheme.textSecondary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: MudooTheme.labelMedium.copyWith(
                color: isSelected
                    ? (isFilled
                          ? MudooTheme.backgroundDark
                          : MudooTheme.neonBlue)
                    : MudooTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum NeonChipStyle { filled, outlined }

// ==========================================
// EN-TÊTE NÉON
// ==========================================

class NeonHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showBackButton;
  final VoidCallback? onBack;

  const NeonHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions,
    this.showBackButton = false,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [MudooTheme.backgroundElevated, MudooTheme.backgroundDark],
        ),
        border: Border(bottom: BorderSide(color: MudooTheme.grey800, width: 1)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (showBackButton)
              GestureDetector(
                onTap: onBack ?? () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: MudooTheme.grey800,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    color: MudooTheme.textPrimary,
                    size: 20,
                  ),
                ),
              ),
            if (showBackButton) const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: MudooTheme.headlineMedium),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(subtitle!, style: MudooTheme.bodyMedium),
                  ],
                ],
              ),
            ),
            if (actions != null) ...[
              const SizedBox(width: 16),
              Row(mainAxisSize: MainAxisSize.min, children: actions!),
            ],
          ],
        ),
      ),
    );
  }
}

// ==========================================
// BARRE DE NAVIGATION INFÉRIEURE NÉON
// ==========================================

class NeonBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final List<NeonNavItem> items;

  const NeonBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: MudooTheme.backgroundElevated,
        border: const Border(
          top: BorderSide(color: MudooTheme.grey800, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: MudooTheme.backgroundDark.withOpacity(0.5),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = index == currentIndex;

              return GestureDetector(
                onTap: () => onTap(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? MudooTheme.neonBlue.withOpacity(0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSelected ? item.selectedIcon : item.icon,
                        color: isSelected
                            ? MudooTheme.neonBlue
                            : MudooTheme.grey500,
                        size: 24,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        style: MudooTheme.labelSmall.copyWith(
                          color: isSelected
                              ? MudooTheme.neonBlue
                              : MudooTheme.grey500,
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
}

class NeonNavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const NeonNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}

// ==========================================
// INDICATEUR DE POPULARITÉ
// ==========================================

class PopularityIndicator extends StatelessWidget {
  final int rank;
  final double popularity; // 0.0 à 1.0

  const PopularityIndicator({
    super.key,
    required this.rank,
    this.popularity = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    Color color;
    if (rank <= 3) {
      color = MudooTheme.neonTurquoise;
    } else if (rank <= 10) {
      color = MudooTheme.neonBlue;
    } else {
      color = MudooTheme.grey500;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
        border: Border.all(color: color.withOpacity(0.5), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            rank <= 3 ? Icons.emoji_events_rounded : Icons.trending_up_rounded,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            '#$rank',
            style: MudooTheme.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// GRAPHIQUE DE STATISTIQUES
// ==========================================

class ListeningStatsChart extends StatelessWidget {
  final List<double> data;
  final List<String>? labels;
  final double maxValue;
  final Color color;

  const ListeningStatsChart({
    super.key,
    required this.data,
    this.labels,
    required this.maxValue,
    this.color = MudooTheme.neonBlue,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Graphique en barres
        Container(
          height: 120,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: MudooTheme.backgroundCard,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: data.map((value) {
              final height = (value / maxValue) * 80;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Valeur
                      Text(
                        value.toInt().toString(),
                        style: MudooTheme.labelSmall.copyWith(
                          color: MudooTheme.textTertiary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Barre
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOut,
                        height: height,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [color, color.withOpacity(0.6)],
                          ),
                          borderRadius: BorderRadius.vertical(
                            top: const Radius.circular(4),
                            bottom: Radius.circular(height > 0 ? 0 : 4),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: color.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, -2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        // Labels
        if (labels != null) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: labels!.map((label) {
                return Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: MudooTheme.labelSmall.copyWith(
                      color: MudooTheme.textTertiary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }
}

// ==========================================
// SECTION TITRE
// ==========================================

class SectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  const SectionTitle({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: MudooTheme.neonBlue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
              ),
              child: Icon(icon, size: 18, color: MudooTheme.neonBlue),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: MudooTheme.headlineSmall),
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  width: 40,
                  height: 3,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [MudooTheme.neonBlue, MudooTheme.neonTurquoise],
                    ),
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null)
            GestureDetector(
              onTap: onAction,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: MudooTheme.labelMedium.copyWith(
                      color: MudooTheme.neonBlue,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: MudooTheme.neonBlue,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ==========================================
// FILTRE HORIZONTAL
// ==========================================

class HorizontalFilter extends StatelessWidget {
  final List<String> options;
  final String selectedOption;
  final Function(String) onSelect;
  final Map<String, IconData>? icons;

  const HorizontalFilter({
    super.key,
    required this.options,
    required this.selectedOption,
    required this.onSelect,
    this.icons,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: options.map((option) {
          final isSelected = option == selectedOption;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: NeonChip(
              label: option,
              icon: icons?[option],
              isSelected: isSelected,
              onTap: () => onSelect(option),
              style: NeonChipStyle.outlined,
            ),
          );
        }).toList(),
      ),
    );
  }
}
