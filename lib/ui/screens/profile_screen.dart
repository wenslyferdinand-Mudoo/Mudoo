// cspell:disable
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/play_history_service.dart';
import '../../localization/app_localizations.dart';
import '../../providers/profile_provider.dart';
import '../../services/achievement_service.dart';
import '../../services/user_profile_service.dart';
import '../../models/user_model.dart';
import '../../services/audio_library_manager.dart';
import '../../providers/locale_provider.dart';
import '../../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../theme/theme_extensions.dart';
import 'equalizer_tab.dart';
import 'settings_screen.dart';

/// ============================================
/// PROFILE SCREEN - MUDOO  (Semi-Futuristic v2)
/// ============================================

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with TickerProviderStateMixin {
  // ── Tabs ──────────────────────────────────
  late TabController _tabController;

  // ── Animations ────────────────────────────
  late AnimationController _glowCtrl;
  late AnimationController _counterCtrl;
  late AnimationController _barCtrl;
  late Animation<double> _glowAnim;
  late Animation<double> _counterAnim;
  late Animation<double> _barAnim;

  // ── Profile data ──────────────────────────
  String _userName = 'Prénom Nom';
  String _userInitials = 'PN';
  String _userBio = 'Passionné de musique Compas & Gospel';
  final String _memberSince = '2026';
  File? _avatarFile;

  // ── Real stats via provider (reactive) ────
  ProfileStatsData _stats = const ProfileStatsData();

  // ── Weekly activity (reactive from DashboardService) ──
  List<double> get _weeklyActivity => _stats.weeklyActivityLast7Days;

  // ── History from service ──────────────────
  List<AudioTrackHistory> _recentHistory = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);

    _glowCtrl = AnimationController(
      duration: const Duration(milliseconds: 2400),
      vsync: this,
    )..repeat(reverse: true);
    _glowAnim = Tween<double>(
      begin: 0.6,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));

    _counterCtrl = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    );
    _counterAnim = CurvedAnimation(parent: _counterCtrl, curve: Curves.easeOut);

    _barCtrl = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _barAnim = CurvedAnimation(parent: _barCtrl, curve: Curves.easeOut);

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _counterCtrl.forward();
        _barCtrl.forward();
      }
    });

    _loadProfile();
    _loadHistory();
  }

  void _loadProfile() {
    final profile = UserProfileService.instance.profile;
    if (profile != null) {
      setState(() {
        _userName = profile.displayName;
        _userInitials = _initialsFromName(_userName);
        if (profile.avatarPath != null) {
          _avatarFile = File(profile.avatarPath!);
        }
      });
    }
  }

  String _initialsFromName(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return 'MU';
  }

  void _loadHistory() {
    final svc = PlayHistoryService();
    final ids = svc.recentTrackIds;
    if (ids.isEmpty) return;
    // Build lookup map from library
    final trackMap = {for (final t in AudioLibraryManager().library) t.id: t};
    setState(() {
      _recentHistory = ids.take(30).map((id) {
        final stats = svc.getStats(id);
        final track = trackMap[id];
        return AudioTrackHistory(
          title: track?.title ?? id,
          artist: track?.artist ?? '',
          timeAgo: _formatTimeAgo(stats?.lastPlayed),
        );
      }).toList();
    });
  }

  String _formatTimeAgo(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    if (diff.inDays == 1) return 'Hier';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays} jours';
    return 'Il y a ${(diff.inDays / 7).floor()} semaine(s)';
  }

  @override
  void dispose() {
    _tabController.dispose();
    _glowCtrl.dispose();
    _counterCtrl.dispose();
    _barCtrl.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    ref.watch(localeProvider);
    // Watch reactive stats from provider
    _stats = ref.watch(profileStatsProvider);

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildProfileHeader(context, l10n, isDark),
          _buildStatsBanner(context, l10n),
          _buildTabBar(context, l10n),
          SliverFillRemaining(
            child: TabBarView(
              controller: _tabController,
              physics: const BouncingScrollPhysics(),
              children: [
                _buildStatsTab(context, l10n),
                _buildHistoryTab(context, l10n),
                _buildAchievementsTab(context, l10n),
                const EqualizerTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // HEADER — immersive, glassmorphism, glow avatar
  // ══════════════════════════════════════════

  Widget _buildProfileHeader(
    BuildContext context,
    AppLocalizations l10n,
    bool isDark,
  ) {
    return SliverAppBar(
      backgroundColor: Colors.transparent,
      expandedHeight: 300,
      floating: false,
      pinned: true,
      elevation: 0,
      // Removed back button that was causing navigation bugs
      // Use system back gesture/button instead
      actions: [
        _glassButton(icon: Icons.edit_rounded, onTap: _editProfile),
        const SizedBox(width: 8),
        _glassButton(
          icon: Icons.settings_rounded,
          onTap: () {
            HapticService().tap();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            );
          },
          color: MudooTheme.accent,
        ),
        const SizedBox(width: 12),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: _buildHeaderBackground(context, l10n, isDark),
      ),
    );
  }

  Widget _buildHeaderBackground(
    BuildContext context,
    AppLocalizations l10n,
    bool isDark,
  ) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Deep gradient backdrop
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [
                      Color(0xFF0D0D1A),
                      Color(0xFF141420),
                      Color(0xFF1A1A2E),
                    ]
                  : [context.adaptiveSurface, context.adaptiveBackground],
            ),
          ),
        ),

        // Accent blob top-right
        Positioned(
          top: -60,
          right: -60,
          child: Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  MudooTheme.accent.withValues(alpha: 0.18),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Cyan blob bottom-left
        Positioned(
          bottom: 20,
          left: -40,
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  MudooTheme.secondaryAccent.withValues(alpha: 0.10),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Subtle grid pattern
        Positioned.fill(child: CustomPaint(painter: _GridPatternPainter())),

        // Bottom fade to background
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 60,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  context.adaptiveBackground.withValues(alpha: 0.95),
                ],
              ),
            ),
          ),
        ),

        // Content
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 36, 24, 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Avatar with pulsing glow rings
                AnimatedBuilder(
                  animation: _glowAnim,
                  builder: (_, __) => Stack(
                    alignment: Alignment.center,
                    children: [
                      // Outer pulse ring
                      Container(
                        width: 120 + (_glowAnim.value * 10),
                        height: 120 + (_glowAnim.value * 10),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: MudooTheme.accent.withValues(
                              alpha: 0.15 * _glowAnim.value,
                            ),
                            width: 2,
                          ),
                        ),
                      ),
                      // Mid glow ring
                      Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: MudooTheme.accent.withValues(
                                alpha: 0.35 * _glowAnim.value,
                              ),
                              blurRadius: 24,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                      ),
                      // Avatar
                      GestureDetector(
                        onTap: _editProfile,
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            gradient: _avatarFile == null
                                ? MudooTheme.accentGradient
                                : null,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: MudooTheme.accent.withValues(alpha: 0.8),
                              width: 2.5,
                            ),
                          ),
                          child: _avatarFile != null
                              ? ClipOval(
                                  child: Image.file(
                                    _avatarFile!,
                                    fit: BoxFit.cover,
                                    width: 96,
                                    height: 96,
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    _userInitials,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium
                                        ?.copyWith(
                                          color: context.adaptiveText,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                ),
                        ),
                      ),
                      // Camera badge
                      Positioned(
                        bottom: 2,
                        right: 2,
                        child: GestureDetector(
                          onTap: _editProfile,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: MudooTheme.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: context.adaptiveBackground,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.camera_alt_rounded,
                              size: 13,
                              color: context.adaptiveText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // Name with gradient shimmer effect - Violet in light mode, White in dark mode
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: isDark
                        ? [Colors.white, const Color(0xFFD4C5FF), Colors.white]
                        : [
                            MudooTheme.accent,
                            const Color(0xFF8B5CF6),
                            MudooTheme.accent,
                          ],
                  ).createShader(bounds),
                  child: Text(
                    _userName,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: context.adaptiveText,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),

                // Bio
                if (_userBio.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    _userBio,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.adaptiveMutedText,
                      fontStyle: FontStyle.italic,
                      height: 1.4,
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Member badge row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _infoBadge(
                      icon: Icons.verified_rounded,
                      label: 'Membre $_memberSince',
                      color: MudooTheme.tertiaryAccent,
                    ),
                    const SizedBox(width: 8),
                    _infoBadge(
                      icon: Icons.local_fire_department_rounded,
                      label: '${_stats.streakDays} jours',
                      color: MudooTheme.warning,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _glassButton({
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    return GestureDetector(
      onTap: () {
        HapticService().light();
        onTap();
      },
      child: Container(
        width: 38,
        height: 38,
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: context.adaptiveText.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
          border: Border.all(color: (color ?? context.adaptiveOutline)),
          boxShadow: [
            BoxShadow(
              color: context.adaptiveText.withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: 18,
          color: color ?? context.adaptiveTextOnSurface,
        ),
      ),
    );
  }

  Widget _infoBadge({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // STATS BANNER — 3 animated counters
  // ══════════════════════════════════════════

  Widget _buildStatsBanner(BuildContext context, AppLocalizations l10n) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 4),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              MudooTheme.surface,
              MudooTheme.surfaceElevated,
              MudooTheme.surface,
            ],
          ),
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          border: Border.all(color: MudooTheme.accent.withValues(alpha: 0.15)),
          boxShadow: [
            BoxShadow(
              color: MudooTheme.accent.withValues(alpha: 0.06),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _animatedStatItem(
              context,
              value: _stats.totalHours,
              suffix: 'h',
              label: l10n.totalTime,
              icon: Icons.headphones_rounded,
              color: MudooTheme.accent,
            ),
            _verticalDivider(),
            _animatedStatItem(
              context,
              value: _stats.totalPlays,
              label: l10n.songsPlayed,
              icon: Icons.music_note_rounded,
              color: MudooTheme.secondaryAccent,
            ),
            _verticalDivider(),
            _animatedStatItem(
              context,
              value: _stats.favoritesCount,
              label: l10n.favoriteSongs,
              icon: Icons.favorite_rounded,
              color: MudooTheme.error,
            ),
          ],
        ),
      ),
    );
  }

  Widget _animatedStatItem(
    BuildContext context, {
    required int value,
    String suffix = '',
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return AnimatedBuilder(
      animation: _counterAnim,
      builder: (_, __) {
        final current = (value * _counterAnim.value).round();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              current >= 1000
                  ? '${(current / 1000).toStringAsFixed(1)}K$suffix'
                  : '$current$suffix',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: context.adaptiveText,
                fontWeight: FontWeight.w800,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.adaptiveMutedText,
                fontSize: 11,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 60,
      color: context.adaptiveOutline.withValues(alpha: 0.5),
    );
  }

  // ══════════════════════════════════════════
  // TAB BAR
  // ══════════════════════════════════════════

  Widget _buildTabBar(BuildContext context, AppLocalizations l10n) {
    return SliverPersistentHeader(
      pinned: true,
      delegate: _ProfileTabBarDelegate(
        TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            gradient: MudooTheme.accentGradient,
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            boxShadow: [
              BoxShadow(
                color: MudooTheme.accent.withValues(alpha: 0.4),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 12,
            letterSpacing: 0.3,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w400,
            fontSize: 12,
          ),
          labelColor: context.adaptiveText,
          unselectedLabelColor: context.adaptiveMutedText,
          tabs: [
            Tab(
              icon: const Icon(Icons.bar_chart_rounded, size: 16),
              text: l10n.tabStats,
            ),
            Tab(
              icon: const Icon(Icons.history_rounded, size: 16),
              text: l10n.tabHistory,
            ),
            Tab(
              icon: const Icon(Icons.emoji_events_rounded, size: 16),
              text: l10n.tabSuccess,
            ),
            Tab(
              icon: const Icon(Icons.equalizer_rounded, size: 16),
              text: l10n.tabEQ,
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // STATS TAB
  // ══════════════════════════════════════════

  Widget _buildStatsTab(BuildContext context, AppLocalizations l10n) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick stat cards
          _buildQuickStatsRow(context, l10n),
          const SizedBox(height: 24),

          // Weekly activity chart
          _buildWeeklyChart(context),
          const SizedBox(height: 24),

          // Genre breakdown
          _buildTopGenres(context, l10n),
          const SizedBox(height: 24),

          // Top 5 most played
          _buildTop5(context, l10n),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildQuickStatsRow(BuildContext context, AppLocalizations l10n) {
    return Row(
      children: [
        _quickStatCard(
          context,
          value: '${_stats.listeningDays}',
          label: l10n.listeningDays,
          icon: Icons.calendar_month_rounded,
          color: MudooTheme.accent,
        ),
        const SizedBox(width: 10),
        _quickStatCard(
          context,
          value: '${_stats.uniqueArtistsCount}',
          label: 'Artistes',
          icon: Icons.people_rounded,
          color: MudooTheme.secondaryAccent,
        ),
        const SizedBox(width: 10),
        _quickStatCard(
          context,
          value: '${_stats.streakDays}🔥',
          label: 'Série',
          icon: Icons.local_fire_department_rounded,
          color: MudooTheme.warning,
        ),
      ],
    );
  }

  Widget _quickStatCard(
    BuildContext context, {
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(color: color.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.05), blurRadius: 12),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: context.adaptiveText,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.adaptiveMutedText,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyChart(BuildContext context) {
    const days = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    final today = DateTime.now().weekday - 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        border: Border.all(
          color: context.adaptiveOutline.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  gradient: MudooTheme.accentGradient,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Activité hebdomadaire',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: context.adaptiveText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                'Cette semaine',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.adaptiveMutedText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AnimatedBuilder(
            animation: _barAnim,
            builder: (_, __) => SizedBox(
              height: 80,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (i) {
                  final isToday = i == today;
                  final height = _weeklyActivity[i] * _barAnim.value * 72;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        width: 30,
                        height: math.max(4, height),
                        decoration: BoxDecoration(
                          gradient: isToday
                              ? MudooTheme.accentGradient
                              : LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    MudooTheme.accent.withValues(alpha: 0.5),
                                    MudooTheme.accent.withValues(alpha: 0.2),
                                  ],
                                ),
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: isToday
                              ? [
                                  BoxShadow(
                                    color: MudooTheme.accent.withValues(
                                      alpha: 0.4,
                                    ),
                                    blurRadius: 8,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              final isToday = i == today;
              return SizedBox(
                width: 30,
                child: Text(
                  days[i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isToday
                        ? MudooTheme.accent
                        : context.adaptiveMutedText,
                    fontSize: 11,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.normal,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildTopGenres(BuildContext context, AppLocalizations l10n) {
    const genres = [
      _GenreData('Compas', 45, MudooTheme.accent),
      _GenreData('Zouk', 25, MudooTheme.secondaryAccent),
      _GenreData('Gospel', 15, MudooTheme.tertiaryAccent),
      _GenreData('R&B', 10, MudooTheme.error),
      _GenreData('Autres', 5, MudooTheme.onSurfaceMuted),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(context, l10n.favoriteGenres, Icons.pie_chart_rounded),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.adaptiveSurface,
            borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
            border: Border.all(
              color: context.adaptiveOutline.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            children: genres.map((g) => _genreRow(context, g)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _genreRow(BuildContext context, _GenreData g) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: g.color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: g.color.withValues(alpha: 0.6),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  g.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.adaptiveTextOnSurface,
                  ),
                ),
              ),
              Text(
                '${g.percent}%',
                style: TextStyle(
                  color: g.color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          AnimatedBuilder(
            animation: _barAnim,
            builder: (_, __) => LayoutBuilder(
              builder: (_, c) => Stack(
                children: [
                  Container(
                    height: 5,
                    width: c.maxWidth,
                    decoration: BoxDecoration(
                      color: context.adaptiveSurfaceVariant,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Container(
                    height: 5,
                    width: (g.percent / 100) * c.maxWidth * _barAnim.value,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [g.color, g.color.withValues(alpha: 0.5)],
                      ),
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: [
                        BoxShadow(
                          color: g.color.withValues(alpha: 0.4),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTop5(BuildContext context, AppLocalizations l10n) {
    const top5 = [
      _TopSong('Nouveau Départ', 'Zenglen', 142),
      _TopSong('Lanmou San Fin', "Kassav'", 98),
      _TopSong('Merci Jésus', 'Sandra Mbuyi', 87),
      _TopSong('Ti Mamou', 'Tabou Combo', 76),
      _TopSong('Loyal', 'Chris Brown', 65),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          context,
          l10n.top10MostPlayed,
          Icons.trending_up_rounded,
        ),
        const SizedBox(height: 14),
        ...top5.asMap().entries.map((e) => _top5Row(context, e.key, e.value)),
      ],
    );
  }

  Widget _top5Row(BuildContext context, int idx, _TopSong song) {
    final colors = [
      MudooTheme.warning,
      MudooTheme.onSurfaceVariant,
      MudooTheme.tertiaryAccent,
      MudooTheme.onSurfaceMuted,
      MudooTheme.onSurfaceMuted,
    ];
    final c = colors[idx];
    final isTop = idx == 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isTop
            ? MudooTheme.accent.withValues(alpha: 0.08)
            : context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(
          color: isTop
              ? MudooTheme.accent.withValues(alpha: 0.3)
              : context.adaptiveOutline.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          // Rank
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
              border: Border.all(color: c.withValues(alpha: 0.3)),
            ),
            child: Center(
              child: Text(
                '${idx + 1}',
                style: TextStyle(
                  color: c,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Song info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  song.artist,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.adaptiveMutedText,
                  ),
                ),
              ],
            ),
          ),

          // Play count
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: MudooTheme.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
              border: Border.all(
                color: MudooTheme.accent.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.play_arrow_rounded,
                  size: 12,
                  color: MudooTheme.accent,
                ),
                const SizedBox(width: 3),
                Text(
                  '${song.plays}',
                  style: const TextStyle(
                    color: MudooTheme.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // HISTORY TAB
  // ══════════════════════════════════════════

  Widget _buildHistoryTab(BuildContext context, AppLocalizations l10n) {
    final items = _recentHistory.isNotEmpty ? _recentHistory : _mockHistory;

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 80),
      itemCount: items.length + 1,
      itemBuilder: (ctx, i) {
        if (i == 0) return _historyHeader(context, l10n, items.length);
        return _historyItem(ctx, items[i - 1], i - 1);
      },
    );
  }

  Widget _historyHeader(
    BuildContext context,
    AppLocalizations l10n,
    int count,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          _sectionHeaderInline(context, l10n.history, Icons.history_rounded),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: MudooTheme.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
            ),
            child: Text(
              '$count titres',
              style: const TextStyle(
                color: MudooTheme.accent,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyItem(BuildContext context, AudioTrackHistory item, int idx) {
    final isFirst = idx == 0;
    final colors = [
      MudooTheme.accent,
      MudooTheme.secondaryAccent,
      MudooTheme.tertiaryAccent,
      MudooTheme.error,
      MudooTheme.warning,
    ];
    final color = colors[idx % colors.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isFirst
            ? MudooTheme.accent.withValues(alpha: 0.07)
            : context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(
          color: isFirst
              ? MudooTheme.accent.withValues(alpha: 0.25)
              : context.adaptiveOutline.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          // Album art placeholder
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.8),
                  color.withValues(alpha: 0.4),
                ],
              ),
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.25), blurRadius: 8),
              ],
            ),
            child: Icon(
              Icons.music_note_rounded,
              color: context.adaptiveText,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),

          // Song info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  item.artist,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.adaptiveMutedText,
                  ),
                ),
              ],
            ),
          ),

          // Time chip
          if (item.timeAgo.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: context.adaptiveSurface.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
              ),
              child: Text(
                item.timeAgo,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: context.adaptiveMutedText,
                  fontSize: 10,
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<AudioTrackHistory> get _mockHistory => const [
    AudioTrackHistory(
      title: 'Nouveau Départ',
      artist: 'Zenglen',
      timeAgo: 'Il y a 10 min',
    ),
    AudioTrackHistory(
      title: 'Lanmou San Fin',
      artist: "Kassav'",
      timeAgo: 'Il y a 2h',
    ),
    AudioTrackHistory(
      title: 'Merci Jésus',
      artist: 'Sandra Mbuyi',
      timeAgo: 'Il y a 5h',
    ),
    AudioTrackHistory(
      title: "Pou'w ka konprann",
      artist: 'Michel Martelly',
      timeAgo: 'Hier',
    ),
    AudioTrackHistory(title: 'Loyal', artist: 'Chris Brown', timeAgo: 'Hier'),
    AudioTrackHistory(
      title: 'Ti Mamou',
      artist: 'Tabou Combo',
      timeAgo: 'Il y a 2 jours',
    ),
    AudioTrackHistory(
      title: 'Blinding Lights',
      artist: 'The Weeknd',
      timeAgo: 'Il y a 3 jours',
    ),
    AudioTrackHistory(
      title: 'Midnight City',
      artist: 'M83',
      timeAgo: 'Il y a 4 jours',
    ),
  ];

  // ══════════════════════════════════════════
  // ACHIEVEMENTS TAB
  // ══════════════════════════════════════════

  Widget _buildAchievementsTab(BuildContext context, AppLocalizations l10n) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildXpBar(context),
          const SizedBox(height: 24),
          _sectionHeader(
            context,
            l10n.unlockedSuccess,
            Icons.emoji_events_rounded,
          ),
          const SizedBox(height: 14),
          _buildUnlockedBadges(context),
          const SizedBox(height: 24),
          _sectionHeader(context, l10n.inProgress, Icons.lock_open_rounded),
          const SizedBox(height: 14),
          _buildLockedBadges(context),
        ],
      ),
    );
  }

  Widget _buildXpBar(BuildContext context) {
    final ach = AchievementService();
    final level = ach.level;
    final xpInLevel = ach.xpInLevel; // 0..99
    const xpMax = 100;
    final progress = xpInLevel / 100;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            MudooTheme.accent.withValues(alpha: 0.15),
            MudooTheme.secondaryAccent.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        border: Border.all(color: MudooTheme.accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Level badge
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: MudooTheme.accentGradient,
                  shape: BoxShape.circle,
                  boxShadow: MudooTheme.glowAccent,
                ),
                child: Center(
                  child: Text(
                    '$level',
                    style: TextStyle(
                      color: context.adaptiveText,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Niveau $level — ${ach.levelName}',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: context.adaptiveText,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          '$xpInLevel / $xpMax XP',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: MudooTheme.accent,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    AnimatedBuilder(
                      animation: _barAnim,
                      builder: (_, __) => Stack(
                        children: [
                          Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: context.adaptiveSurfaceVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: progress * _barAnim.value,
                            child: Container(
                              height: 8,
                              decoration: BoxDecoration(
                                gradient: MudooTheme.accentGradient,
                                borderRadius: BorderRadius.circular(4),
                                boxShadow: [
                                  BoxShadow(
                                    color: MudooTheme.accent.withValues(
                                      alpha: 0.5,
                                    ),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${xpMax - xpInLevel} XP pour le niveau ${level + 1}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.adaptiveMutedText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUnlockedBadges(BuildContext context) {
    final unlocked = AchievementService().unlocked;
    if (unlocked.isEmpty) {
      return Center(
        child: Text(
          'Aucun succès débloqué encore',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.adaptiveMutedText),
        ),
      );
    }
    final badges = unlocked.map(_achievementToBadge).toList();
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.7,
      children: badges.map((b) => _badgeCard(context, b, true)).toList(),
    );
  }

  Widget _buildLockedBadges(BuildContext context) {
    final inProgress = AchievementService().inProgress;
    if (inProgress.isEmpty) {
      return Center(
        child: Text(
          'Tous les succès sont débloqués !',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: context.adaptiveMutedText),
        ),
      );
    }
    final badges = inProgress.map(_achievementToBadge).toList();
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.7,
      children: badges.map((b) => _badgeCard(context, b, false)).toList(),
    );
  }

  _BadgeData _achievementToBadge(Achievement a) {
    // Map achievement color based on index for variety
    final colors = [
      MudooTheme.accent,
      MudooTheme.secondaryAccent,
      MudooTheme.tertiaryAccent,
      MudooTheme.error,
      MudooTheme.warning,
    ];
    final color = colors[a.title.length % colors.length];
    return _BadgeData(a.title, a.icon, color, a.description, a.progress);
  }

  Widget _badgeCard(BuildContext context, _BadgeData b, bool unlocked) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: unlocked
            ? context.adaptiveSurface
            : context.adaptiveSurfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(
          color: unlocked
              ? b.color.withValues(alpha: 0.35)
              : context.adaptiveOutline.withValues(alpha: 0.4),
        ),
        boxShadow: unlocked
            ? [BoxShadow(color: context.adaptiveOutline, blurRadius: 10)]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: b.color.withValues(alpha: unlocked ? 0.18 : 0.08),
                  borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                ),
                child: Icon(
                  b.icon,
                  color: unlocked ? b.color : b.color.withValues(alpha: 0.4),
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  b.name,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: unlocked
                        ? context.adaptiveText
                        : context.adaptiveMutedText,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (unlocked)
                const Icon(
                  Icons.check_circle_rounded,
                  color: MudooTheme.tertiaryAccent,
                  size: 14,
                ),
            ],
          ),
          const Spacer(),
          Text(
            b.description,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.adaptiveMutedText,
              fontSize: 10,
            ),
          ),
          if (!unlocked) ...[
            const SizedBox(height: 4),
            AnimatedBuilder(
              animation: _barAnim,
              builder: (_, __) => LinearProgressIndicator(
                value: b.progress * _barAnim.value,
                backgroundColor: MudooTheme.outlineVariant,
                valueColor: AlwaysStoppedAnimation<Color>(
                  b.color.withValues(alpha: 0.7),
                ),
                minHeight: 3,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ══════════════════════════════════════════
  // EDIT PROFILE — bottom sheet
  // ══════════════════════════════════════════

  void _editProfile() {
    HapticService().tap();
    final nameCtrl = TextEditingController(text: _userName);
    final bioCtrl = TextEditingController(text: _userBio);
    File? tempAvatar = _avatarFile;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: MudooTheme.surfaceElevated,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(
                color: MudooTheme.accent.withValues(alpha: 0.2),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Drag handle
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: MudooTheme.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Title
                  ShaderMask(
                    shaderCallback: (b) =>
                        MudooTheme.accentGradient.createShader(b),
                    child: Text(
                      AppLocalizations.of(ctx).personalInfo,
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        color: context.adaptiveText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Avatar picker
                  GestureDetector(
                    onTap: () async {
                      final f = await _pickImage();
                      if (f != null) setLocal(() => tempAvatar = f);
                    },
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            gradient: tempAvatar == null
                                ? MudooTheme.accentGradient
                                : null,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: MudooTheme.accent,
                              width: 2.5,
                            ),
                            boxShadow: MudooTheme.glowAccent,
                          ),
                          child: tempAvatar != null
                              ? ClipOval(
                                  child: Image.file(
                                    tempAvatar!,
                                    fit: BoxFit.cover,
                                    width: 84,
                                    height: 84,
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    _userInitials,
                                    style: Theme.of(ctx).textTheme.headlineSmall
                                        ?.copyWith(
                                          color: context.adaptiveText,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: MudooTheme.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: MudooTheme.surfaceElevated,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.camera_alt_rounded,
                              size: 14,
                              color: context.adaptiveText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final f = await _pickImage();
                      if (f != null) setLocal(() => tempAvatar = f);
                    },
                    icon: const Icon(
                      Icons.photo_library_outlined,
                      size: 16,
                      color: MudooTheme.accent,
                    ),
                    label: const Text(
                      'Changer la photo',
                      style: TextStyle(
                        color: MudooTheme.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Name field
                  _editField(
                    ctx,
                    controller: nameCtrl,
                    label: 'Nom complet',
                    icon: Icons.person_rounded,
                  ),
                  const SizedBox(height: 14),

                  // Bio field
                  _editField(
                    ctx,
                    controller: bioCtrl,
                    label: 'Bio',
                    icon: Icons.info_outline_rounded,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 24),

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: MudooTheme.accentGradient,
                        borderRadius: BorderRadius.circular(
                          MudooTheme.radiusLg,
                        ),
                        boxShadow: MudooTheme.glowAccent,
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              MudooTheme.radiusLg,
                            ),
                          ),
                        ),
                        onPressed: () async {
                          final trimmed = nameCtrl.text.trim();
                          if (trimmed.isNotEmpty) {
                            final parts = trimmed.split(' ');
                            final initials = parts.length >= 2
                                ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
                                : parts[0][0].toUpperCase();
                            setState(() {
                              _userName = trimmed;
                              _userInitials = initials;
                              _userBio = bioCtrl.text.trim();
                              if (tempAvatar != null) _avatarFile = tempAvatar;
                            });
                            // Persist to service
                            await UserProfileService.instance.updateName(
                              trimmed,
                            );
                            if (tempAvatar != null) {
                              await UserProfileService.instance.updateAvatar(
                                tempAvatar!.path,
                              );
                            }
                          }
                          if (!mounted || !ctx.mounted) return;
                          Navigator.pop(ctx);
                          HapticService().action();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(context).preferencesSaved,
                              ),
                              backgroundColor: MudooTheme.accent.withValues(
                                alpha: 0.9,
                              ),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  MudooTheme.radiusMd,
                                ),
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        child: Text(
                          AppLocalizations.of(ctx).save,
                          style: TextStyle(
                            color: context.adaptiveText,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<File?> _pickImage() async {
    try {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (xFile != null) return File(xFile.path);
    } catch (e) {
      debugPrint('Image pick error: $e');
    }
    return null;
  }

  Widget _editField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: TextStyle(color: context.adaptiveText),
      cursorColor: MudooTheme.accent,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: context.adaptiveMutedText),
        prefixIcon: Icon(icon, color: MudooTheme.accent, size: 20),
        filled: true,
        fillColor: context.adaptiveBackground,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          borderSide: BorderSide(color: context.adaptiveOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          borderSide: const BorderSide(color: MudooTheme.accent, width: 2),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════
  // COMMON HELPERS
  // ══════════════════════════════════════════

  Widget _sectionHeader(BuildContext context, String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: MudooTheme.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
          ),
          child: Icon(icon, color: MudooTheme.accent, size: 16),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: context.adaptiveText,
          ),
        ),
      ],
    );
  }

  Widget _sectionHeaderInline(
    BuildContext context,
    String title,
    IconData icon,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: MudooTheme.accent, size: 18),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: context.adaptiveText,
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════
// TAB BAR DELEGATE
// ══════════════════════════════════════════

class _ProfileTabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  _ProfileTabBarDelegate(this.tabBar);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: context.adaptiveBackground,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: tabBar,
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height + 12;
  @override
  double get minExtent => tabBar.preferredSize.height + 12;
  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate _) => false;
}

// ══════════════════════════════════════════
// CUSTOM PAINTER — subtle grid pattern
// ══════════════════════════════════════════

class _GridPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF6C5CE7).withValues(alpha: 0.04)
      ..strokeWidth = 0.5;

    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ══════════════════════════════════════════
// DATA MODELS
// ══════════════════════════════════════════

class AudioTrackHistory {
  final String title;
  final String artist;
  final String timeAgo;
  const AudioTrackHistory({
    required this.title,
    required this.artist,
    required this.timeAgo,
  });
}

class _GenreData {
  final String name;
  final int percent;
  final Color color;
  const _GenreData(this.name, this.percent, this.color);
}

class _TopSong {
  final String title;
  final String artist;
  final int plays;
  const _TopSong(this.title, this.artist, this.plays);
}

class _BadgeData {
  final String name;
  final IconData icon;
  final Color color;
  final String description;
  final double progress;
  const _BadgeData(
    this.name,
    this.icon,
    this.color,
    this.description,
    this.progress,
  );
}
