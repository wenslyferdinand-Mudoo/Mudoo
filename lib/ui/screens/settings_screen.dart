// cspell:disable
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/haptic_service.dart';
import '../../localization/app_localizations.dart';
import '../../services/analytics_service.dart' as fb;
import '../../providers/library_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/theme_provider.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import 'about_screen.dart';
import 'widget_settings_screen.dart';
import '../../core/database/database_service.dart';
import '../../core/services/media_cache_manager.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  static const routeName = '/settings';

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  String _appVersion = '1.0.0';
  String _buildNumber = '1';
  bool _compactMode = false;
  String _audioQuality = 'high';
  bool _crossfadeEnabled = false;
  double _crossfadeDuration = 3.0;
  bool _normalizeVolume = false;
  String _sleepTimer = 'off';
  bool _hapticEnabled = true;
  bool _soundEnabled = true;
  bool _pushNotifications = true;
  bool _scanNotifications = true;
  String _sortBy = 'title';
  bool _showHiddenFiles = false;
  bool _trackHistory = true;
  bool _analyticsEnabled = false;

  static const _languages = [
    (
      code: 'ht',
      name: 'Kreyòl Ayisyen',
      native: 'Kreyòl Ayisyen',
      color: Color(0xFF00209F),
      accentColor: Color(0xFFCE1126),
    ),
    (
      code: 'fr',
      name: 'Français',
      native: 'Français',
      color: Color(0xFF0055A4),
      accentColor: Color(0xFFEF4135),
    ),
    (
      code: 'en',
      name: 'English',
      native: 'English',
      color: Color(0xFF3C3B6E),
      accentColor: Color(0xFFB22234),
    ),
    (
      code: 'es',
      name: 'Español',
      native: 'Español',
      color: Color(0xFFAA151B),
      accentColor: Color(0xFFF1BF00),
    ),
  ];

  static const _sortOptions = [
    (value: 'title', label: 'Titre'),
    (value: 'artist', label: 'Artiste'),
    (value: 'album', label: 'Album'),
    (value: 'date', label: 'Date d\'ajout'),
    (value: 'duration', label: 'Durée'),
  ];

  static const _qualityOptions = [
    (value: 'low', label: 'Basse', desc: '64 kbps'),
    (value: 'medium', label: 'Moyenne', desc: '128 kbps'),
    (value: 'high', label: 'Haute', desc: '320 kbps'),
    (value: 'lossless', label: 'Sans perte', desc: 'FLAC / WAV'),
  ];

  static const _sleepOptions = [
    (value: 'off', label: 'Désactivé'),
    (value: '15', label: '15 minutes'),
    (value: '30', label: '30 minutes'),
    (value: '60', label: '1 heure'),
    (value: '90', label: '1h 30min'),
    (value: '120', label: '2 heures'),
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    _animController.forward();
    _loadAppInfo();
    _loadPrefs();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadAppInfo() async {
    try {
      final pkg = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() {
          _appVersion = pkg.version;
          _buildNumber = pkg.buildNumber;
        });
      }
    } catch (_) {}
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _compactMode = prefs.getBool('s_compact') ?? false;
          _audioQuality = prefs.getString('s_audio_quality') ?? 'high';
          _crossfadeEnabled = prefs.getBool('s_crossfade') ?? false;
          _crossfadeDuration = prefs.getDouble('s_crossfade_dur') ?? 3.0;
          _normalizeVolume = prefs.getBool('s_normalize') ?? false;
          _sleepTimer = prefs.getString('s_sleep') ?? 'off';
          _hapticEnabled =
              prefs.getBool('s_haptic') ?? HapticService().isHapticEnabled;
          _soundEnabled =
              prefs.getBool('s_sound') ?? HapticService().isSoundEnabled;
          _pushNotifications = prefs.getBool('s_push_notif') ?? true;
          _scanNotifications = prefs.getBool('s_scan_notif') ?? true;
          _sortBy = prefs.getString('s_sort') ?? 'title';
          _showHiddenFiles = prefs.getBool('s_hidden') ?? false;
          _trackHistory = prefs.getBool('s_history') ?? true;
          _analyticsEnabled = prefs.getBool('s_analytics') ?? false;
        });
      }
    } catch (_) {}
  }

  Future<void> _savePref(String key, dynamic value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value is bool) await prefs.setBool(key, value);
      if (value is String) await prefs.setString(key, value);
      if (value is double) await prefs.setDouble(key, value);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 120,
            backgroundColor: Colors.transparent,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: ClipRRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          MudooTheme.accent.withValues(alpha: 0.15),
                          context.adaptiveBackground.withValues(alpha: 0.8),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              title: Text(
                l10n.settings,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: context.adaptiveText,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              centerTitle: true,
            ),
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.adaptiveSurface.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                  border: Border.all(
                    color: context.adaptiveOutline.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: context.adaptiveText,
                  size: 20,
                ),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              Consumer(
                builder: (_, ref, __) {
                  final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: GestureDetector(
                      onTap: () {
                        HapticService().tap();
                        ref.read(themeModeProvider.notifier).toggle();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: isDark
                              ? LinearGradient(
                                  colors: [
                                    Colors.orange.withValues(alpha: 0.3),
                                    Colors.yellow.withValues(alpha: 0.1),
                                  ],
                                )
                              : LinearGradient(
                                  colors: [
                                    MudooTheme.accent.withValues(alpha: 0.2),
                                    MudooTheme.secondaryAccent.withValues(
                                      alpha: 0.1,
                                    ),
                                  ],
                                ),
                          borderRadius: BorderRadius.circular(
                            MudooTheme.radiusMd,
                          ),
                          border: Border.all(
                            color: isDark
                                ? Colors.orange.withValues(alpha: 0.4)
                                : MudooTheme.accent.withValues(alpha: 0.3),
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Icon(
                            isDark
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                            key: ValueKey(isDark),
                            color: isDark ? Colors.orange : MudooTheme.accent,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              MudooTheme.spaceMd,
              MudooTheme.spaceSm,
              MudooTheme.spaceMd,
              MudooTheme.spaceXl,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    children: [
                      _buildAppearanceSection(l10n),
                      const SizedBox(height: 24),
                      _buildLanguageSection(l10n),
                      const SizedBox(height: 24),
                      _buildAudioSection(l10n),
                      const SizedBox(height: 24),
                      _buildInteractionsSection(l10n),
                      const SizedBox(height: 24),
                      _buildNotificationsSection(l10n),
                      const SizedBox(height: 24),
                      _buildLibrarySection(l10n),
                      const SizedBox(height: 24),
                      _buildWidgetsSection(),
                      const SizedBox(height: 24),
                      _buildStorageSection(l10n),
                      const SizedBox(height: 24),
                      _buildPrivacySection(l10n),
                      const SizedBox(height: 24),
                      _buildAccountSection(l10n),
                      const SizedBox(height: 24),
                      _buildAboutSection(l10n),
                      const SizedBox(height: MudooTheme.spaceLg),
                      _buildLogoutButton(l10n),
                      const SizedBox(height: MudooTheme.spaceLg),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppearanceSection(AppLocalizations l10n) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final notifier = ref.read(themeModeProvider.notifier);

    return _futuristicSection(
      l10n.appearance,
      Icons.palette_rounded,
      MudooTheme.accent,
      [
        _neumorphicSwitchTile(
          icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
          iconColor: isDark ? Colors.orange : MudooTheme.accent,
          title: isDark ? l10n.darkTheme : l10n.lightTheme,
          subtitle: 'Changer l\'apparence',
          value: isDark,
          onChanged: (v) {
            HapticService().tap();
            v ? notifier.setDark() : notifier.setLight();
          },
        ),
        _divider(),
        Padding(
          padding: const EdgeInsets.all(MudooTheme.spaceMd),
          child: Row(
            children: [
              Expanded(
                child: _futuristicThemeCard(
                  label: l10n.darkTheme,
                  icon: Icons.dark_mode_rounded,
                  selected: isDark,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
                  ),
                  accentColor: MudooTheme.accent,
                  onTap: () {
                    HapticService().tap();
                    notifier.setDark();
                  },
                ),
              ),
              const SizedBox(width: MudooTheme.spaceSm),
              Expanded(
                child: _futuristicThemeCard(
                  label: l10n.lightTheme,
                  icon: Icons.light_mode_rounded,
                  selected: !isDark,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF5F7FA), Color(0xFFE4E8EC)],
                  ),
                  accentColor: MudooTheme.accent,
                  onTap: () {
                    HapticService().tap();
                    notifier.setLight();
                  },
                ),
              ),
            ],
          ),
        ),
        _divider(),
        _neumorphicSwitchTile(
          icon: Icons.view_compact_rounded,
          iconColor: MudooTheme.secondaryAccent,
          title: 'Mode compact',
          subtitle: 'Réduire l\'espacement',
          value: _compactMode,
          onChanged: (v) {
            setState(() => _compactMode = v);
            _savePref('s_compact', v);
            HapticService().tap();
          },
        ),
      ],
    );
  }

  Widget _buildLanguageSection(AppLocalizations l10n) {
    final currentCode = ref.watch(localeProvider).languageCode;
    final notifier = ref.read(localeProvider.notifier);

    return _futuristicSection(
      l10n.language,
      Icons.language_rounded,
      MudooTheme.tertiaryAccent,
      [
        for (var i = 0; i < _languages.length; i++) ...[
          if (i != 0) _divider(),
          _languageTile(
            language: _languages[i],
            isSelected: _languages[i].code == currentCode,
            onTap: () {
              HapticService().tap();
              notifier.setLocale(Locale(_languages[i].code));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      _buildFlagIcon(_languages[i], size: 20),
                      const SizedBox(width: 12),
                      Text(
                        '${_languages[i].name} — ${l10n.preferencesSaved}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  backgroundColor: MudooTheme.accent.withValues(alpha: 0.95),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                  ),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildFlagIcon(
    ({String code, String name, String native, Color color, Color accentColor})
    language, {
    double size = 28,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.15),
        boxShadow: [
          BoxShadow(
            color: language.color.withValues(alpha: 0.4),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.15),
        child: CustomPaint(
          size: Size(size, size),
          painter: _FlagPainter(language),
        ),
      ),
    );
  }

  Widget _languageTile({
    required ({
      String code,
      String name,
      String native,
      Color color,
      Color accentColor,
    })
    language,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    language.color.withValues(alpha: 0.15),
                    language.accentColor.withValues(alpha: 0.08),
                  ],
                )
              : null,
          color: isSelected
              ? null
              : context.adaptiveSurface.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(
            color: isSelected
                ? language.color.withValues(alpha: 0.5)
                : context.adaptiveOutline.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: language.color.withValues(alpha: 0.2),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            _buildFlagIcon(language),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    language.name,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: context.adaptiveText,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  Text(
                    language.native,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: context.adaptiveMutedText,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isSelected
                    ? language.color.withValues(alpha: 0.2)
                    : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isSelected ? language.color : context.adaptiveMutedText,
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioSection(AppLocalizations l10n) {
    final qualityLabel = _qualityOptions
        .firstWhere(
          (q) => q.value == _audioQuality,
          orElse: () => _qualityOptions[2],
        )
        .label;
    final sleepLabel = _sleepOptions
        .firstWhere(
          (s) => s.value == _sleepTimer,
          orElse: () => _sleepOptions[0],
        )
        .label;

    return _futuristicSection(
      'Audio',
      Icons.equalizer_rounded,
      MudooTheme.secondaryAccent,
      [
        _neumorphicNavTile(
          icon: Icons.high_quality_rounded,
          iconColor: MudooTheme.secondaryAccent,
          title: 'Qualité de lecture',
          subtitle: qualityLabel,
          onTap: () => _showPickerDialog(
            title: 'Qualité de lecture',
            options: _qualityOptions
                .map((q) => (value: q.value, label: '${q.label}  ·  ${q.desc}'))
                .toList(),
            currentValue: _audioQuality,
            onSelected: (v) {
              setState(() => _audioQuality = v);
              _savePref('s_audio_quality', v);
            },
          ),
        ),
        _divider(),
        _neumorphicSwitchTile(
          icon: Icons.swap_horiz_rounded,
          iconColor: MudooTheme.secondaryAccent,
          title: 'Fondu enchaîné',
          subtitle: 'Transition douce',
          value: _crossfadeEnabled,
          onChanged: (v) {
            setState(() => _crossfadeEnabled = v);
            _savePref('s_crossfade', v);
          },
        ),
        if (_crossfadeEnabled) ...[
          _divider(),
          _buildFuturisticSlider(
            icon: Icons.timer_rounded,
            label: 'Durée: ${_crossfadeDuration.round()}s',
            value: _crossfadeDuration,
            min: 1,
            max: 10,
            divisions: 9,
            onChanged: (v) {
              setState(() => _crossfadeDuration = v);
              _savePref('s_crossfade_dur', v);
            },
          ),
        ],
        _divider(),
        _neumorphicSwitchTile(
          icon: Icons.graphic_eq_rounded,
          iconColor: MudooTheme.secondaryAccent,
          title: 'Normalisation',
          subtitle: 'Uniformiser le volume',
          value: _normalizeVolume,
          onChanged: (v) {
            setState(() => _normalizeVolume = v);
            _savePref('s_normalize', v);
          },
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.bedtime_rounded,
          iconColor: MudooTheme.secondaryAccent,
          title: 'Arrêt automatique',
          subtitle: sleepLabel,
          trailing: _sleepTimer != 'off'
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        MudooTheme.secondaryAccent.withValues(alpha: 0.3),
                        MudooTheme.secondaryAccent.withValues(alpha: 0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                    border: Border.all(
                      color: MudooTheme.secondaryAccent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    sleepLabel,
                    style: const TextStyle(
                      color: MudooTheme.secondaryAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : null,
          onTap: () => _showPickerDialog(
            title: 'Arrêt automatique',
            options: _sleepOptions
                .map((s) => (value: s.value, label: s.label))
                .toList(),
            currentValue: _sleepTimer,
            onSelected: (v) {
              setState(() => _sleepTimer = v);
              _savePref('s_sleep', v);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInteractionsSection(AppLocalizations l10n) {
    return _futuristicSection(
      l10n.interactions,
      Icons.touch_app_rounded,
      MudooTheme.tertiaryAccent,
      [
        _neumorphicSwitchTile(
          icon: Icons.vibration_rounded,
          iconColor: MudooTheme.tertiaryAccent,
          title: l10n.hapticFeedback,
          subtitle: l10n.hapticFeedbackDesc,
          value: _hapticEnabled,
          onChanged: (v) {
            HapticService().feedback(v ? HapticType.medium : HapticType.light);
            HapticService().setHapticEnabled(v);
            setState(() => _hapticEnabled = v);
            _savePref('s_haptic', v);
          },
        ),
        _divider(),
        _neumorphicSwitchTile(
          icon: Icons.volume_up_rounded,
          iconColor: MudooTheme.tertiaryAccent,
          title: l10n.systemSound,
          subtitle: l10n.systemSoundDesc,
          value: _soundEnabled,
          onChanged: (v) {
            HapticService().setSoundEnabled(v);
            setState(() => _soundEnabled = v);
            _savePref('s_sound', v);
          },
        ),
      ],
    );
  }

  Widget _buildNotificationsSection(AppLocalizations l10n) {
    return _futuristicSection(
      l10n.notifications,
      Icons.notifications_rounded,
      MudooTheme.warning,
      [
        _neumorphicSwitchTile(
          icon: Icons.notifications_active_rounded,
          iconColor: MudooTheme.warning,
          title: l10n.pushNotifications,
          subtitle: l10n.pushNotificationsDesc,
          value: _pushNotifications,
          onChanged: (v) {
            setState(() => _pushNotifications = v);
            _savePref('s_push_notif', v);
          },
        ),
        _divider(),
        _neumorphicSwitchTile(
          icon: Icons.search_rounded,
          iconColor: MudooTheme.warning,
          title: 'Notifications de scan',
          subtitle: 'Alerter quand le scan termine',
          value: _scanNotifications,
          onChanged: (v) {
            setState(() => _scanNotifications = v);
            _savePref('s_scan_notif', v);
          },
        ),
        _divider(),
        _neumorphicSwitchTile(
          icon: Icons.music_note_rounded,
          iconColor: MudooTheme.warning,
          title: 'Contrôles notifications',
          subtitle: 'Afficher les contrôles de lecture',
          value: true,
          onChanged: null,
        ),
      ],
    );
  }

  Widget _buildLibrarySection(AppLocalizations l10n) {
    final sortLabel = _sortOptions
        .firstWhere((s) => s.value == _sortBy, orElse: () => _sortOptions[0])
        .label;

    return _futuristicSection(
      l10n.library,
      Icons.library_music_rounded,
      MudooTheme.accent,
      [
        _neumorphicNavTile(
          icon: Icons.refresh_rounded,
          iconColor: MudooTheme.accent,
          title: l10n.rescanAudio,
          subtitle: l10n.rescanAudioDesc,
          onTap: () => _confirmRescan(l10n),
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.folder_open_rounded,
          iconColor: MudooTheme.accent,
          title: l10n.musicFolders,
          subtitle: l10n.musicFoldersDesc,
          onTap: () => _showInfoDialog(
            l10n.musicFolders,
            'Les dossiers suivants sont scannés automatiquement :\n\n• /Music\n• /Download\n• /WhatsApp Audio\n• /VoiceRecorder\n• /Bluetooth\n• Carte SD externe',
          ),
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.sort_rounded,
          iconColor: MudooTheme.accent,
          title: 'Tri par défaut',
          subtitle: sortLabel,
          onTap: () => _showPickerDialog(
            title: 'Tri par défaut',
            options: _sortOptions
                .map((s) => (value: s.value, label: s.label))
                .toList(),
            currentValue: _sortBy,
            onSelected: (v) {
              setState(() => _sortBy = v);
              _savePref('s_sort', v);
            },
          ),
        ),
        _divider(),
        _neumorphicSwitchTile(
          icon: Icons.visibility_off_rounded,
          iconColor: MudooTheme.accent,
          title: 'Fichiers cachés',
          subtitle: 'Inclure fichiers commençant par .',
          value: _showHiddenFiles,
          onChanged: (v) {
            setState(() => _showHiddenFiles = v);
            _savePref('s_hidden', v);
          },
        ),
      ],
    );
  }

  Widget _buildWidgetsSection() {
    return _futuristicSection(
      'Widgets',
      Icons.widgets_rounded,
      const Color(0xFF00D1FF),
      [
        _neumorphicNavTile(
          icon: Icons.widgets_rounded,
          iconColor: const Color(0xFF00D1FF),
          title: 'Paramètres du Widget',
          subtitle: 'Configurer les widgets sur votre bureau',
          onTap: () {
            HapticService().tap();
            Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const WidgetSettingsScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildStorageSection(AppLocalizations l10n) {
    return _futuristicSection(
      'Stockage',
      Icons.storage_rounded,
      MudooTheme.tertiaryAccent,
      [
        ListTile(
          leading: _neumorphicIconBox(
            child: const Icon(
              Icons.pie_chart_rounded,
              color: MudooTheme.tertiaryAccent,
              size: 20,
            ),
            color: MudooTheme.tertiaryAccent.withValues(alpha: 0.15),
          ),
          title: Text(
            'Espace utilisé',
            style: TextStyle(color: context.adaptiveText),
          ),
          subtitle: Text(
            'Bibliothèque locale',
            style: TextStyle(color: context.adaptiveMutedText, fontSize: 12),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  MudooTheme.tertiaryAccent.withValues(alpha: 0.2),
                  MudooTheme.tertiaryAccent.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
              border: Border.all(
                color: MudooTheme.tertiaryAccent.withValues(alpha: 0.3),
              ),
            ),
            child: const Text(
              'Local uniquement',
              style: TextStyle(
                color: MudooTheme.tertiaryAccent,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.delete_sweep_rounded,
          iconColor: MudooTheme.error,
          title: 'Vider le cache',
          subtitle: 'Supprimer les données temporaires',
          onTap: () => _confirmAction(
            titre: 'Vider le cache',
            message:
                'Cela supprimera les données temporaires. Votre bibliothèque ne sera pas affectée.',
            actionLabel: 'Vider',
            actionColor: MudooTheme.error,
            onConfirm: _clearCache,
          ),
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.download_rounded,
          iconColor: MudooTheme.tertiaryAccent,
          title: l10n.downloads,
          subtitle: 'Gérer les fichiers téléchargés',
          onTap: () => _showInfoDialog(
            l10n.downloads,
            'La gestion avancée des téléchargements sera disponible dans une prochaine mise à jour.',
          ),
        ),
      ],
    );
  }

  Widget _buildPrivacySection(AppLocalizations l10n) {
    return _futuristicSection(
      l10n.privacySecurity,
      Icons.shield_rounded,
      MudooTheme.success,
      [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                MudooTheme.success.withValues(alpha: 0.15),
                MudooTheme.success.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            border: Border.all(
              color: MudooTheme.success.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: MudooTheme.success.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color: MudooTheme.success,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Toutes vos données restent localement sur votre appareil. Aucune donnée n\'est transmise à des tiers.',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: MudooTheme.success,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        _divider(),
        _neumorphicSwitchTile(
          icon: Icons.history_rounded,
          iconColor: MudooTheme.success,
          title: 'Historique d\'écoute',
          subtitle: 'Enregistrer les pistes écoutées',
          value: _trackHistory,
          onChanged: (v) {
            setState(() => _trackHistory = v);
            _savePref('s_history', v);
          },
        ),
        _divider(),
        _neumorphicSwitchTile(
          icon: Icons.analytics_rounded,
          iconColor: MudooTheme.success,
          title: 'Rapports d\'erreurs et d\'utilisation anonymes',
          subtitle: 'Partager des données de diagnostic anonymes pour améliorer Mudoo (Firebase)',
          value: _analyticsEnabled,
          onChanged: (v) {
            setState(() => _analyticsEnabled = v);
            _savePref('s_analytics', v);
            fb.AnalyticsService().setAnalyticsCollectionEnabled(v);
          },
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.data_usage_rounded,
          iconColor: MudooTheme.success,
          title: l10n.personalData,
          subtitle: 'Voir et gérer vos données',
          onTap: () => _showInfoDialog(
            l10n.personalData,
            'Vos données personnelles sont stockées localement sur votre appareil.',
          ),
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.delete_outline_rounded,
          iconColor: MudooTheme.error,
          title: 'Supprimer l\'historique',
          subtitle: 'Effacer tout l\'historique',
          onTap: () => _confirmAction(
            titre: 'Supprimer l\'historique',
            message:
                'Votre historique d\'écoute complet sera supprimé. Cette action est irréversible.',
            actionLabel: 'Supprimer',
            actionColor: MudooTheme.error,
            onConfirm: () async {
              try {
                await MudooDatabase().clearListeningHistory();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Historique supprimé'),
                      backgroundColor: MudooTheme.success.withValues(alpha: 0.95),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                      ),
                    ),
                  );
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Erreur lors de la suppression'),
                      backgroundColor: MudooTheme.error.withValues(alpha: 0.95),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                      ),
                    ),
                  );
                }
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAccountSection(AppLocalizations l10n) {
    return _futuristicSection(
      l10n.account,
      Icons.person_rounded,
      MudooTheme.accent,
      [
        _neumorphicNavTile(
          icon: Icons.person_outline_rounded,
          iconColor: MudooTheme.accent,
          title: l10n.personalInfo,
          subtitle: 'Modifier votre profil, photo et bio',
          onTap: () {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Appuyez sur l\'icône ✏️ dans votre profil pour modifier vos informations.',
                ),
                behavior: SnackBarBehavior.floating,
                duration: Duration(seconds: 3),
              ),
            );
          },
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.lock_outline_rounded,
          iconColor: MudooTheme.accent,
          title: l10n.privacySecurity,
          subtitle: 'Verrouillage, PIN et biométrie',
          onTap: () => _showInfoDialog(
            l10n.privacySecurity,
            'Le verrouillage par PIN et biométrie sera disponible dans une prochaine mise à jour.',
          ),
        ),
      ],
    );
  }

  Widget _buildAboutSection(AppLocalizations l10n) {
    return _futuristicSection(
      l10n.about,
      Icons.info_rounded,
      context.adaptiveMutedText,
      [
        _neumorphicNavTile(
          icon: Icons.headphones_rounded,
          iconColor: MudooTheme.accent,
          title: l10n.aboutMudoo,
          subtitle: l10n.discoverApp,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
          ),
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.new_releases_rounded,
          iconColor: MudooTheme.secondaryAccent,
          title: 'Nouveautés',
          subtitle: 'Voir les dernières mises à jour',
          onTap: () => _showInfoDialog(
            'Nouveautés — v$_appVersion',
            '• Scan audio complet de l\'appareil\n• Progression en % en temps réel\n• Notifications de scan terminé\n• Paramètres modernes complets\n• Interface thème clair / sombre',
          ),
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.description_outlined,
          iconColor: context.adaptiveMutedText,
          title: l10n.termsOfUse,
          onTap: () => _showInfoDialog(
            l10n.termsOfUse,
            'Mudoo est une application de lecture musicale locale. En utilisant Mudoo, vous acceptez de n\'utiliser l\'application qu\'à des fins personnelles non commerciales.',
          ),
        ),
        _divider(),
        _neumorphicNavTile(
          icon: Icons.privacy_tip_outlined,
          iconColor: context.adaptiveMutedText,
          title: l10n.privacyPolicy,
          onTap: () => _showInfoDialog(
            l10n.privacyPolicy,
            'Mudoo respecte votre vie privée. Toutes vos données musicales restent localement sur votre appareil.',
          ),
        ),
        _divider(),
        ListTile(
          leading: _neumorphicIconBox(
            child: Icon(
              Icons.info_outline_rounded,
              color: context.adaptiveMutedText,
              size: 20,
            ),
            color: context.adaptiveSurfaceVariant,
          ),
          title: Text(
            l10n.version,
            style: TextStyle(color: context.adaptiveText),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  MudooTheme.accent.withValues(alpha: 0.15),
                  MudooTheme.accent.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
              border: Border.all(
                color: MudooTheme.accent.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              'v$_appVersion (build $_buildNumber)',
              style: const TextStyle(
                color: MudooTheme.accent,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton(AppLocalizations l10n) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            MudooTheme.error.withValues(alpha: 0.1),
            MudooTheme.error.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        border: Border.all(color: MudooTheme.error.withValues(alpha: 0.3)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => _confirmAction(
            titre: l10n.logoutConfirmTitle,
            message: l10n.logoutConfirmMessage,
            actionLabel: l10n.logout,
            actionColor: MudooTheme.error,
            onConfirm: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.logout),
                  backgroundColor: MudooTheme.error.withValues(alpha: 0.9),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          icon: const Icon(Icons.logout_rounded, color: MudooTheme.error),
          label: Text(
            l10n.logout,
            style: const TextStyle(
              color: MudooTheme.error,
              fontWeight: FontWeight.w700,
            ),
          ),
          style: OutlinedButton.styleFrom(
            side: BorderSide.none,
            padding: const EdgeInsets.symmetric(vertical: MudooTheme.spaceMd),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
            ),
          ),
        ),
      ),
    );
  }

  Widget _futuristicSection(
    String title,
    IconData icon,
    Color color,
    List<Widget> children,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      color.withValues(alpha: 0.2),
                      color.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 10),
              Text(
                title.toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                context.adaptiveSurface.withValues(alpha: 0.9),
                context.adaptiveSurface.withValues(alpha: 0.7),
              ],
            ),
            borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
            border: Border.all(
              color: context.adaptiveOutline.withValues(alpha: 0.4),
            ),
            boxShadow: [
              BoxShadow(
                color: context.adaptiveBackground.withValues(alpha: 0.8),
                blurRadius: 20,
                offset: const Offset(4, 4),
              ),
              BoxShadow(
                color: context.adaptiveSurface.withValues(alpha: 0.5),
                blurRadius: 20,
                offset: const Offset(-4, -4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }

  Widget _neumorphicSwitchTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    required bool value,
    ValueChanged<bool>? onChanged,
  }) {
    return SwitchListTile(
      secondary: _neumorphicIconBox(
        child: Icon(icon, color: iconColor, size: 20),
        color: iconColor.withValues(alpha: 0.15),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: context.adaptiveText,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(color: context.adaptiveMutedText, fontSize: 12),
            )
          : null,
      value: value,
      activeThumbColor: MudooTheme.accent,
      activeTrackColor: MudooTheme.accent.withValues(alpha: 0.3),
      inactiveThumbColor: context.adaptiveMutedText,
      inactiveTrackColor: context.adaptiveOutline,
      onChanged: onChanged,
    );
  }

  Widget _neumorphicNavTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: _neumorphicIconBox(
        child: Icon(icon, color: iconColor, size: 20),
        color: iconColor.withValues(alpha: 0.15),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: context.adaptiveText,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: TextStyle(color: context.adaptiveMutedText, fontSize: 12),
            )
          : null,
      trailing:
          trailing ??
          Icon(
            Icons.chevron_right_rounded,
            color: context.adaptiveMutedText,
            size: 22,
          ),
      onTap: () {
        HapticService().tap();
        onTap();
      },
    );
  }

  Widget _neumorphicIconBox({required Widget child, required Color color}) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(
          color: context.adaptiveOutline.withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: context.adaptiveBackground.withValues(alpha: 0.5),
            blurRadius: 4,
            offset: const Offset(2, 2),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }

  Widget _futuristicThemeCard({
    required String label,
    required IconData icon,
    required bool selected,
    required Gradient gradient,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(MudooTheme.spaceMd),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          border: Border.all(
            color: selected
                ? accentColor.withValues(alpha: 0.8)
                : context.adaptiveOutline.withValues(alpha: 0.3),
            width: selected ? 2.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.4),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ]
              : [
                  BoxShadow(
                    color: context.adaptiveBackground.withValues(alpha: 0.5),
                    blurRadius: 8,
                    offset: const Offset(3, 3),
                  ),
                ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 28,
              color: selected ? accentColor : context.adaptiveMutedText,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: selected ? accentColor : context.adaptiveTextVariant,
              ),
            ),
            if (selected) ...[
              const SizedBox(height: 6),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: accentColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.6),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFuturisticSlider({
    required IconData icon,
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: context.adaptiveMutedText),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  color: context.adaptiveMutedText,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: MudooTheme.accent,
              inactiveTrackColor: context.adaptiveOutline.withValues(
                alpha: 0.5,
              ),
              thumbColor: MudooTheme.accent,
              overlayColor: MudooTheme.accent.withValues(alpha: 0.2),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 10,
                elevation: 4,
              ),
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Divider(
    height: 1,
    indent: 68,
    endIndent: 16,
    color: context.adaptiveOutline.withValues(alpha: 0.3),
  );

  void _confirmRescan(AppLocalizations l10n) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.adaptiveSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    MudooTheme.accent.withValues(alpha: 0.2),
                    MudooTheme.accent.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
              child: const Icon(
                Icons.refresh_rounded,
                color: MudooTheme.accent,
              ),
            ),
            const SizedBox(width: 14),
            Text(
              l10n.rescanAudio,
              style: TextStyle(
                color: context.adaptiveText,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          l10n.rescanAudioDesc,
          style: TextStyle(color: context.adaptiveTextOnSurface, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              l10n.cancel,
              style: TextStyle(color: context.adaptiveMutedText),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(libraryProvider.notifier).scanMusic();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(l10n.scanning),
                    ],
                  ),
                  backgroundColor: context.adaptiveSurface,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                  ),
                  duration: const Duration(seconds: 4),
                ),
              );
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(l10n.rescan),
          ),
        ],
      ),
    );
  }

  void _confirmAction({
    required String titre,
    required String message,
    required String actionLabel,
    required Color actionColor,
    required VoidCallback onConfirm,
  }) {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.adaptiveSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        ),
        title: Text(
          titre,
          style: TextStyle(
            color: context.adaptiveText,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          message,
          style: TextStyle(color: context.adaptiveTextOnSurface, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              l10n.cancel,
              style: TextStyle(color: context.adaptiveMutedText),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: actionColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
            },
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog(String titre, String content) {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.adaptiveSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        ),
        title: Text(
          titre,
          style: TextStyle(
            color: context.adaptiveText,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SingleChildScrollView(
          child: Text(
            content,
            style: TextStyle(color: context.adaptiveTextOnSurface, height: 1.6),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              l10n.confirm,
              style: const TextStyle(color: MudooTheme.accent),
            ),
          ),
        ],
      ),
    );
  }

  void _showPickerDialog({
    required String title,
    required List<({String value, String label})> options,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: context.adaptiveSurface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: context.adaptiveOutline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                color: context.adaptiveText,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ...options.map((opt) {
              final isSelected = opt.value == currentValue;
              return GestureDetector(
                onTap: () {
                  HapticService().tap();
                  onSelected(opt.value);
                  Navigator.pop(ctx);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? LinearGradient(
                            colors: [
                              MudooTheme.accent.withValues(alpha: 0.15),
                              MudooTheme.accent.withValues(alpha: 0.05),
                            ],
                          )
                        : null,
                    color: isSelected ? null : context.adaptiveSurfaceVariant,
                    borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
                    border: Border.all(
                      color: isSelected
                          ? MudooTheme.accent.withValues(alpha: 0.4)
                          : context.adaptiveOutline.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          opt.label,
                          style: TextStyle(
                            color: isSelected
                                ? MudooTheme.accent
                                : context.adaptiveText,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (isSelected)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: MudooTheme.accent,
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _clearCache() async {
    HapticService().feedback(HapticType.medium);
    try {
      await MediaCacheManager().clearAllCache();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Cache vidé avec succès'),
            backgroundColor: MudooTheme.success.withValues(alpha: 0.95),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Erreur lors du nettoyage du cache'),
            backgroundColor: MudooTheme.error.withValues(alpha: 0.95),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            ),
          ),
        );
      }
    }
  }
}

class _FlagPainter extends CustomPainter {
  final ({
    String code,
    String name,
    String native,
    Color color,
    Color accentColor,
  })
  language;
  _FlagPainter(this.language);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    switch (language.code) {
      case 'fr':
        _drawFrenchFlag(canvas, rect);
        break;
      case 'en':
        _drawUsFlag(canvas, rect);
        break;
      case 'ht':
        _drawHaitianFlag(canvas, rect);
        break;
      case 'es':
        _drawSpanishFlag(canvas, rect);
        break;
      default:
        _drawGenericFlag(canvas, rect);
    }
  }

  void _drawFrenchFlag(Canvas canvas, Rect rect) {
    final width = rect.width / 3;
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, width, rect.height),
      Paint()..color = const Color(0xFF0055A4),
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left + width, rect.top, width, rect.height),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.left + width * 2, rect.top, width, rect.height),
      Paint()..color = const Color(0xFFEF4135),
    );
  }

  void _drawUsFlag(Canvas canvas, Rect rect) {
    canvas.drawRect(rect, Paint()..color = const Color(0xFF3C3B6E));
    final starPaint = Paint()..color = Colors.white;
    for (int i = 0; i < 3; i++) {
      for (int j = 0; j < 4; j++) {
        canvas.drawCircle(
          Offset(
            rect.left + (j * rect.width / 4) + rect.width / 8,
            rect.top + (i * rect.height / 3) + rect.height / 6,
          ),
          rect.width * 0.03,
          starPaint,
        );
      }
    }
    final stripePaint = Paint()..color = const Color(0xFFB22234);
    for (int i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          rect.left + rect.width * 0.4,
          rect.top + (i * 2 + 1) * rect.height / 6,
          rect.width * 0.6,
          rect.height / 12,
        ),
        stripePaint,
      );
    }
  }

  void _drawHaitianFlag(Canvas canvas, Rect rect) {
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height / 2),
      Paint()..color = const Color(0xFF00209F),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        rect.left,
        rect.top + rect.height / 2,
        rect.width,
        rect.height / 2,
      ),
      Paint()..color = const Color(0xFFCE1126),
    );
    final centerX = rect.left + rect.width / 2;
    final centerY = rect.top + rect.height / 2;
    canvas.drawCircle(
      Offset(centerX, centerY),
      rect.width * 0.12,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(centerX, centerY),
      rect.width * 0.06,
      Paint()..color = const Color(0xFF00209F),
    );
  }

  void _drawSpanishFlag(Canvas canvas, Rect rect) {
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height * 0.25),
      Paint()..color = const Color(0xFFAA151B),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        rect.left,
        rect.top + rect.height * 0.25,
        rect.width,
        rect.height * 0.5,
      ),
      Paint()..color = const Color(0xFFF1BF00),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        rect.left,
        rect.top + rect.height * 0.75,
        rect.width,
        rect.height * 0.25,
      ),
      Paint()..color = const Color(0xFFAA151B),
    );
  }

  void _drawGenericFlag(Canvas canvas, Rect rect) {
    canvas.drawRect(rect, Paint()..color = language.color);
    canvas.drawCircle(
      Offset(rect.center.dx, rect.center.dy),
      rect.width * 0.15,
      Paint()..color = language.accentColor,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
