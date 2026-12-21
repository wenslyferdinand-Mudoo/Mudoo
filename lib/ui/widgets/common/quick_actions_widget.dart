import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/audio_provider.dart';
import '../../../ui/theme/app_theme.dart';
import '../../../core/services/haptic_service.dart';
import '../../screens/futurist_now_playing_screen.dart';

// ─── Local accent for quick actions ──────────────────────────────────────────
const Color _kCyan = Color(0xFF00D1FF);
const Color _kGreen = Color(0xFF00C897);
const Color _kPink = Color(0xFFFF6B9D);
const Color _kAmber = Color(0xFFFFB800);

// ─────────────────────────────────────────────────────────────────────────────
/// Widget Actions Rapides Mudoo.
/// Grille de raccourcis vers le contenu populaire / fréquemment écouté.
/// Connecté à [audioStateProvider] via Riverpod.
// ─────────────────────────────────────────────────────────────────────────────
class QuickActionsWidget extends ConsumerWidget {
  const QuickActionsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTrack = ref.watch(currentTrackStreamProvider).valueOrNull;
    final playlist = ref.watch(queueProvider);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MudooTheme.radiusXl),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF18182A), Color(0xFF0E0E1A)],
        ),
        border: Border.all(color: _kCyan.withValues(alpha: 0.18), width: 1),
        boxShadow: [
          BoxShadow(
            color: _kCyan.withValues(alpha: 0.08),
            blurRadius: 24,
            spreadRadius: 0,
          ),
          BoxShadow(
            color: MudooTheme.accent.withValues(alpha: 0.08),
            blurRadius: 40,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(MudooTheme.spaceMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ─────────────────────────────────────────
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(MudooTheme.radiusXs),
                    gradient: const LinearGradient(
                      colors: [MudooTheme.accent, _kCyan],
                    ),
                  ),
                  child: const Text(
                    'MUDOO',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                const SizedBox(width: MudooTheme.spaceSm),
                const Text(
                  'Actions Rapides',
                  style: TextStyle(
                    color: MudooTheme.onBackground,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),

            const SizedBox(height: MudooTheme.spaceSm),

            // ── Search bar mockup ───────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: MudooTheme.spaceSm,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                color: MudooTheme.surface,
                border: Border.all(color: MudooTheme.outline, width: 1),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    color: MudooTheme.onSurfaceMuted,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      currentTrack != null
                          ? currentTrack.displayTitle
                          : 'Rechercher votre musique...',
                      style: const TextStyle(
                        color: MudooTheme.onSurfaceMuted,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: MudooTheme.spaceMd),

            // ── Action grid ────────────────────────────────────
            Row(
              children: [
                _ActionTile(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Top Écoutés',
                  color: _kPink,
                  onTap: () {
                    HapticService().tap();
                    if (currentTrack != null) {
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          pageBuilder: (_, __, ___) => const NowPlayingScreen(),
                          transitionsBuilder: (_, anim, __, child) =>
                              SlideTransition(
                                position:
                                    Tween(
                                      begin: const Offset(0, 1),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: anim,
                                        curve: Curves.easeOutCubic,
                                      ),
                                    ),
                                child: child,
                              ),
                        ),
                      );
                    }
                  },
                ),
                _ActionTile(
                  icon: Icons.history_rounded,
                  label: 'Récents',
                  color: MudooTheme.accent,
                  onTap: () {
                    HapticService().tap();
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const NowPlayingScreen(),
                      ),
                    );
                  },
                ),
                _ActionTile(
                  icon: Icons.favorite_rounded,
                  label: 'Favoris',
                  color: _kAmber,
                  onTap: () {
                    HapticService().tap();
                  },
                ),
                _ActionTile(
                  icon: Icons.library_music_rounded,
                  label: 'Explorer',
                  color: _kGreen,
                  onTap: () {
                    HapticService().tap();
                  },
                ),
              ],
            ),

            // ── Recently played row ─────────────────────────────
            if (playlist.isNotEmpty) ...[
              const SizedBox(height: MudooTheme.spaceMd),
              const Text(
                'Récemment écoutés',
                style: TextStyle(
                  color: MudooTheme.onSurfaceMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: playlist.length.clamp(0, 5),
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final track = playlist[i];
                    final isActive = currentTrack?.id == track.id;
                    return GestureDetector(
                      onTap: () {
                        HapticService().tap();
                        ref.read(audioControlProvider).playTrack(track);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: MudooTheme.spaceSm,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(
                            MudooTheme.radiusMd,
                          ),
                          color: isActive
                              ? MudooTheme.accent.withValues(alpha: 0.2)
                              : MudooTheme.surface,
                          border: Border.all(
                            color: isActive
                                ? MudooTheme.accent.withValues(alpha: 0.5)
                                : MudooTheme.outline,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isActive
                                  ? Icons.equalizer_rounded
                                  : Icons.music_note_rounded,
                              color: isActive
                                  ? MudooTheme.accent
                                  : MudooTheme.onSurfaceMuted,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 150),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    track.displayTitle,
                                    style: TextStyle(
                                      color: isActive
                                          ? MudooTheme.onBackground
                                          : MudooTheme.onSurface,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    track.displayArtist,
                                    style: const TextStyle(
                                      color: MudooTheme.onSurfaceMuted,
                                      fontSize: 9,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Tuile d'action individuelle — icône + label.
// ─────────────────────────────────────────────────────────────────────────────
class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.12),
                border: Border.all(
                  color: color.withValues(alpha: 0.4),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.2),
                    blurRadius: 12,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                color: MudooTheme.onSurfaceMuted,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
