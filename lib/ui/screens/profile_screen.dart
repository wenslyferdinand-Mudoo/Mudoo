import 'package:flutter/material.dart';
import '../../localization/app_localizations.dart';
import '../theme/app_theme.dart';
import '../widgets/common/section_header_widget.dart';

/// ============================================
/// PROFILE SCREEN - MUDOO
/// ============================================
/// Profil utilisateur avec statistiques,
/// historique et paramètres

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isDarkTheme = true;
  String _selectedLanguage = 'Français';
  bool _notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: MudooTheme.background,
      body: CustomScrollView(
        slivers: [
          // Header avec profil
          _buildProfileHeader(context),

          // Stats principales
          _buildMainStats(context),

          // Onglets
          _buildTabBar(context),

          // Contenu
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildStatsTab(context),
                _buildHistoryTab(context),
                _buildSettingsTab(context, l10n),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // HEADER PROFIL
  // ==========================================

  Widget _buildProfileHeader(BuildContext context) {
    return SliverAppBar(
      backgroundColor: MudooTheme.background,
      expandedHeight: 280,
      floating: false,
      pinned: true,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                MudooTheme.accent.withOpacity(0.2),
                MudooTheme.background,
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Avatar
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: MudooTheme.accentGradient,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: MudooTheme.onBackground.withOpacity(0.3),
                      width: 3,
                    ),
                    boxShadow: MudooTheme.glowAccent,
                  ),
                  child: Center(
                    child: Text(
                      'WF',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: MudooTheme.onBackground,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Nom
                Text(
                  'Wensly Ferdinand',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: MudooTheme.onBackground,
                  ),
                ),
                const SizedBox(height: 8),
                // Membre depuis
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: MudooTheme.surface,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_rounded,
                        size: 14,
                        color: MudooTheme.tertiaryAccent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Membre depuis 2024',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: MudooTheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
          onPressed: () => _editProfile(),
        ),
      ],
    );
  }

  // ==========================================
  // STATS PRINCIPALES
  // ==========================================

  Widget _buildMainStats(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: MudooTheme.surface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(
            color: MudooTheme.outline,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildMainStat(
              context: context,
              value: '156',
              label: 'Heures',
              icon: Icons.headphones_rounded,
              color: MudooTheme.accent,
            ),
            _buildMainStat(
              context: context,
              value: '2.4K',
              label: 'Morceaux',
              icon: Icons.music_note_rounded,
              color: MudooTheme.secondaryAccent,
            ),
            _buildMainStat(
              context: context,
              value: '12',
              label: 'Badges',
              icon: Icons.emoji_events_rounded,
              color: MudooTheme.tertiaryAccent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainStat({
    required BuildContext context,
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          ),
          child: Icon(
            icon,
            color: color,
            size: 24,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          value,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
            fontSize: 28,
            color: MudooTheme.onBackground,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: MudooTheme.onSurfaceMuted,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // TAB BAR
  // ==========================================

  Widget _buildTabBar(BuildContext context) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _ProfileTabBarDelegate(
        TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            gradient: MudooTheme.accentGradient,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: Theme.of(context).textTheme.labelLarge,
          labelColor: MudooTheme.onBackground,
          unselectedLabelColor: MudooTheme.onSurfaceMuted,
          tabs: const [
            Tab(text: 'Statistiques'),
            Tab(text: 'Historique'),
            Tab(text: 'Paramètres'),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // STATS TAB
  // ==========================================

  Widget _buildStatsTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top genres
          _buildTopGenres(context),
          const SizedBox(height: 24),

          // Badges
          _buildBadgesSection(context),
        ],
      ),
    );
  }

  Widget _buildTopGenres(BuildContext context) {
    final genres = [
      {'name': 'Compas', 'percent': 45, 'color': MudooTheme.accent},
      {'name': 'Zouk', 'percent': 25, 'color': MudooTheme.secondaryAccent},
      {'name': 'Gospel', 'percent': 15, 'color': MudooTheme.tertiaryAccent},
      {'name': 'R&B', 'percent': 10, 'color': MudooTheme.error},
      {'name': 'Autres', 'percent': 5, 'color': MudooTheme.onSurfaceMuted},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Genres préférés',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: MudooTheme.onBackground,
          ),
        ),
        const SizedBox(height: 16),
        ...genres.map((genre) {
          return _buildGenreBar(
            context: context,
            name: genre['name'] as String,
            percent: genre['percent'] as int,
            color: genre['color'] as Color,
          );
        }),
      ],
    );
  }

  Widget _buildGenreBar({
    required BuildContext context,
    required String name,
    required int percent,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                name,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: MudooTheme.onSurface,
                ),
              ),
              Text(
                '$percent%',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: MudooTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(3),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 800),
                  width: (percent / 100) * 320,
                  height: 6,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgesSection(BuildContext context) {
    final badges = [
      {
        'name': 'Auditeur fidèle',
        'icon': Icons.headphones_rounded,
        'color': MudooTheme.accent,
        'description': '100h d\'écoute',
      },
      {
        'name': 'Explorateur',
        'icon': Icons.explore_rounded,
        'color': MudooTheme.secondaryAccent,
        'description': '50 artistes découverts',
      },
      {
        'name': 'Collectionneur',
        'icon': Icons.library_music_rounded,
        'color': MudooTheme.tertiaryAccent,
        'description': '1000 morceaux',
      },
      {
        'name': 'Fan inconditionnel',
        'icon': Icons.favorite_rounded,
        'color': MudooTheme.error,
        'description': '100 favoris',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Badges obtenus',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: MudooTheme.onBackground,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: badges.map((badge) {
            return _buildBadgeCard(
              context: context,
              name: badge['name'] as String,
              icon: badge['icon'] as IconData,
              color: badge['color'] as Color,
              description: badge['description'] as String,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBadgeCard({
    required BuildContext context,
    required String name,
    required IconData icon,
    required Color color,
    required String description,
  }) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MudooTheme.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(
          color: color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: MudooTheme.onBackground,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: MudooTheme.onSurfaceMuted,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // HISTORY TAB
  // ==========================================

  Widget _buildHistoryTab(BuildContext context) {
    final history = _getMockHistory();

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: history.length,
      itemBuilder: (context, index) {
        final item = history[index];
        return _buildHistoryItem(
          context: context,
          song: item['song']!,
          artist: item['artist']!,
          time: item['time']!,
          isFirst: index == 0,
        );
      },
    );
  }

  Widget _buildHistoryItem({
    required BuildContext context,
    required String song,
    required String artist,
    required String time,
    bool isFirst = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isFirst
            ? MudooTheme.accent.withOpacity(0.1)
            : MudooTheme.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(
          color: isFirst
              ? MudooTheme.accent.withOpacity(0.3)
              : MudooTheme.outline,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Cover placeholder
          Container(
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
          const SizedBox(width: 16),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: MudooTheme.onBackground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  artist,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: MudooTheme.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
          // Time
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: MudooTheme.surfaceVariant,
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
            ),
            child: Text(
              time,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: MudooTheme.onSurfaceMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SETTINGS TAB
  // ==========================================

  Widget _buildSettingsTab(BuildContext context, AppLocalizations l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Apparence
          _buildSettingsSection(
            context: context,
            title: 'Apparence',
            items: [
              _buildToggleSetting(
                context: context,
                icon: Icons.dark_mode_rounded,
                title: 'Thème sombre',
                value: _isDarkTheme,
                onChanged: (value) {
                  setState(() {
                    _isDarkTheme = value;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Langue
          _buildSettingsSection(
            context: context,
            title: 'Langue',
            items: [
              _buildDropdownSetting(
                context: context,
                icon: Icons.language_rounded,
                title: 'Langue de l\'application',
                value: _selectedLanguage,
                options: const ['Français', 'English', 'Español'],
                onChanged: (value) {
                  setState(() {
                    _selectedLanguage = value!;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Notifications
          _buildSettingsSection(
            context: context,
            title: 'Notifications',
            items: [
              _buildToggleSetting(
                context: context,
                icon: Icons.notifications_rounded,
                title: 'Notifications push',
                value: _notificationsEnabled,
                onChanged: (value) {
                  setState(() {
                    _notificationsEnabled = value;
                  });
                },
              ),
              _buildNavigationSetting(
                context: context,
                icon: Icons.volume_up_rounded,
                title: 'Volume et audio',
                onTap: () => _openAudioSettings(),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Compte
          _buildSettingsSection(
            context: context,
            title: 'Compte',
            items: [
              _buildNavigationSetting(
                context: context,
                icon: Icons.person_outline_rounded,
                title: 'Informations personnelles',
                onTap: () => _editProfile(),
              ),
              _buildNavigationSetting(
                context: context,
                icon: Icons.lock_outline_rounded,
                title: 'Confidentialité et sécurité',
                onTap: () => _openPrivacySettings(),
              ),
              _buildNavigationSetting(
                context: context,
                icon: Icons.logout_rounded,
                title: 'Déconnexion',
                color: MudooTheme.error,
                onTap: () => _logout(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSection({
    required BuildContext context,
    required String title,
    required List<Widget> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: MudooTheme.onBackground,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: MudooTheme.surface,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          ),
          child: Column(
            children: items,
          ),
        ),
      ],
    );
  }

  Widget _buildToggleSetting({
    required BuildContext context,
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: MudooTheme.accent.withOpacity(0.15),
          borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
        ),
        child: Icon(
          icon,
          color: MudooTheme.accent,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: MudooTheme.onBackground,
        ),
      ),
      trailing: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeColor: MudooTheme.accent,
        activeTrackColor: MudooTheme.accent.withOpacity(0.3),
      ),
    );
  }

  Widget _buildDropdownSetting({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: MudooTheme.tertiaryAccent.withOpacity(0.15),
          borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
        ),
        child: Icon(
          icon,
          color: MudooTheme.tertiaryAccent,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: MudooTheme.onBackground,
        ),
      ),
      trailing: DropdownButton<String>(
        value: value,
        dropdownColor: MudooTheme.surfaceElevated,
        underline: const SizedBox(),
        icon: Icon(
          Icons.arrow_drop_down_rounded,
          color: MudooTheme.onSurface,
        ),
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: MudooTheme.accent,
        ),
        items: options.map((String option) {
          return DropdownMenuItem<String>(
            value: option,
            child: Text(option),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildNavigationSetting({
    required BuildContext context,
    required IconData icon,
    required String title,
    Color? color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (color ?? MudooTheme.secondaryAccent).withOpacity(0.15),
          borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
        ),
        child: Icon(
          icon,
          color: color ?? MudooTheme.secondaryAccent,
          size: 20,
        ),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: color ?? MudooTheme.onBackground,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        color: MudooTheme.onSurfaceMuted,
        size: 16,
      ),
      onTap: onTap,
    );
  }

  // ==========================================
  // MOCK DATA
  // ==========================================

  List<Map<String, String>> _getMockHistory() {
    return [
      {'song': 'Nouveau Départ', 'artist': 'Zenglen', 'time': 'Il y a 10 min'},
      {'song': 'Lanmou San Fin', 'artist': "Kassav'", 'time': 'Il y a 2h'},
      {'song': 'Merci Jésus', 'artist': 'Sandra Mbuyi', 'time': 'Il y a 5h'},
      {'song': 'Pou\'w ka konprann', 'artist': 'Michel Martelly', 'time': 'Hier'},
      {'song': 'Loyal', 'artist': 'Chris Brown', 'time': 'Hier'},
      {'song': 'Ti Mamou', 'artist': 'Tabou Combo', 'time': 'Il y a 2 jours'},
    ];
  }

  // ==========================================
  // ACTIONS
  // ==========================================

  void _editProfile() {
    debugPrint('Editing profile...');
  }

  void _openAudioSettings() {
    debugPrint('Opening audio settings...');
  }

  void _openPrivacySettings() {
    debugPrint('Opening privacy settings...');
  }

  void _logout() {
    debugPrint('Logging out...');
  }
}

// ==========================================
// TAB BAR DELEGATE
// ==========================================

class _ProfileTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _ProfileTabBarDelegate(this.tabBar);

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: MudooTheme.background,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: tabBar,
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height + 16;

  @override
  double get minExtent => tabBar.preferredSize.height + 16;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return false;
  }
}
