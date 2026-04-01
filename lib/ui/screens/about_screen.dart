import 'package:flutter/material.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// ABOUT SCREEN — MUDOO
/// ============================================

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _features = [
    (Icons.play_circle_outline_rounded, 'Lecteur audio rapide et performant'),
    (Icons.music_note_rounded, 'Lecture en arrière-plan fluide'),
    (Icons.category_rounded, 'Classement intelligent par genres et langues musicales'),
    (Icons.bar_chart_rounded, 'Statistiques d\'écoute personnelles (titres les plus joués, récents, favoris)'),
    (Icons.edit_rounded, 'Modification des informations musicales (titre, artiste, cover, détails)'),
    (Icons.auto_awesome_rounded, 'Interface moderne et intuitive'),
    (Icons.translate_rounded, 'Expérience bilingue Français / English'),
    (Icons.explore_rounded, 'Navigation simple et organisée'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── AppBar avec dégradé ──
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF3D1FA3),
                      MudooTheme.accent,
                      Color(0xFF0D93D2),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      // Logo
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Icon(
                          Icons.headphones_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Mudoo',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const Text(
                        'Lecteur audio intelligent',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Contenu ──
          SliverPadding(
            padding: const EdgeInsets.all(MudooTheme.spaceMd),
            sliver: SliverList(
              delegate: SliverChildListDelegate([

                // Description principale
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.info_outline_rounded,
                              color: MudooTheme.accent, size: 20),
                          const SizedBox(width: MudooTheme.spaceSm),
                          Text(
                            'À propos',
                            style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: MudooTheme.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      Text(
                        'Mudoo est un lecteur audio intelligent nouvelle génération conçu pour transformer la manière dont vous écoutez et organisez votre musique. Plus qu\'un simple lecteur musical, Mudoo analyse, classe et personnalise automatiquement votre bibliothèque audio pour offrir une expérience d\'écoute moderne, fluide et immersive.',
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurface,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      Text(
                        'Grâce à son moteur intelligent, l\'application scanne les fichiers audio présents sur votre appareil et extrait automatiquement les informations essentielles comme le titre, l\'artiste, l\'album et la couverture. Votre musique est ensuite organisée de manière claire par langue, style musical et préférences d\'écoute.',
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurface,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      Text(
                        'Mudoo s\'adapte à vos habitudes. L\'application suit vos statistiques d\'écoute, identifie vos morceaux favoris, affiche les musiques les plus jouées et conserve votre historique pour vous permettre de retrouver facilement ce que vous aimez écouter.',
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurface,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: MudooTheme.spaceMd),

                // Fonctionnalités
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              color: MudooTheme.accent, size: 20),
                          const SizedBox(width: MudooTheme.spaceSm),
                          Text(
                            'Fonctionnalités principales',
                            style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: MudooTheme.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      ...(_features.map((f) => _FeatureRow(
                            icon: f.$1,
                            label: f.$2,
                            colorScheme: cs,
                            textTheme: tt,
                          ))),
                    ],
                  ),
                ),

                const SizedBox(height: MudooTheme.spaceMd),

                // Slogan final
                Container(
                  padding: const EdgeInsets.all(MudooTheme.spaceLg),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [MudooTheme.accent, Color(0xFF0D93D2)],
                    ),
                    borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.headphones_rounded,
                          color: Colors.white, size: 32),
                      const SizedBox(height: MudooTheme.spaceSm),
                      Text(
                        'Écoutez mieux.\nOrganisez intelligemment.',
                        textAlign: TextAlign.center,
                        style: tt.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: MudooTheme.spaceSm),
                      Text(
                        'Découvrez votre musique autrement avec Mudoo.',
                        textAlign: TextAlign.center,
                        style: tt.bodySmall?.copyWith(
                          color: Colors.white70,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: MudooTheme.spaceLg),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte conteneur adaptative
class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(MudooTheme.spaceLg),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: cs.outline.withValues(alpha: 0.4)),
      ),
      child: child,
    );
  }
}

/// Ligne fonctionnalité avec icône et label
class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final ColorScheme colorScheme;
  final TextTheme textTheme;

  const _FeatureRow({
    required this.icon,
    required this.label,
    required this.colorScheme,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: MudooTheme.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: MudooTheme.accent),
          ),
          const SizedBox(width: MudooTheme.spaceSm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                label,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
