// cspell:disable
import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';
import '../ui/theme/app_theme.dart';

/// =====================================================================
/// MULTI SELECT TOOLBAR — Mudoo Phase 2 / Sprint A
/// =====================================================================
/// Bottom action bar shown when multi-selection mode is active.
/// Stateless widget — all state is owned by the parent screen.
/// =====================================================================
class MultiSelectToolbar extends StatelessWidget {
  const MultiSelectToolbar({
    super.key,
    required this.selectedCount,
    required this.totalCount,
    required this.onCancel,
    required this.onSelectAll,
    required this.onDeleteSelected,
    this.onAddToPlaylist,
    this.onFavoriteSelected,
  });

  final int selectedCount;
  final int totalCount;
  final VoidCallback onCancel;
  final VoidCallback onSelectAll;
  final VoidCallback onDeleteSelected;
  final VoidCallback? onAddToPlaylist;
  final VoidCallback? onFavoriteSelected;

  bool get _allSelected => selectedCount == totalCount && totalCount > 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: MudooTheme.surfaceElevated,
        border: const Border(
          top: BorderSide(color: MudooTheme.outline, width: 0.5),
        ),
        boxShadow: MudooTheme.shadowLg,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header row ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MudooTheme.spaceMd,
                MudooTheme.spaceSm,
                MudooTheme.spaceSm,
                0,
              ),
              child: Row(
                children: [
                  // Cancel button
                  GestureDetector(
                    onTap: onCancel,
                    child: const Icon(
                      Icons.close,
                      color: MudooTheme.onSurfaceVariant,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: MudooTheme.spaceMd),

                  // Selection count
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: MudooTheme.animFast,
                      child: Text(
                        selectedCount == 0
                            ? l10n.selectionMode
                            : l10n.selectedCount(selectedCount),
                        key: ValueKey<int>(selectedCount),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: selectedCount > 0
                              ? MudooTheme.accent
                              : MudooTheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),

                  // Select All / Deselect All toggle
                  TextButton(
                    onPressed: onSelectAll,
                    style: TextButton.styleFrom(
                      foregroundColor: MudooTheme.accent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: MudooTheme.spaceSm,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      _allSelected ? l10n.deselectAll : l10n.selectAll,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Action buttons row ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: MudooTheme.spaceSm,
                vertical: MudooTheme.spaceSm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Favorite
                  if (onFavoriteSelected != null)
                    _ActionButton(
                      icon: Icons.favorite_border_rounded,
                      label: l10n.favoriteSelected,
                      onTap: selectedCount > 0 ? onFavoriteSelected : null,
                      color: MudooTheme.error,
                    ),

                  // Add to playlist
                  if (onAddToPlaylist != null)
                    _ActionButton(
                      icon: Icons.playlist_add_rounded,
                      label: l10n.addSelectedToPlaylist,
                      onTap: selectedCount > 0 ? onAddToPlaylist : null,
                      color: MudooTheme.secondaryAccent,
                    ),

                  // Delete
                  _ActionButton(
                    icon: Icons.delete_outline_rounded,
                    label: l10n.deleteSelected,
                    onTap: selectedCount > 0 ? onDeleteSelected : null,
                    color: MudooTheme.error,
                    isPrimary: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Private helper widget ──────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
    this.isPrimary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    final effectiveColor = enabled ? color : MudooTheme.onSurfaceMuted;

    return Expanded(
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: MudooTheme.animFast,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(
            horizontal: MudooTheme.spaceSm,
            vertical: MudooTheme.spaceSm,
          ),
          decoration: isPrimary && enabled
              ? BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                  border: Border.all(
                    color: color.withValues(alpha: 0.3),
                    width: 0.5,
                  ),
                )
              : null,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: effectiveColor, size: 22),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: effectiveColor,
                  fontSize: 11,
                  fontWeight: isPrimary ? FontWeight.w600 : FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
