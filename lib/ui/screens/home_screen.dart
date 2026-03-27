import 'package:flutter/material.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// HOME SCREEN - MUDOO
/// ============================================
/// Dashboard intelligent avec musiques récentes,
/// plus écoutées, favoris et genres

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: MudooTheme.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(child: _buildHeader(l10n)),

            // Contenu
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(MudooTheme.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Message de bienvenue
                    _buildWelcomeSection(l10n),
                    const SizedBox(height: MudooTheme.spaceLg),

                    // Section récentes
                    _buildSectionTitle(l10n.recentlyPlayed),
                    const SizedBox(height: MudooTheme.spaceMd),
                    _buildRecentPlaceholder(),
                    const SizedBox(height: MudooTheme.spaceLg),

                    // Section favoris
                    _buildSectionTitle(l10n.favorites),
                    const SizedBox(height: MudooTheme.spaceMd),
                    _buildFavoritesPlaceholder(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations? l10n) {
    return Padding(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Logo
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: MudooTheme.accentGradient,
                  borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: MudooTheme.onBackground,
                ),
              ),
              const SizedBox(width: MudooTheme.spaceSm),
              Text(
                'Mudoo',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: MudooTheme.onBackground,
                ),
              ),
            ],
          ),

          // Actions
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.search_rounded),
                color: MudooTheme.onSurface,
                onPressed: () {},
              ),
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                color: MudooTheme.onSurface,
                onPressed: () {},
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeSection(AppLocalizations? l10n) {
    return Container(
      padding: const EdgeInsets.all(MudooTheme.spaceLg),
      decoration: BoxDecoration(
        gradient: MudooTheme.accentGradient,
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n!.welcomeMessage,
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
              color: MudooTheme.onBackground,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceSm),
          Text(
            'Votre lecteur audio intelligent et privé',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: MudooTheme.onBackground.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge!.copyWith(
        fontWeight: FontWeight.bold,
        color: MudooTheme.onBackground,
      ),
    );
  }

  Widget _buildRecentPlaceholder() {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: MudooTheme.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.music_note_rounded,
              size: 48,
              color: MudooTheme.onSurfaceMuted,
            ),
            const SizedBox(height: MudooTheme.spaceSm),
            Text(
              'Aucune musique récente',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: MudooTheme.onSurfaceMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoritesPlaceholder() {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: MudooTheme.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.favorite_outline_rounded,
              size: 48,
              color: MudooTheme.onSurfaceMuted,
            ),
            const SizedBox(height: MudooTheme.spaceSm),
            Text(
              'Aucun favori',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: MudooTheme.onSurfaceMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
