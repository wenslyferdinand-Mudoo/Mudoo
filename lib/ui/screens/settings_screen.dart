import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// SETTINGS SCREEN - MUDOO
/// ============================================
/// Paramètres de l'application
/// Langue, thème, rescan, permissions, about

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedLanguage = 'fr';
  bool _isDarkTheme = true;
  bool _notificationsEnabled = true;
  String _appVersion = '1.0.0';

  @override
  void initState() {
    super.initState();
    _loadAppInfo();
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
      backgroundColor: MudooTheme.background,
      appBar: AppBar(
        title: Text(l10n.settings),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(MudooTheme.spaceMd),
        children: [
          // Apparence section
          _buildSectionTitle(context, 'Apparence'),
          _buildSettingCard(
            child: SwitchListTile(
              title: const Text('Thème sombre'),
              subtitle: const Text('Utiliser le thème sombre par défaut'),
              value: _isDarkTheme,
              activeColor: MudooTheme.accent,
              onChanged: (value) {
                setState(() {
                  _isDarkTheme = value;
                });
              },
              secondary: const Icon(
                Icons.dark_mode_rounded,
                color: MudooTheme.accent,
              ),
            ),
          ),

          // Langue section
          _buildSectionTitle(context, 'Langue'),
          _buildSettingCard(
            child: ListTile(
              leading: const Icon(
                Icons.language_rounded,
                color: MudooTheme.accent,
              ),
              title: const Text('Langue de l\'application'),
              subtitle: Text(_selectedLanguage == 'fr' ? 'Français' : 'English'),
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

          // Notifications section
          _buildSectionTitle(context, 'Notifications'),
          _buildSettingCard(
            child: SwitchListTile(
              title: const Text('Notifications push'),
              subtitle: const Text('Recevoir des notifications de l\'application'),
              value: _notificationsEnabled,
              activeColor: MudooTheme.accent,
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
                  subtitle: const Text('Mettre à jour la bibliothèque musicale'),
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
                backgroundColor: MudooTheme.error.withOpacity(0.1),
                foregroundColor: MudooTheme.error,
                padding: const EdgeInsets.symmetric(vertical: MudooTheme.spaceMd),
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

  Widget _buildSettingCard({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: MudooTheme.spaceSm),
      decoration: BoxDecoration(
        color: MudooTheme.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
      ),
      child: child,
    );
  }

  void _showRescanDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: MudooTheme.surface,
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
        backgroundColor: MudooTheme.surface,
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
              // Effectuer la déconnexion
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.error,
              foregroundColor: MudooTheme.onBackground,
            ),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );
  }
}
