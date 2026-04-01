import 'package:flutter/material.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// STATISTICS SCREEN - MUDOO
/// ============================================
/// Statistiques d'écoute avec graphiques
/// Top 10, récemment joué, analytics

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: MudooTheme.background,
      appBar: AppBar(title: Text(l10n.listeningHabits), centerTitle: true),
      body: CustomScrollView(
        slivers: [
          // Summary cards
          SliverToBoxAdapter(child: _buildSummarySection(context, l10n)),

          // Top 10 section
          SliverToBoxAdapter(
            child: _buildSectionHeader(context, 'Top 10 des plus écoutées'),
          ),
          SliverToBoxAdapter(child: _buildTop10Section(context)),

          // Recently played
          SliverToBoxAdapter(
            child: _buildSectionHeader(context, l10n.recentlyPlayed),
          ),
          SliverToBoxAdapter(child: _buildRecentlyPlayedSection(context)),
        ],
      ),
    );
  }

  Widget _buildSummarySection(BuildContext context, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context: context,
                  icon: Icons.headphones_rounded,
                  value: '156',
                  label: l10n.totalTime,
                  color: MudooTheme.accent,
                ),
              ),
              const SizedBox(width: MudooTheme.spaceMd),
              Expanded(
                child: _buildStatCard(
                  context: context,
                  icon: Icons.music_note_rounded,
                  value: '1,247',
                  label: l10n.songsPlayed,
                  color: MudooTheme.secondaryAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context: context,
                  icon: Icons.favorite_rounded,
                  value: '89',
                  label: l10n.favoriteSongs,
                  color: MudooTheme.tertiaryAccent,
                ),
              ),
              const SizedBox(width: MudooTheme.spaceMd),
              Expanded(
                child: _buildStatCard(
                  context: context,
                  icon: Icons.calendar_today_rounded,
                  value: '32',
                  label: 'Jours d\'écoute',
                  color: MudooTheme.warning,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required BuildContext context,
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: MudooTheme.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(MudooTheme.spaceSm),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: MudooTheme.spaceSm),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: MudooTheme.onBackground,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: MudooTheme.onSurfaceMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        MudooTheme.spaceLg,
        MudooTheme.spaceMd,
        MudooTheme.spaceMd,
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: MudooTheme.onBackground,
        ),
      ),
    );
  }

  Widget _buildTop10Section(BuildContext context) {
    final topSongs = [
      {
        'rank': 1,
        'title': 'Nouveau Départ',
        'artist': 'Zenglen',
        'plays': '234',
      },
      {
        'rank': 2,
        'title': 'Lanmou San Fin',
        'artist': "Kassav'",
        'plays': '198',
      },
      {
        'rank': 3,
        'title': 'Merci Jésus',
        'artist': 'Sandra Mbuyi',
        'plays': '156',
      },
      {
        'rank': 4,
        'title': 'Pou\'w ka konprann',
        'artist': 'Michel Martelly',
        'plays': '142',
      },
      {'rank': 5, 'title': 'Loyal', 'artist': 'Chris Brown', 'plays': '128'},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
      child: Container(
        decoration: BoxDecoration(
          color: MudooTheme.surface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        ),
        child: Column(
          children: topSongs.map((song) {
            return _buildTopSongItem(
              context,
              rank: song['rank'] as int,
              title: song['title'] as String,
              artist: song['artist'] as String,
              plays: song['plays'] as String,
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTopSongItem(
    BuildContext context, {
    required int rank,
    required String title,
    required String artist,
    required String plays,
  }) {
    Color rankColor;
    if (rank == 1) {
      rankColor = Colors.amber;
    } else if (rank == 2) {
      rankColor = Colors.grey.shade400;
    } else if (rank == 3) {
      rankColor = Colors.brown.shade400;
    } else {
      rankColor = MudooTheme.onSurfaceMuted;
    }

    return ListTile(
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: rank <= 3
              ? rankColor.withValues(alpha: 0.2)
              : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            '$rank',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: rank <= 3 ? rankColor : MudooTheme.onSurfaceMuted,
            ),
          ),
        ),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: MudooTheme.onBackground,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        artist,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: MudooTheme.onSurfaceMuted),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.play_arrow_rounded,
            size: 16,
            color: MudooTheme.accent,
          ),
          const SizedBox(width: 4),
          Text(
            plays,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: MudooTheme.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentlyPlayedSection(BuildContext context) {
    final recentSongs = [
      {'title': 'Ti Mamou', 'artist': 'Tabou Combo', 'time': 'Il y a 10 min'},
      {'title': 'Essence', 'artist': 'Wizkid', 'time': 'Il y a 2h'},
      {'title': 'Turn Down for What', 'artist': 'DJ Snake', 'time': 'Hier'},
      {'title': 'Chokola', 'artist': 'Carimi', 'time': 'Hier'},
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
      child: Container(
        decoration: BoxDecoration(
          color: MudooTheme.surface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        ),
        child: Column(
          children: recentSongs.map((song) {
            return ListTile(
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: MudooTheme.accentGradient,
                  borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                ),
                child: const Icon(
                  Icons.music_note_rounded,
                  color: MudooTheme.onBackground,
                ),
              ),
              title: Text(
                song['title'] as String,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: MudooTheme.onBackground),
              ),
              subtitle: Text(
                song['artist'] as String,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: MudooTheme.onSurfaceMuted,
                ),
              ),
              trailing: Text(
                song['time'] as String,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: MudooTheme.onSurfaceMuted,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
