import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/engines/duplicate_detector.dart';
import '../../../core/services/notification_service.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/audio_track.dart';
import '../../../ui/theme/app_theme.dart';
import '../../../ui/theme/theme_extensions.dart';

/// Écran de révision et suppression des doublons
class DuplicateReviewScreen extends StatefulWidget {
  final List<DuplicateGroup> groups;

  const DuplicateReviewScreen({super.key, required this.groups});

  @override
  State<DuplicateReviewScreen> createState() => _DuplicateReviewScreenState();
}

class _DuplicateReviewScreenState extends State<DuplicateReviewScreen> {
  final Set<String> _selectedForDeletion = {};
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    // Pre-select all removal candidates
    for (final group in widget.groups) {
      for (final track in group.removeCandidates) {
        _selectedForDeletion.add(track.id);
      }
    }
  }

  int get _selectedCount => _selectedForDeletion.length;

  Future<void> _confirmDelete() async {
    if (_selectedForDeletion.isEmpty) return;

    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final dl10n = AppLocalizations.of(ctx);
        return AlertDialog(
          backgroundColor: ctx.adaptiveSurface,
          title: Text(
            dl10n.confirmDelete,
            style: TextStyle(color: ctx.adaptiveText),
          ),
          content: Text(
            'Supprimer $_selectedCount fichier${_selectedCount > 1 ? 's' : ''} ?\nCette action est irréversible.',
            style: TextStyle(color: ctx.adaptiveTextOnSurface),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(dl10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                dl10n.deleteDuplicates,
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed == null) return;

    if (confirmed != true) return;

    setState(() => _isDeleting = true);

    final allTracks = <AudioTrack>[];
    for (final g in widget.groups) {
      allTracks.addAll(g.tracks);
    }

    int removed = 0;
    for (final track in allTracks) {
      if (_selectedForDeletion.contains(track.id)) {
        try {
          final file = File(track.path);
          if (await file.exists()) {
            await file.delete();
            removed++;
          }
        } catch (e) {
          // Skip files that can't be deleted
        }
      }
    }

    await NotificationService().showCleanupCompleted(removed);

    if (mounted) {
      setState(() => _isDeleting = false);
      Navigator.of(context).pop(removed);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.duplicatesFound(removed)),
          backgroundColor: MudooTheme.accent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      appBar: AppBar(
        backgroundColor: context.adaptiveBackground,
        foregroundColor: context.adaptiveText,
        title: Text(AppLocalizations.of(context).duplicatesDetected),
        actions: [
          if (_selectedCount > 0)
            TextButton.icon(
              onPressed: _isDeleting ? null : _confirmDelete,
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              label: Text(
                'Supprimer ($_selectedCount)',
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
        ],
      ),
      body: _isDeleting
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: MudooTheme.accent),
                  const SizedBox(height: 16),
                  Text(
                    'Suppression en cours...',
                    style: TextStyle(color: context.adaptiveTextOnSurface),
                  ),
                ],
              ),
            )
          : widget.groups.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 64,
                    color: MudooTheme.accent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aucun doublon trouvé !',
                    style: TextStyle(
                      color: context.adaptiveText,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: widget.groups.length,
              itemBuilder: (ctx, i) => _buildGroupCard(widget.groups[i]),
            ),
    );
  }

  Widget _buildGroupCard(DuplicateGroup group) {
    return Card(
      color: context.adaptiveSurface,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: MudooTheme.accent.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.orange,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  group.reason,
                  style: const TextStyle(
                    color: Colors.orange,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            Divider(
              color: context.adaptiveMutedText.withValues(alpha: 0.3),
              height: 16,
            ),
            ...group.tracks.map((track) => _buildTrackRow(track, group)),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackRow(AudioTrack track, DuplicateGroup group) {
    final isKeep = track.id == group.keepTrack.id;
    final isSelected = _selectedForDeletion.contains(track.id);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (isKeep)
            const Tooltip(
              message: 'Conserver',
              child: Icon(Icons.star, color: MudooTheme.accent, size: 20),
            )
          else
            Checkbox(
              value: isSelected,
              activeColor: Colors.redAccent,
              onChanged: (val) {
                setState(() {
                  if (val == true) {
                    _selectedForDeletion.add(track.id);
                  } else {
                    _selectedForDeletion.remove(track.id);
                  }
                });
              },
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.displayTitle,
                  style: TextStyle(
                    color: isKeep
                        ? context.adaptiveText
                        : context.adaptiveTextOnSurface,
                    fontWeight: isKeep ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  track.path,
                  style: TextStyle(
                    color: context.adaptiveMutedText,
                    fontSize: 10,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            track.formattedDuration,
            style: TextStyle(color: context.adaptiveMutedText, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
