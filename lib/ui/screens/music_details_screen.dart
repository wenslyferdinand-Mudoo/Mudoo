// cspell:disable
import 'package:flutter/material.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import 'metadata_editor_screen.dart';

/// ============================================
/// MUSIC DETAILS SCREEN - MUDOO
/// ============================================
/// Affiche les métadonnées complètes d'une musique
/// avec actions: favoris, édition, partage

class MusicDetailsScreen extends StatelessWidget {
  final Map<String, dynamic>? song;

  const MusicDetailsScreen({super.key, this.song});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: MudooTheme.accentGradient,
                ),
                child: const Center(
                  child: Icon(
                    Icons.music_note_rounded,
                    size: 100,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_rounded),
                onPressed: () => _navigateToEditor(context),
              ),
              IconButton(
                icon: const Icon(Icons.share_rounded),
                onPressed: () {},
              ),
            ],
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(MudooTheme.spaceLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    'Titre de la musique',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: context.adaptiveText,
                    ),
                  ),
                  const SizedBox(height: MudooTheme.spaceSm),
                  Text(
                    'Artiste',
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: MudooTheme.accent),
                  ),
                  const SizedBox(height: MudooTheme.spaceLg),

                  // Stats cards
                  _buildStatsSection(context),
                  const SizedBox(height: MudooTheme.spaceLg),

                  // Metadata section
                  _buildMetadataSection(context),
                  const SizedBox(height: MudooTheme.spaceLg),

                  // Actions
                  _buildActionsSection(context, l10n),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            context: context,
            icon: Icons.play_circle_filled_rounded,
            value: '42',
            label: 'Écoutes',
          ),
        ),
        const SizedBox(width: MudooTheme.spaceMd),
        Expanded(
          child: _buildStatCard(
            context: context,
            icon: Icons.calendar_today_rounded,
            value: '15/03/2024',
            label: 'Ajouté le',
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required BuildContext context,
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
      ),
      child: Column(
        children: [
          Icon(icon, color: MudooTheme.accent, size: 28),
          const SizedBox(height: MudooTheme.spaceSm),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: context.adaptiveText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: context.adaptiveMutedText),
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Métadonnées',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: context.adaptiveText,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          _buildMetadataRow(context, 'Titre', 'Titre de la musique'),
          _buildMetadataRow(context, 'Artiste', 'Nom de l\'artiste'),
          _buildMetadataRow(context, 'Album', 'Nom de l\'album'),
          _buildMetadataRow(context, 'Genre', 'Compas'),
          _buildMetadataRow(context, 'Langue', 'Français'),
          _buildMetadataRow(context, 'Durée', '3:45'),
          _buildMetadataRow(context, 'Format', 'MP3'),
          _buildMetadataRow(context, 'Qualité', '320 kbps'),
        ],
      ),
    );
  }

  Widget _buildMetadataRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MudooTheme.spaceSm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.adaptiveMutedText),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: context.adaptiveTextOnSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsSection(BuildContext context, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.favorite_border_rounded),
          label: Text(l10n.favorites),
          style: ElevatedButton.styleFrom(
            backgroundColor: MudooTheme.accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: MudooTheme.spaceMd),
          ),
        ),
        const SizedBox(height: MudooTheme.spaceSm),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _navigateToEditor(context),
            icon: const Icon(Icons.edit_rounded),
            label: Text(AppLocalizations.of(context).editMetadata),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.adaptiveTextOnSurface,
              side: BorderSide(color: context.adaptiveOutline),
              padding: const EdgeInsets.symmetric(vertical: MudooTheme.spaceMd),
            ),
          ),
        ),
      ],
    );
  }

  void _navigateToEditor(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MetadataEditorScreen()),
    );
  }
}
