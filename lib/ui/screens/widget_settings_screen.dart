// cspell:disable
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/widget_settings_service.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import '../widgets/common/music_player_widget.dart';
import '../widgets/common/quick_actions_widget.dart';

// ─────────────────────────────────────────────────────────────────────────────
/// Paramètres du Widget — écran complet de gestion des widgets Mudoo.
/// Affiche des cartes preview interactives pour chaque widget disponible.
// ─────────────────────────────────────────────────────────────────────────────
class WidgetSettingsScreen extends ConsumerStatefulWidget {
  const WidgetSettingsScreen({super.key});

  @override
  ConsumerState<WidgetSettingsScreen> createState() =>
      _WidgetSettingsScreenState();
}

class _WidgetSettingsScreenState extends ConsumerState<WidgetSettingsScreen> {
  /// Etat activé/désactivé par widget ID.
  Map<String, bool> _enabled = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStates();
  }

  Future<void> _loadStates() async {
    final result = await WidgetSettingsService.loadAll();
    if (mounted) {
      setState(() {
        _enabled = result;
        _loading = false;
      });
    }
  }

  Future<void> _toggle(String id) async {
    HapticService().action();
    final next = !(_enabled[id] ?? false);
    setState(() => _enabled[id] = next);
    await WidgetSettingsService.setEnabled(id, value: next);
  }

  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      appBar: _buildAppBar(),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: MudooTheme.accent),
            )
          : _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: context.adaptiveBackground,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_rounded, color: context.adaptiveText),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        'Paramètres du Widget',
        style: TextStyle(
          color: context.adaptiveText,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: context.adaptiveOutline),
      ),
    );
  }

  Widget _buildBody() {
    return ListView(
      padding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceMd,
      ),
      children: [
        // ── Section header ────────────────────────────────────
        const _SectionLabel(
          icon: Icons.widgets_rounded,
          title: 'Widgets disponibles',
          subtitle: 'Ajoutez des widgets Mudoo à votre bureau',
        ),
        const SizedBox(height: MudooTheme.spaceMd),

        // ── 1. Actions Rapides ────────────────────────────────
        _WidgetCard(
          title: 'Actions Rapides',
          description:
              'Accès en un clic au contenu populaire ou souvent écouté de Mudoo sur le bureau.',
          icon: Icons.flash_on_rounded,
          accentColor: const Color(0xFF00D1FF),
          isAdded: _enabled[WidgetSettingsService.idQuickActions] ?? false,
          onToggle: () => _toggle(WidgetSettingsService.idQuickActions),
          preview: const QuickActionsWidget(),
        ),

        const SizedBox(height: MudooTheme.spaceMd),

        // ── 2. Lecteur de Musique (Full) ──────────────────────
        _WidgetCard(
          title: 'Lecteur de Musique',
          description:
              'Contrôle en temps réel sur le bureau de la progression de la lecture et accès rapide aux commandes.',
          icon: Icons.music_note_rounded,
          accentColor: MudooTheme.accent,
          isAdded: _enabled[WidgetSettingsService.idPlayerFull] ?? false,
          onToggle: () => _toggle(WidgetSettingsService.idPlayerFull),
          preview: const MusicPlayerWidget(variant: PlayerWidgetVariant.full),
        ),

        const SizedBox(height: MudooTheme.spaceMd),

        // ── 3. Mini Lecteur ───────────────────────────────────
        _WidgetCard(
          title: 'Mini Lecteur',
          description:
              'Barre compacte avec pochette, titre, artiste et contrôles essentiels — idéale pour économiser l\'espace.',
          icon: Icons.horizontal_rule_rounded,
          accentColor: const Color(0xFF00F5C4),
          isAdded: _enabled[WidgetSettingsService.idPlayerMini] ?? false,
          onToggle: () => _toggle(WidgetSettingsService.idPlayerMini),
          preview: const MusicPlayerWidget(variant: PlayerWidgetVariant.mini),
        ),

        const SizedBox(height: MudooTheme.spaceLg),

        // ── Active widgets section ────────────────────────────
        if (_enabled.values.any((v) => v)) ...[
          const _SectionLabel(
            icon: Icons.check_circle_rounded,
            title: 'Widgets actifs',
            subtitle: 'Aperçu live en temps réel',
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          _buildActiveWidgets(),
          const SizedBox(height: MudooTheme.spaceLg),
        ],
      ],
    );
  }

  Widget _buildActiveWidgets() {
    final List<Widget> active = [];

    if (_enabled[WidgetSettingsService.idQuickActions] == true) {
      active.add(const QuickActionsWidget());
      active.add(const SizedBox(height: MudooTheme.spaceMd));
    }
    if (_enabled[WidgetSettingsService.idPlayerFull] == true) {
      active.add(const MusicPlayerWidget(variant: PlayerWidgetVariant.full));
      active.add(const SizedBox(height: MudooTheme.spaceMd));
    }
    if (_enabled[WidgetSettingsService.idPlayerMini] == true) {
      active.add(const MusicPlayerWidget(variant: PlayerWidgetVariant.mini));
    }

    return Column(mainAxisSize: MainAxisSize.min, children: active);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Carte widget avec preview, titre, description et bouton Ajouter / Ajouté(e).
// ─────────────────────────────────────────────────────────────────────────────
class _WidgetCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;
  final bool isAdded;
  final VoidCallback onToggle;
  final Widget preview;

  const _WidgetCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.isAdded,
    required this.onToggle,
    required this.preview,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MudooTheme.radiusXl),
        color: context.adaptiveSurface,
        border: Border.all(
          color: isAdded
              ? accentColor.withValues(alpha: 0.5)
              : context.adaptiveOutline,
          width: isAdded ? 1.5 : 1,
        ),
        boxShadow: isAdded
            ? [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.12),
                  blurRadius: 24,
                  spreadRadius: 0,
                ),
              ]
            : MudooTheme.shadowSm,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Preview area ─────────────────────────────────────
          Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(MudooTheme.radiusXl),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  accentColor.withValues(alpha: 0.06),
                  context.adaptiveBackground,
                ],
              ),
            ),
            child: Stack(
              children: [
                // ─ Decorative grid lines ─
                Positioned.fill(
                  child: CustomPaint(painter: _GridPainter(accentColor)),
                ),
                // ─ Phone frame silhouette ─
                Center(
                  child: Container(
                    width: 260,
                    margin: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
                      color: context.adaptiveBackground,
                      border: Border.all(
                        color: accentColor.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    padding: const EdgeInsets.all(MudooTheme.spaceSm),
                    clipBehavior: Clip.antiAlias,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(width: 320, child: preview),
                    ),
                  ),
                ),
                // ─ Blur overlay at bottom of preview ─
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 40,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(MudooTheme.radiusXl),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          context.adaptiveSurface.withValues(alpha: 0.9),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Info + button ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(MudooTheme.spaceMd),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon badge
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: 0.12),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(icon, color: accentColor, size: 18),
                ),
                const SizedBox(width: MudooTheme.spaceSm),
                // Title + desc
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: context.adaptiveText,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        description,
                        style: TextStyle(
                          color: context.adaptiveMutedText,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: MudooTheme.spaceSm),
                // Add / Added button
                _AddButton(
                  isAdded: isAdded,
                  accentColor: accentColor,
                  onTap: onToggle,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Bouton Ajouter / Ajouté(e) avec animation.
// ─────────────────────────────────────────────────────────────────────────────
class _AddButton extends StatelessWidget {
  final bool isAdded;
  final Color accentColor;
  final VoidCallback onTap;

  const _AddButton({
    required this.isAdded,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
          color: isAdded ? context.adaptiveSurfaceElevated : accentColor,
          border: Border.all(
            color: isAdded
                ? accentColor.withValues(alpha: 0.4)
                : Colors.transparent,
            width: 1,
          ),
          boxShadow: isAdded
              ? null
              : [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            isAdded ? 'Ajouté(e)' : 'Ajouter',
            key: ValueKey(isAdded),
            style: TextStyle(
              color: isAdded ? accentColor : Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// En-tête de section.
// ─────────────────────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SectionLabel({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: MudooTheme.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
          ),
          child: Icon(icon, color: MudooTheme.accent, size: 16),
        ),
        const SizedBox(width: MudooTheme.spaceSm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: context.adaptiveText,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(color: context.adaptiveMutedText, fontSize: 11),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Peintre de grille décorative pour l'arrière-plan de la preview.
// ─────────────────────────────────────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  final Color color;

  _GridPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.05)
      ..strokeWidth = 1;

    const step = 20.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}
