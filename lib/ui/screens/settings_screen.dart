import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../core/services/haptic_service.dart';
import '../../localization/app_localizations.dart';
import '../../providers/theme_provider.dart';
import '../../ui/theme/app_theme.dart';
import 'about_screen.dart';

/// ============================================
/// SETTINGS SCREEN - MUDOO
/// ============================================
/// Paramètres de l'application
/// Langue, thème, rescan, permissions, about

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _selectedLanguage = 'fr';
  bool _notificationsEnabled = true;
  bool _hapticEnabled = true;
  bool _soundEnabled = true;
  String _appVersion = '1.0.0';

  @override
  void initState() {
    super.initState();
    _loadAppInfo();
    _loadHapticPrefs();
  }

  void _loadHapticPrefs() {
    setState(() {
      _hapticEnabled = HapticService().isHapticEnabled;
      _soundEnabled = HapticService().isSoundEnabled;
    });
  }

  Future<void> _loadAppInfo() async {
    final packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      _appVersion = packageInfo.version;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(MudooTheme.spaceMd),
        children: [
          // Apparence section
          _buildSectionTitle(context, 'Apparence'),
          _buildThemeSelector(),

          // Langue section
          _buildSectionTitle(context, 'Langue'),
          _buildSettingCard(
            child: ListTile(
              leading: const Icon(
                Icons.language_rounded,
                color: MudooTheme.accent,
              ),
              title: const Text('Langue de l\'application'),
              subtitle: Text(
                _selectedLanguage == 'fr' ? 'Français' : 'English',
              ),
              trailing: DropdownButton<String>(
                value: _selectedLanguage,
                dropdownColor: MudooTheme.surface,
                underline: const SizedBox(),
                icon: const Icon(
                  Icons.arrow_drop_down_rounded,
                  color: MudooTheme.onSurface,
                ),
                items: const [
                  DropdownMenuItem(value: 'fr', child: Text('Français')),
                  DropdownMenuItem(value: 'en', child: Text('English')),
                ],
                onChanged: (String? value) {
                  if (value != null) {
                    setState(() {
                      _selectedLanguage = value;
                    });
                  }
                },
              ),
            ),
          ),

          // Interactions section
          _buildSectionTitle(context, 'Interactions'),
          _buildSettingCard(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Vibration / Retour haptique'),
                  subtitle: const Text(
                    'Vibration à chaque appui sur un bouton',
                  ),
                  value: _hapticEnabled,
                  activeThumbColor: MudooTheme.accent,
                  onChanged: (value) {
                    HapticService().feedback(
                      value ? HapticType.medium : HapticType.light,
                    );
                    HapticService().setHapticEnabled(value);
                    setState(() => _hapticEnabled = value);
                  },
                  secondary: const Icon(
                    Icons.vibration_rounded,
                    color: MudooTheme.accent,
                  ),
                ),
                const Divider(height: 1, color: MudooTheme.outline),
                SwitchListTile(
                  title: const Text('Son système'),
                  subtitle: const Text(
                    'Son de clic à chaque interaction (iOS)',
                  ),
                  value: _soundEnabled,
                  activeThumbColor: MudooTheme.accent,
                  onChanged: (value) {
                    HapticService().setSoundEnabled(value);
                    setState(() => _soundEnabled = value);
                  },
                  secondary: const Icon(
                    Icons.volume_up_rounded,
                    color: MudooTheme.accent,
                  ),
                ),
              ],
            ),
          ),

          // Notifications section
          _buildSectionTitle(context, 'Notifications'),
          _buildSettingCard(
            child: SwitchListTile(
              title: const Text('Notifications push'),
              subtitle: const Text(
                'Recevoir des notifications de l\'application',
              ),
              value: _notificationsEnabled,
              activeThumbColor: MudooTheme.accent,
              onChanged: (value) {
                setState(() {
                  _notificationsEnabled = value;
                });
              },
              secondary: const Icon(
                Icons.notifications_rounded,
                color: MudooTheme.accent,
              ),
            ),
          ),

          // Bibliothèque section
          _buildSectionTitle(context, 'Bibliothèque'),
          _buildSettingCard(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.refresh_rounded,
                    color: MudooTheme.accent,
                  ),
                  title: const Text('Rescanner les fichiers audio'),
                  subtitle: const Text(
                    'Mettre à jour la bibliothèque musicale',
                  ),
                  onTap: () => _showRescanDialog(),
                ),
                const Divider(height: 1, color: MudooTheme.outline),
                ListTile(
                  leading: const Icon(
                    Icons.folder_open_rounded,
                    color: MudooTheme.accent,
                  ),
                  title: const Text('Dossiers de musique'),
                  subtitle: const Text('Configurer les dossiers à scanner'),
                  onTap: () {},
                ),
              ],
            ),
          ),

          // À propos section
          _buildSectionTitle(context, 'À propos'),
          _buildSettingCard(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.headphones_rounded,
                    color: MudooTheme.accent,
                  ),
                  title: const Text('À propos de Mudoo'),
                  subtitle: const Text('Découvrez l\'application'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
                const Divider(height: 1, color: MudooTheme.outline),
                ListTile(
                  leading: const Icon(
                    Icons.info_outline_rounded,
                    color: MudooTheme.accent,
                  ),
                  title: const Text('Version de l\'application'),
                  trailing: Text(
                    _appVersion,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: MudooTheme.onSurfaceMuted,
                    ),
                  ),
                ),
                const Divider(height: 1, color: MudooTheme.outline),
                ListTile(
                  leading: const Icon(
                    Icons.description_outlined,
                    color: MudooTheme.accent,
                  ),
                  title: Text(l10n.termsOfUse),
                  onTap: () {},
                ),
                const Divider(height: 1, color: MudooTheme.outline),
                ListTile(
                  leading: const Icon(
                    Icons.privacy_tip_outlined,
                    color: MudooTheme.accent,
                  ),
                  title: Text(l10n.privacyPolicy),
                  onTap: () {},
                ),
              ],
            ),
          ),

          const SizedBox(height: MudooTheme.spaceLg),

          // Déconnexion
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _showLogoutDialog(),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Déconnexion'),
              style: ElevatedButton.styleFrom(
                backgroundColor: MudooTheme.error.withValues(alpha: 0.1),
                foregroundColor: MudooTheme.error,
                padding: const EdgeInsets.symmetric(
                  vertical: MudooTheme.spaceMd,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MudooTheme.spaceSm,
        MudooTheme.spaceLg,
        MudooTheme.spaceSm,
        MudooTheme.spaceSm,
      ),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: MudooTheme.accent,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildThemeSelector() {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final notifier = ref.read(themeModeProvider.notifier);

    return _buildSettingCard(
      child: Column(
        children: [
          // ── Toggle principal ─────────────────────────────
          SwitchListTile(
            secondary: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Icon(
                isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                key: ValueKey(isDark),
                color: MudooTheme.accent,
              ),
            ),
            title: const Text(
              'Thème sombre / Claire',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              isDark ? 'Mode sombre activé' : 'Mode clair activé',
              style: const TextStyle(color: MudooTheme.onSurfaceMuted),
            ),
            value: isDark,
            activeThumbColor: MudooTheme.accent,
            activeTrackColor: MudooTheme.accent.withValues(alpha: 0.3),
            inactiveThumbColor: MudooTheme.onSurfaceMuted,
            inactiveTrackColor: MudooTheme.outline,
            onChanged: (value) {
              HapticService().tap();
              if (value) {
                notifier.setDark();
              } else {
                notifier.setLight();
              }
            },
          ),

          const Divider(height: 1, color: MudooTheme.outline),

          // ── Aperçu visuel des deux thèmes ────────────────
          Padding(
            padding: const EdgeInsets.all(MudooTheme.spaceMd),
            child: Row(
              children: [
                Expanded(
                  child: _ThemeOptionCard(
                    label: 'Sombre',
                    icon: Icons.dark_mode_rounded,
                    selected: isDark,
                    colorScheme: Theme.of(context).colorScheme,
                    previewColors: const [
                      Color(0xFF0B0B0F),
                      Color(0xFF15151C),
                      Color(0xFF6C5CE7),
                    ],
                    onTap: () {
                      HapticService().tap();
                      notifier.setDark();
                    },
                  ),
                ),
                const SizedBox(width: MudooTheme.spaceSm),
                Expanded(
                  child: _ThemeOptionCard(
                    label: 'Claire',
                    icon: Icons.light_mode_rounded,
                    selected: !isDark,
                    colorScheme: Theme.of(context).colorScheme,
                    previewColors: const [
                      Color(0xFFF5F5FA),
                      Color(0xFFFFFFFF),
                      Color(0xFF6C5CE7),
                    ],
                    onTap: () {
                      HapticService().tap();
                      notifier.setLight();
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingCard({required Widget child}) {
    final surfaceColor = Theme.of(context).colorScheme.surface;
    return Container(
      margin: const EdgeInsets.only(bottom: MudooTheme.spaceSm),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.5),
        ),
      ),
      child: child,
    );
  }

  void _showRescanDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rescanner la bibliothèque'),
        content: const Text(
          'Cela va scanner tous les fichiers audio sur votre appareil. Cette opération peut prendre quelques minutes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Lancer le rescan
            },
            child: const Text('Rescanner'),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final ColorScheme colorScheme;
  final List<Color> previewColors;
  final VoidCallback onTap;

  const _ThemeOptionCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.colorScheme,
    required this.previewColors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(MudooTheme.spaceMd),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(
            color: selected ? MudooTheme.accent : colorScheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            // Mini preview
            Row(
              children: previewColors
                  .map((c) => Expanded(child: Container(height: 20, color: c)))
                  .toList(),
            ),
            const SizedBox(height: MudooTheme.spaceSm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected
                      ? MudooTheme.accent
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                    color: selected
                        ? MudooTheme.accent
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (selected) ...[
              const SizedBox(height: 6),
              const Icon(
                Icons.check_circle,
                size: 16,
                color: MudooTheme.accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
