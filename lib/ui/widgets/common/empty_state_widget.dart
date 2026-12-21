import 'package:flutter/material.dart';
import '../../../ui/theme/app_theme.dart';

/// ============================================
/// EMPTY STATE WIDGET — MUDOO
/// ============================================
/// Widget d'état vide réutilisable pour toutes
/// les listes (bibliothèque, favoris, playlists…)

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool showGlow;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.showGlow = true,
  });

  // ── Presets ────────────────────────────────────────────────

  const EmptyState.library({
    super.key,
    this.actionLabel,
    this.onAction,
    this.showGlow = true,
  }) : icon = Icons.library_music_rounded,
       title = 'Bibliothèque vide',
       subtitle = 'Aucune musique trouvée.\nAppuyez pour lancer un scan.';

  const EmptyState.favorites({
    super.key,
    this.actionLabel,
    this.onAction,
    this.showGlow = true,
  }) : icon = Icons.favorite_border_rounded,
       title = 'Aucun favori',
       subtitle = 'Ajoutez des musiques à vos favoris\nen appuyant sur le cœur.';

  const EmptyState.playlists({
    super.key,
    this.actionLabel,
    this.onAction,
    this.showGlow = true,
  }) : icon = Icons.queue_music_rounded,
       title = 'Aucune playlist',
       subtitle = 'Créez votre première playlist\npour organiser votre musique.';

  const EmptyState.search({
    super.key,
    this.actionLabel,
    this.onAction,
    this.showGlow = true,
  }) : icon = Icons.search_off_rounded,
       title = 'Aucun résultat',
       subtitle = 'Essayez un autre terme de recherche.';

  const EmptyState.history({
    super.key,
    this.actionLabel,
    this.onAction,
    this.showGlow = true,
  }) : icon = Icons.history_rounded,
       title = 'Aucun historique',
       subtitle = 'Votre historique d\'écoute apparaîtra ici.';

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MudooTheme.spaceXl,
          vertical: MudooTheme.spaceLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon with optional glow
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: MudooTheme.surface,
                boxShadow: showGlow
                    ? [
                        BoxShadow(
                          color: MudooTheme.accent.withValues(alpha: 0.15),
                          blurRadius: 30,
                          spreadRadius: 4,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                icon,
                size: 44,
                color: MudooTheme.accent.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: MudooTheme.spaceLg),
            // Title
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: MudooTheme.onBackground,
              ),
              textAlign: TextAlign.center,
            ),
            // Subtitle
            if (subtitle != null) ...[
              const SizedBox(height: MudooTheme.spaceSm),
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: MudooTheme.onSurfaceMuted,
                  height: 1.6,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            // Action button
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: MudooTheme.spaceLg),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(actionLabel!),
                style: FilledButton.styleFrom(
                  backgroundColor: MudooTheme.accent,
                  foregroundColor: MudooTheme.onBackground,
                  padding: const EdgeInsets.symmetric(
                    horizontal: MudooTheme.spaceLg,
                    vertical: MudooTheme.spaceMd,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(MudooTheme.radiusFull),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
