import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/engines/duplicate_detector.dart';
import '../../../core/services/notification_service.dart';
import '../../../models/audio_track.dart';
import '../../../ui/theme/app_theme.dart';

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

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MudooTheme.surface,
        title: const Text(
          'Confirmer la suppression',
          style: TextStyle(color: MudooTheme.onBackground),
        ),
        content: Text(
          'Supprimer $_selectedCount fichier${_selectedCount > 1 ? 's' : ''} ?\nCette action est irréversible.',
          style: const TextStyle(color: MudooTheme.onSurface),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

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
          content: Text('$removed fichier${removed > 1 ? 's' : ''} supprimé${removed > 1 ? 's' : ''}'),
          backgroundColor: MudooTheme.accent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MudooTheme.background,
      appBar: AppBar(
        backgroundColor: MudooTheme.background,
        foregroundColor: MudooTheme.onBackground,
        title: const Text('Doublons détectés'),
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
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: MudooTheme.accent),
                  SizedBox(height: 16),
                  Text(
                    'Suppression en cours...',
                    style: TextStyle(color: MudooTheme.onSurface),
                  ),
                ],
              ),
            )
          : widget.groups.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_outline,
                          size: 64, color: MudooTheme.accent),
                      SizedBox(height: 16),
                      Text(
                        'Aucun doublon trouvé !',
                        style: TextStyle(
                          color: MudooTheme.onBackground,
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
      color: MudooTheme.surface,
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
                const Icon(Icons.warning_amber_rounded,
                    color: Colors.orange, size: 16),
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
            const Divider(color: MudooTheme.onSurfaceMuted, height: 16),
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
                        ? MudooTheme.onBackground
                        : MudooTheme.onSurface,
                    fontWeight:
                        isKeep ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  track.path,
                  style: const TextStyle(
                    color: MudooTheme.onSurfaceMuted,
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
            style: const TextStyle(
              color: MudooTheme.onSurfaceMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
