// cspell:disable
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/logger.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/services/play_history_service.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/audio_track.dart';
import '../../../ui/theme/app_theme.dart';
import '../../../ui/theme/theme_extensions.dart';

/// ============================================================
/// TRACK OVERFLOW MENU — Mudoo Track Action System
/// ============================================================
/// Premium bottom sheet with track management actions.
/// Glassmorphism style matching Mudoo design system.
///
/// Actions:
/// - Play Next
/// - Add to Queue
/// - Add/Remove Favorite
/// - Edit Metadata (navigate to edit screen)
/// - View File Info
/// - Share Audio
/// - Delete Permanently (with confirmation)
/// ============================================================

/// Show track overflow menu as a premium bottom sheet
void showTrackOverflowMenu({
  required BuildContext context,
  required AudioTrack track,
  VoidCallback? onPlayNext,
  VoidCallback? onAddToQueue,
  VoidCallback? onToggleFavorite,
  VoidCallback? onEditMetadata,
  VoidCallback? onDeletePermanently,
}) {
  HapticService().tap();

  final l10n = AppLocalizations.of(context);
  final isFav = PlayHistoryService().isFavorite(track.id);

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _TrackOverflowSheet(
      track: track,
      l10n: l10n,
      isFavorite: isFav,
      onPlayNext: onPlayNext,
      onAddToQueue: onAddToQueue,
      onToggleFavorite: onToggleFavorite,
      onEditMetadata: onEditMetadata,
      onDeletePermanently: onDeletePermanently,
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// INTERNAL SHEET WIDGET
// ─────────────────────────────────────────────────────────────────────────────
class _TrackOverflowSheet extends StatelessWidget {
  final AudioTrack track;
  final AppLocalizations l10n;
  final bool isFavorite;
  final VoidCallback? onPlayNext;
  final VoidCallback? onAddToQueue;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onEditMetadata;
  final VoidCallback? onDeletePermanently;

  const _TrackOverflowSheet({
    required this.track,
    required this.l10n,
    required this.isFavorite,
    this.onPlayNext,
    this.onAddToQueue,
    this.onToggleFavorite,
    this.onEditMetadata,
    this.onDeletePermanently,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(MudooTheme.radiusXl),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            spreadRadius: 5,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Handle indicator ─────────────────────────────────────────
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.adaptiveOutline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // ── Track preview header ─────────────────────────────────────
            _buildTrackHeader(context),

            const Divider(height: 1),

            // ── Action list ───────────────────────────────────────────────
            _buildActionList(context),

            const SizedBox(height: MudooTheme.spaceMd),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      child: Row(
        children: [
          // Cover placeholder or actual cover
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: MudooTheme.accentGradient,
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            ),
            child: track.albumArtPath != null &&
                    track.albumArtPath!.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                    child: Image.file(
                      File(track.albumArtPath!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.music_note_rounded,
                        color: context.adaptiveText,
                        size: 28,
                      ),
                    ),
                  )
                : Icon(
                    Icons.music_note_rounded,
                    color: context.adaptiveText,
                    size: 28,
                  ),
          ),
          const SizedBox(width: MudooTheme.spaceMd),

          // Track info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.displayTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  track.artist,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveMutedText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${track.formattedDuration} • ${track.fileSizeFormatted}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.adaptiveMutedText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionList(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ── Playback Actions ────────────────────────────────────────────
        _ActionTile(
          icon: Icons.play_circle_fill_rounded,
          iconColor: MudooTheme.accent,
          title: 'Lire ensuite',
          onTap: () {
            Navigator.pop(context);
            onPlayNext?.call();
          },
        ),
        _ActionTile(
          icon: Icons.queue_music_rounded,
          iconColor: MudooTheme.accent,
          title: 'Ajouter à la file',
          onTap: () {
            Navigator.pop(context);
            onAddToQueue?.call();
          },
        ),

        const Divider(height: 1, indent: 56),

        // ── Library Actions ─────────────────────────────────────────────
        _ActionTile(
          icon: isFavorite
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          iconColor: isFavorite ? MudooTheme.error : context.adaptiveMutedText,
          title: isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris',
          onTap: () {
            Navigator.pop(context);
            onToggleFavorite?.call();
          },
        ),

        const Divider(height: 1, indent: 56),

        // ── Management Actions ──────────────────────────────────────────
        _ActionTile(
          icon: Icons.edit_rounded,
          iconColor: context.adaptiveMutedText,
          title: 'Modifier les métadonnées',
          onTap: () {
            Navigator.pop(context);
            onEditMetadata?.call();
          },
        ),
        _ActionTile(
          icon: Icons.info_outline_rounded,
          iconColor: context.adaptiveMutedText,
          title: 'Informations du fichier',
          onTap: () {
            Navigator.pop(context);
            _showFileInfo(context);
          },
        ),
        _ActionTile(
          icon: Icons.share_rounded,
          iconColor: context.adaptiveMutedText,
          title: 'Partager',
          onTap: () {
            Navigator.pop(context);
            _shareTrack(context);
          },
        ),

        const Divider(height: 1, indent: 56),

        // ── Destructive Actions ──────────────────────────────────────────
        if (onDeletePermanently != null)
          _ActionTile(
            icon: Icons.delete_forever_rounded,
            iconColor: MudooTheme.error,
            title: l10n.deleteFromDevice,
            textColor: MudooTheme.error,
            onTap: () {
              Navigator.pop(context);
              _showDeleteConfirmation(context);
            },
          ),
      ],
    );
  }

  void _showFileInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.adaptiveSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        ),
        title: Text(
          'Informations',
          style: TextStyle(color: context.adaptiveText),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _InfoRow(label: 'Titre', value: track.displayTitle),
              _InfoRow(label: 'Artiste', value: track.artist),
              _InfoRow(label: 'Album', value: track.album),
              _InfoRow(label: 'Durée', value: track.formattedDuration),
              _InfoRow(label: 'Format', value: track.extension.toUpperCase()),
              _InfoRow(label: 'Taille', value: track.fileSizeFormatted),
              if (track.bitrate != null)
                _InfoRow(label: 'Bitrate', value: '${track.bitrate} kbps'),
              if (track.sampleRate != null)
                _InfoRow(label: 'Sample Rate', value: '${track.sampleRate} Hz'),
              if (track.year != null)
                _InfoRow(label: 'Année', value: '${track.year}'),
              if (track.genre != null)
                _InfoRow(label: 'Genre', value: track.genre!),
              _InfoRow(label: 'Chemin', value: track.path, isPath: true),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Fermer',
              style: TextStyle(color: MudooTheme.accent),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.adaptiveSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        ),
        title: Row(
          children: [
            const Icon(Icons.warning_rounded, color: MudooTheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.deleteFromDevice,
                style: TextStyle(color: context.adaptiveText, fontSize: 18),
              ),
            ),
          ],
        ),
        content: Text(
          l10n.deleteFromDeviceDesc,
          style: TextStyle(color: context.adaptiveMutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Annuler',
              style: TextStyle(color: context.adaptiveMutedText),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onDeletePermanently?.call();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.error,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.deleteFromDevice),
          ),
        ],
      ),
    );
  }

  void _shareTrack(BuildContext context) {
    // Use platform channel to share file
    final box = context.findRenderObject() as RenderBox?;
    final size = box?.size;
    final rect = size != null
        ? box!.localToGlobal(Offset.zero) & size
        : Rect.zero;

    // Share via platform
    const platform = MethodChannel('com.mudoo.player/share');
    platform
        .invokeMethod('shareFile', {
          'path': track.path,
          'title': track.displayTitle,
          'mimeType': 'audio/*',
          'originX': rect.center.dx,
          'originY': rect.center.dy,
        })
        .catchError((e) {
          // Share failed silently - no context available in async callback
          Logger.warning('Share failed: $e');
          return null;
        });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ACTION TILE WIDGET
// ─────────────────────────────────────────────────────────────────────────────
class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;
  final Color? textColor;

  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: iconColor, size: 24),
      title: Text(
        title,
        style: TextStyle(
          color: textColor ?? context.adaptiveText,
          fontWeight: FontWeight.w500,
        ),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
      ),
      onTap: onTap,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// INFO ROW WIDGET
// ─────────────────────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isPath;

  const _InfoRow({
    required this.label,
    required this.value,
    this.isPath = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                color: context.adaptiveMutedText,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: context.adaptiveText, fontSize: 13),
              maxLines: isPath ? 3 : 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
