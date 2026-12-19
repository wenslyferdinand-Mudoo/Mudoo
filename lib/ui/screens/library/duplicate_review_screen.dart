import 'package:flutter/material.dart';
import '../../../core/engines/duplicate_detector.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/audio_track.dart';
import '../../../ui/theme/app_theme.dart';
import '../../../ui/theme/theme_extensions.dart';

/// Écran de revue en lecture seule des groupes de doublons.
///
/// Aucune action de suppression ou de masquage n'est proposée ici tant que
/// le masquage réversible n'est pas relié au dépôt de bibliothèque persistant.
class DuplicateReviewScreen extends StatelessWidget {
  final List<DuplicateGroup> groups;

  const DuplicateReviewScreen({super.key, required this.groups});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      appBar: AppBar(
        backgroundColor: context.adaptiveBackground,
        foregroundColor: context.adaptiveText,
        title: Text(AppLocalizations.of(context).duplicatesDetected),
      ),
      body: groups.isEmpty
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
              itemCount: groups.length,
              itemBuilder: (ctx, i) => _buildGroupCard(ctx, groups[i]),
            ),
    );
  }

  Widget _buildGroupCard(BuildContext context, DuplicateGroup group) {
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
                Expanded(
                  child: Text(
                    group.reason,
                    style: const TextStyle(
                      color: Colors.orange,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            Divider(
              color: context.adaptiveMutedText.withValues(alpha: 0.3),
              height: 16,
            ),
            ...group.tracks.map((track) => _buildTrackRow(context, track, group)),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackRow(
    BuildContext context,
    AudioTrack track,
    DuplicateGroup group,
  ) {
    final isKeep = track.id == group.keepTrack.id;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: isKeep
                ? const Tooltip(
                    message: 'Conserver',
                    child: Icon(Icons.star, color: MudooTheme.accent, size: 20),
                  )
                : Icon(
                    Icons.music_note_outlined,
                    color: context.adaptiveMutedText,
                    size: 20,
                  ),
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
