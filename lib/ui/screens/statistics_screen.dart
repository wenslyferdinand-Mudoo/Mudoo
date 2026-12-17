import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/play_history_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_track.dart';
import '../../providers/library_provider.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';

/// ============================================
/// STATISTICS SCREEN - MUDOO
/// ============================================
/// Statistiques d'écoute avec données réelles
/// Top 10, récemment joué, analytics

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final libState = ref.watch(libraryProvider);

    final svc = PlayHistoryService();
    final byId = {for (final t in libState.tracks) t.id: t};

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      appBar: AppBar(title: Text(l10n.listeningHabits), centerTitle: true),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _buildSummarySection(context, l10n, svc, byId),
          ),
          SliverToBoxAdapter(
            child: _buildSectionHeader(context, l10n.top10MostPlayed),
          ),
          SliverToBoxAdapter(child: _buildTop10Section(context, svc, byId)),
          SliverToBoxAdapter(
            child: _buildSectionHeader(context, l10n.recentlyPlayed),
          ),
          SliverToBoxAdapter(
            child: _buildRecentlyPlayedSection(context, svc, byId),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _buildSummarySection(
    BuildContext context,
    AppLocalizations l10n,
    PlayHistoryService svc,
    Map<String, AudioTrack> byId,
  ) {
    final totalPlays = svc.totalPlayCount;
    final favCount = svc.favoriteTrackIds.length;
    final uniquePlayed = svc.uniqueTracksPlayed;
    final days = svc.recentTrackIds.isNotEmpty ? uniquePlayed.clamp(1, 365) : 0;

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
                  value: '$uniquePlayed',
                  label: l10n.totalTime,
                  color: MudooTheme.accent,
                ),
              ),
              const SizedBox(width: MudooTheme.spaceMd),
              Expanded(
                child: _buildStatCard(
                  context: context,
                  icon: Icons.music_note_rounded,
                  value: '$totalPlays',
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
                  value: '$favCount',
                  label: l10n.favoriteSongs,
                  color: MudooTheme.tertiaryAccent,
                ),
              ),
              const SizedBox(width: MudooTheme.spaceMd),
              Expanded(
                child: _buildStatCard(
                  context: context,
                  icon: Icons.calendar_today_rounded,
                  value: '$days',
                  label: l10n.listeningDays,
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
        color: context.adaptiveSurface,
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
          color: context.adaptiveText,
        ),
      ),
    );
  }

  Widget _buildTop10Section(
    BuildContext context,
    PlayHistoryService svc,
    Map<String, AudioTrack> byId,
  ) {
    final mostPlayed = svc.getMostPlayed(limit: 10);
    if (mostPlayed.isEmpty) {
      return _buildEmptyState(context, 'Aucune écoute enregistrée');
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
      child: Container(
        decoration: BoxDecoration(
          color: context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        ),
        child: Column(
          children: mostPlayed.asMap().entries.map((e) {
            final rank = e.key + 1;
            final stats = e.value;
            final track = byId[stats.trackId];
            return _buildTopSongItem(
              context,
              rank: rank,
              title: track?.displayTitle ?? stats.trackId,
              artist: track?.artist ?? '',
              plays: '${stats.playCount}',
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
      rankColor = context.adaptiveMutedText;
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
              color: rank <= 3 ? rankColor : context.adaptiveMutedText,
            ),
          ),
        ),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: context.adaptiveText,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        artist,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: context.adaptiveMutedText),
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

  Widget _buildRecentlyPlayedSection(
    BuildContext context,
    PlayHistoryService svc,
    Map<String, AudioTrack> byId,
  ) {
    final recentIds = svc.recentTrackIds.take(10).toList();
    if (recentIds.isEmpty) {
      return _buildEmptyState(context, 'Aucun historique disponible');
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MudooTheme.spaceMd),
      child: Container(
        decoration: BoxDecoration(
          color: context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        ),
        child: Column(
          children: recentIds.map((id) {
            final track = byId[id];
            final stats = svc.getStats(id);
            final timeAgo = _formatTimeAgo(stats?.lastPlayed);
            return ListTile(
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: MudooTheme.accentGradient,
                  borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                ),
                child: Icon(
                  Icons.music_note_rounded,
                  color: context.adaptiveText,
                ),
              ),
              title: Text(
                track?.displayTitle ?? id,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: context.adaptiveText),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                track?.artist ?? '',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveMutedText,
                ),
              ),
              trailing: Text(
                timeAgo,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.adaptiveMutedText,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String msg) {
    return Padding(
      padding: const EdgeInsets.all(MudooTheme.spaceLg),
      child: Center(
        child: Text(
          msg,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: context.adaptiveMutedText),
        ),
      ),
    );
  }

  String _formatTimeAgo(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    if (diff.inDays == 1) return 'Hier';
    return 'Il y a ${diff.inDays} jours';
  }
}
