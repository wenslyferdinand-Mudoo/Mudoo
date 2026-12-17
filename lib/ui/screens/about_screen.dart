// cspell:disable
import 'package:flutter/material.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// ABOUT SCREEN — MUDOO
/// ============================================

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  List<(IconData, String)> _features(AppLocalizations l10n) => [
    (Icons.play_circle_outline_rounded, l10n.featurePlayer),
    (Icons.music_note_rounded, l10n.featureBackground),
    (Icons.category_rounded, l10n.featureClassification),
    (Icons.bar_chart_rounded, l10n.featureStats),
    (Icons.edit_rounded, l10n.featureEdit),
    (Icons.auto_awesome_rounded, l10n.featureModernUI),
    (Icons.translate_rounded, l10n.featureMultiLanguage),
    (Icons.explore_rounded, l10n.featureNavigation),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
                          borderRadius: BorderRadius.circular(
                            MudooTheme.radiusLg,
                          ),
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
                      Text(
                        l10n.smartAudioPlayer,
                        style: const TextStyle(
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
                          const Icon(
                            Icons.info_outline_rounded,
                            color: MudooTheme.accent,
                            size: 20,
                          ),
                          const SizedBox(width: MudooTheme.spaceSm),
                          Text(
                            l10n.about,
                            style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: MudooTheme.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      Text(
                        l10n.aboutDesc1,
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurface,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      Text(
                        l10n.aboutDesc2,
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurface,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      Text(
                        l10n.aboutDesc3,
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
                          const Icon(
                            Icons.star_rounded,
                            color: MudooTheme.accent,
                            size: 20,
                          ),
                          const SizedBox(width: MudooTheme.spaceSm),
                          Text(
                            l10n.keyFeatures,
                            style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: MudooTheme.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: MudooTheme.spaceMd),
                      ...(_features(l10n).map(
                        (f) => _FeatureRow(
                          icon: f.$1,
                          label: f.$2,
                          colorScheme: cs,
                          textTheme: tt,
                        ),
                      )),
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
                      const Icon(
                        Icons.headphones_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(height: MudooTheme.spaceSm),
                      Text(
                        l10n.appSlogan,
                        textAlign: TextAlign.center,
                        style: tt.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: MudooTheme.spaceSm),
                      Text(
                        l10n.appSloganSub,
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
