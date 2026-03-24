import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../core/utils.dart';

/// Écran du profil utilisateur
/// Affiche les informations du compte et les préférences
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late AuthService _authService;
  late TabController _tabController;
  
  bool _isLoading = true;
  
  // Form controllers
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);
    
    // Simuler le chargement des données utilisateur
    await Future.delayed(const Duration(milliseconds: 500));
    
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _authService.userStream,
      builder: (context, snapshot) {
        final user = snapshot.data;
        
        if (_isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (user == null) {
          return _buildLoginPrompt();
        }
        
        return Scaffold(
          body: CustomScrollView(
            slivers: [
              // Header with profile info
              _buildProfileHeader(user),
              
              // Tab bar
              _buildTabBar(),
              
              // Tab content
              SliverFillRemaining(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildStatsTab(user),
                    _buildPreferencesTab(user),
                    _buildSettingsTab(user),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Construire l'invite de connexion
  Widget _buildLoginPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_circle,
              color: Colors.white.withValues(alpha: 0.5),
              size: 120,
            ),
            const SizedBox(height: 24),
            const Text(
              'Connectez-vous pour accéder à votre profil',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Sauvegardez vos préférences, accédez à vos playlists partout et profitez d\'une expérience personnalisée.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _showLoginDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C5CE7),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: const Text(
                'Se connecter',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire l'en-tête du profil
  Widget _buildProfileHeader(dynamic user) {
    return SliverAppBar(
      expandedHeight: 200,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF1C1C2E),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: AppUtils.getTimeBasedGradient(),
            ),
          ),
        ),
      ),
      actions: [
        IconButton(
          onPressed: _showEditProfileDialog,
          icon: const Icon(Icons.edit, color: Colors.white),
        ),
        IconButton(
          onPressed: _showSettingsMenu,
          icon: const Icon(Icons.more_vert, color: Colors.white),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                backgroundImage: const AssetImage('assets/images/default_avatar.png'),
                child: user.avatar.isEmpty
                    ? Text(
                        user.username.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      )
                    : null,
              ),
              
              const SizedBox(width: 16),
              
              // User info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      user.username,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (user.isPremium) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF6C5CE7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'PREMIUM',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          'Membre depuis ${_formatDate(user.createdAt)}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Construire la barre d'onglets
  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF2D2D44),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: const Color(0xFF6C5CE7),
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600),
        tabs: const [
          Tab(text: 'Statistiques'),
          Tab(text: 'Préférences'),
          Tab(text: 'Paramètres'),
        ],
      ),
    );
  }

  /// Construire l'onglet des statistiques
  Widget _buildStatsTab(user) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick stats
          _buildQuickStats(),
          
          const SizedBox(height: 24),
          
          // Listening habits
          _buildListeningHabits(),
          
          const SizedBox(height: 24),
          
          // Favorite genres
          _buildFavoriteGenres(user),
          
          const SizedBox(height: 24),
          
          // Favorite artists
          _buildFavoriteArtists(user),
        ],
      ),
    );
  }

  /// Construire les statistiques rapides
  Widget _buildQuickStats() {
    return Card(
      color: const Color(0xFF2D2D44),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vos statistiques',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Chansons écoutées',
                    '1,234',
                    Icons.music_note,
                    Colors.blue,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Temps d\'écoute',
                    '45h 32m',
                    Icons.access_time,
                    Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Playlists',
                    '12',
                    Icons.playlist_play,
                    Colors.purple,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Favoris',
                    '89',
                    Icons.favorite,
                    Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Construire un élément de statistique
  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Construire les habitudes d'écoute
  Widget _buildListeningHabits() {
    return Card(
      color: const Color(0xFF2D2D44),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Habitudes d\'écoute',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Peak hour
            _buildHabitItem(
              'Heure préférée',
              '18h - 20h',
              Icons.access_time,
            ),
            
            const SizedBox(height: 12),
            
            // Peak day
            _buildHabitItem(
              'Jour préféré',
              'Vendredi',
              Icons.calendar_today,
            ),
            
            const SizedBox(height: 12),
            
            // Average session
            _buildHabitItem(
              'Session moyenne',
              '45 minutes',
              Icons.timer,
            ),
          ],
        ),
      ),
    );
  }

  /// Construire un élément d'habitude
  Widget _buildHabitItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF6C5CE7), size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  /// Construire les genres favoris
  Widget _buildFavoriteGenres(user) {
    return Card(
      color: const Color(0xFF2D2D44),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Genres favoris',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: user.favoriteGenres.map((genre) {
                return Chip(
                  label: Text(genre),
                  backgroundColor: AppUtils.getGenreColor(genre).withValues(alpha: 0.2),
                  labelStyle: const TextStyle(color: Colors.white),
                  deleteIcon: const Icon(Icons.close, color: Colors.white70, size: 16),
                  onDeleted: () => _removeFavoriteGenre(genre),
                );
              }).toList(),
            ),
            
            const SizedBox(height: 16),
            
            TextButton(
              onPressed: _addFavoriteGenre,
              child: const Text(
                '+ Ajouter un genre',
                style: TextStyle(color: Color(0xFF6C5CE7)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire les artistes favoris
  Widget _buildFavoriteArtists(user) {
    return Card(
      color: const Color(0xFF2D2D44),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Artistes favoris',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: user.favoriteArtists.map((artist) {
                return Chip(
                  label: Text(artist),
                  backgroundColor: const Color(0xFF6C5CE7).withValues(alpha: 0.2),
                  labelStyle: const TextStyle(color: Colors.white),
                  deleteIcon: const Icon(Icons.close, color: Colors.white70, size: 16),
                  onDeleted: () => _removeFavoriteArtist(artist),
                );
              }).toList(),
            ),
            
            const SizedBox(height: 16),
            
            TextButton(
              onPressed: _addFavoriteArtist,
              child: const Text(
                '+ Ajouter un artiste',
                style: TextStyle(color: Color(0xFF6C5CE7)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire l'onglet des préférences
  Widget _buildPreferencesTab(user) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Audio preferences
          _buildAudioPreferences(user),
          
          const SizedBox(height: 24),
          
          // Display preferences
          _buildDisplayPreferences(user),
          
          const SizedBox(height: 24),
          
          // Notification preferences
          _buildNotificationPreferences(user),
        ],
      ),
    );
  }

  /// Construire les préférences audio
  Widget _buildAudioPreferences(user) {
    return Card(
      color: const Color(0xFF2D2D44),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Audio',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Audio quality
            _buildPreferenceSwitch(
              'Qualité audio élevée',
              user.preferences['audioQuality'] == 'high',
              (value) => _updatePreference('audioQuality', value ? 'high' : 'normal'),
            ),
            
            const SizedBox(height: 12),
            
            // Auto play
            _buildPreferenceSwitch(
              'Lecture automatique',
              user.preferences['autoPlay'] ?? true,
              (value) => _updatePreference('autoPlay', value),
            ),
            
            const SizedBox(height: 12),
            
            // Crossfade
            _buildPreferenceSwitch(
              'Fondu enchaîné',
              user.preferences['crossfade'] ?? false,
              (value) => _updatePreference('crossfade', value),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire les préférences d'affichage
  Widget _buildDisplayPreferences(user) {
    return Card(
      color: const Color(0xFF2D2D44),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Affichage',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Theme
            _buildPreferenceSwitch(
              'Mode sombre',
              user.preferences['theme'] == 'dark',
              (value) => _updatePreference('theme', value ? 'dark' : 'light'),
            ),
            
            const SizedBox(height: 12),
            
            // Show lyrics
            _buildPreferenceSwitch(
              'Afficher les paroles',
              user.preferences['showLyrics'] ?? true,
              (value) => _updatePreference('showLyrics', value),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire les préférences de notification
  Widget _buildNotificationPreferences(user) {
    return Card(
      color: const Color(0xFF2D2D44),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notifications',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Push notifications
            _buildPreferenceSwitch(
              'Notifications push',
              user.preferences['notifications'] ?? true,
              (value) => _updatePreference('notifications', value),
            ),
            
            const SizedBox(height: 12),
            
            // New music
            _buildPreferenceSwitch(
              'Nouvelles musiques',
              user.preferences['newMusicNotifications'] ?? true,
              (value) => _updatePreference('newMusicNotifications', value),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire un interrupteur de préférence
  Widget _buildPreferenceSwitch(String label, bool value, Function(bool) onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: const Color(0xFF6C5CE7),
        ),
      ],
    );
  }

  /// Construire l'onglet des paramètres
  Widget _buildSettingsTab(user) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Account settings
          _buildAccountSettings(user),
          
          const SizedBox(height: 24),
          
          // Privacy settings
          _buildPrivacySettings(user),
          
          const SizedBox(height: 24),
          
          // About
          _buildAboutSection(),
          
          const SizedBox(height: 24),
          
          // Danger zone
          _buildDangerZone(),
        ],
      ),
    );
  }

  /// Construire les paramètres du compte
  Widget _buildAccountSettings(user) {
    return Card(
      color: const Color(0xFF2D2D44),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Compte',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            _buildSettingItem(
              'Modifier le profil',
              Icons.person,
              () => _showEditProfileDialog(),
            ),
            
            _buildSettingItem(
              'Changer le mot de passe',
              Icons.lock,
              () => _showChangePasswordDialog(),
            ),
            
            _buildSettingItem(
              'Premium',
              Icons.star,
              () => _showUpgradeDialog(),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire les paramètres de confidentialité
  Widget _buildPrivacySettings(user) {
    return Card(
      color: const Color(0xFF2D2D44),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Confidentialité',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            _buildSettingItem(
              'Données personnelles',
              Icons.data_usage,
              () => _showPrivacyDialog(),
            ),
            
            _buildSettingItem(
              'Historique d\'écoute',
              Icons.history,
              () => _showHistoryDialog(),
            ),
            
            _buildSettingItem(
              'Téléchargements',
              Icons.download,
              () => _showDownloadsDialog(),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire la section "À propos"
  Widget _buildAboutSection() {
    return Card(
      color: const Color(0xFF2D2D44),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'À propos',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            _buildSettingItem(
              'Version',
              Icons.info,
              () {},
              trailing: '1.0.0',
            ),
            
            _buildSettingItem(
              'Conditions d\'utilisation',
              Icons.description,
              () => _showTermsDialog(),
            ),
            
            _buildSettingItem(
              'Politique de confidentialité',
              Icons.privacy_tip,
              () => _showPrivacyPolicyDialog(),
            ),
            
            _buildSettingItem(
              'Support',
              Icons.help,
              () => _showSupportDialog(),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire la zone dangereuse
  Widget _buildDangerZone() {
    return Card(
      color: const Color(0xFFE74C3C).withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Zone dangereuse',
              style: TextStyle(
                color: Color(0xFFE74C3C),
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            _buildSettingItem(
              'Supprimer le compte',
              Icons.delete_forever,
              () => _showDeleteAccountDialog(),
              color: const Color(0xFFE74C3C),
            ),
            
            _buildSettingItem(
              'Se déconnecter',
              Icons.logout,
              () => _authService.signOut(),
              color: const Color(0xFFE74C3C),
            ),
          ],
        ),
      ),
    );
  }

  /// Construire un élément de paramètre
  Widget _buildSettingItem(
    String title,
    IconData icon,
    VoidCallback onTap, {
    String? trailing,
    Color color = Colors.white,
  }) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(
        title,
        style: TextStyle(color: color),
      ),
      trailing: trailing != null
          ? Text(
              trailing,
              style: const TextStyle(color: Colors.white70),
            )
          : const Icon(Icons.chevron_right, color: Colors.white70),
      onTap: onTap,
    );
  }

  /// Formater une date
  String _formatDate(DateTime date) {
    final months = [
      'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
      'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  /// Mettre à jour une préférence
  void _updatePreference(String key, dynamic value) {
    final user = _authService.currentUser;
    if (user != null) {
      _authService.updatePreferences({key: value});
    }
  }

  /// Ajouter un genre favori
  void _addFavoriteGenre() {
    // Show dialog to add genre
  }

  /// Supprimer un genre favori
  void _removeFavoriteGenre(String genre) {
    _authService.removeFavoriteGenre(genre);
  }

  /// Ajouter un artiste favori
  void _addFavoriteArtist() {
    // Show dialog to add artist
  }

  /// Supprimer un artiste favori
  void _removeFavoriteArtist(String artist) {
    _authService.removeFavoriteArtist(artist);
  }

  /// Afficher le dialogue de connexion
  void _showLoginDialog() {
    showDialog(
      context: context,
      builder: (context) => _buildLoginDialog(),
    );
  }

  /// Construire le dialogue de connexion
  Widget _buildLoginDialog() {
    return AlertDialog(
      backgroundColor: const Color(0xFF2D2D44),
      title: const Text(
        'Connexion',
        style: TextStyle(color: Colors.white),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'Email',
              labelStyle: TextStyle(color: Colors.white70),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white70),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF6C5CE7)),
              ),
            ),
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _usernameController,
            decoration: const InputDecoration(
              labelText: 'Mot de passe',
              labelStyle: TextStyle(color: Colors.white70),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white70),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF6C5CE7)),
              ),
            ),
            obscureText: true,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () async {
            final success = await _authService.signIn(
              email: _emailController.text,
              password: _usernameController.text,
            );
            if (success) {
              Navigator.pop(context);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF6C5CE7),
          ),
          child: const Text('Se connecter'),
        ),
      ],
    );
  }

  /// Afficher les autres dialogues (placeholder)
  void _showEditProfileDialog() {}
  void _showSettingsMenu() {}
  void _showChangePasswordDialog() {}
  void _showUpgradeDialog() {}
  void _showPrivacyDialog() {}
  void _showHistoryDialog() {}
  void _showDownloadsDialog() {}
  void _showTermsDialog() {}
  void _showPrivacyPolicyDialog() {}
  void _showSupportDialog() {}
  void _showDeleteAccountDialog() {}
}
