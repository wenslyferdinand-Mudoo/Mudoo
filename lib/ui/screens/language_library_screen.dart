// cspell:disable
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/audio_language/language_repository.dart';
import '../../core/audio_language/language_detection_worker.dart';
import '../../models/audio_track.dart';
import '../../models/track_entity.dart';
import '../../services/unified_audio_service.dart';
import '../../localization/app_localizations.dart';
import '../theme/app_theme.dart';
import '../theme/theme_extensions.dart';

/// ============================================================
/// LANGUAGE LIBRARY SCREEN — Browse by Detected Language
/// ============================================================
/// Organizes music library by automatically detected language:
/// - Kreyòl (Haitian Creole)
/// - English
/// - Français
/// - Español
/// - Other/Unknown
///
/// Features:
/// - Language distribution visualization
/// - Quick language filter chips
/// - Track list per language
/// - Analysis progress indicator
/// ============================================================

class LanguageLibraryScreen extends ConsumerStatefulWidget {
  const LanguageLibraryScreen({super.key});

  @override
  ConsumerState<LanguageLibraryScreen> createState() =>
      _LanguageLibraryScreenState();
}

class _LanguageLibraryScreenState extends ConsumerState<LanguageLibraryScreen>
    with SingleTickerProviderStateMixin {
  final _repository = LanguageRepository();
  final _worker = LanguageDetectionWorker();

  late TabController _tabController;

  Map<String, int> _languageDistribution = {};
  List<AudioTrack> _currentTracks = [];
  String _selectedLanguage = 'all';
  bool _isLoading = true;
  bool _isAnalyzing = false;

  // Analysis progress
  int _analyzedTracks = 0;
  int _totalTracks = 0;

  static const Map<String, (String, Color, IconData)> _languageConfig = {
    'ht': ('Kreyòl', Color(0xFF00E676), Icons.music_note),
    'en': ('English', Color(0xFF2196F3), Icons.language),
    'fr': ('Français', Color(0xFFFF9800), Icons.coffee),
    'es': ('Español', Color(0xFFE91E63), Icons.sunny),
    'other': ('Other', Color(0xFF9E9E9E), Icons.more_horiz),
    'unknown': ('Unknown', Color(0xFFBDBDBD), Icons.help_outline),
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await _repository.initialize();
    await _worker.initialize();

    final distribution = await _repository.getLanguageDistribution();
    final stats = await _repository.getLanguageStats();

    setState(() {
      _languageDistribution = distribution;
      _analyzedTracks = stats.analyzedTracks;
      _totalTracks = stats.totalTracks;
      _isLoading = false;
    });

    // Load initial tracks
    await _loadTracksForLanguage('all');
  }

  Future<void> _loadTracksForLanguage(String language) async {
    setState(() => _isLoading = true);

    List<AudioTrack> tracks;
    if (language == 'all') {
      // Show all tracks (could be sorted by confidence)
      tracks = [];
      for (final lang in ['ht', 'en', 'fr', 'es', 'other']) {
        final langTracks = await _repository.getTracksByLanguage(lang);
        tracks.addAll(langTracks);
      }
    } else if (language == 'unknown') {
      tracks = await _repository.getTracksWithUnknownLanguage(limit: 100);
    } else {
      tracks = await _repository.getTracksByLanguage(language);
    }

    setState(() {
      _currentTracks = tracks;
      _selectedLanguage = language;
      _isLoading = false;
    });
  }

  Future<void> _runAnalysis() async {
    setState(() => _isAnalyzing = true);

    _worker.onProgress = (processed, total, currentFile) {
      if (mounted) {
        setState(() {
          _analyzedTracks = processed;
        });
      }
    };

    _worker.onComplete = (complete, success, failed) async {
      if (mounted) {
        // Store scaffold messenger before async gap
        final scaffoldMessenger = ScaffoldMessenger.of(context);
        // Reload data
        await _loadData();
        if (mounted) {
          setState(() => _isAnalyzing = false);
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text('Analysis complete: $success tracks analyzed'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    };

    await _worker.runBatchAnalysis(maxTracks: 50);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Header
          _buildHeader(context, isDark),

          // Language distribution
          _buildDistributionCard(context, isDark),

          // Filter chips
          _buildFilterChips(context),

          // Track list
          _buildTrackList(context, isDark),

          // Bottom padding for mini player
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      floatingActionButton: _isAnalyzing
          ? FloatingActionButton(
              onPressed: null,
              backgroundColor: MudooTheme.accent.withValues(alpha: 0.5),
              child: const CircularProgressIndicator(color: Colors.white),
            )
          : FloatingActionButton.extended(
              onPressed: _runAnalysis,
              backgroundColor: MudooTheme.accent,
              icon: const Icon(Icons.auto_awesome),
              label: Text(AppLocalizations.of(context).languageDetection),
            ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark) {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      backgroundColor: isDark ? const Color(0xFF0D0D1A) : Colors.white,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          AppLocalizations.of(context).tracksByLanguage,
          style: TextStyle(
            color: context.adaptiveText,
            fontWeight: FontWeight.w700,
          ),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [const Color(0xFF0D0D1A), const Color(0xFF1A1A2E)]
                  : [Colors.white, Colors.grey.shade50],
            ),
          ),
        ),
      ),
      actions: [
        // Analysis progress indicator
        if (_totalTracks > 0)
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: MudooTheme.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
              ),
              child: Text(
                '${(_analyzedTracks / _totalTracks * 100).toStringAsFixed(0)}%',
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

  Widget _buildDistributionCard(BuildContext context, bool isDark) {
    if (_languageDistribution.isEmpty) return const SliverToBoxAdapter();

    final total = _languageDistribution.values.fold(0, (a, b) => a + b);
    if (total == 0) return const SliverToBoxAdapter();

    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [const Color(0xFF141420), const Color(0xFF1A1A2E)]
                : [Colors.white, Colors.grey.shade50],
          ),
          borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
          border: Border.all(color: MudooTheme.accent.withValues(alpha: 0.15)),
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
                  AppLocalizations.of(context).languageDistribution,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '$total tracks',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.adaptiveMutedText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Horizontal bar chart
            SizedBox(
              height: 40,
              child: Row(
                children: _languageDistribution.entries.map((entry) {
                  final config =
                      _languageConfig[entry.key] ??
                      ('Unknown', Colors.grey, Icons.help);
                  final percentage = entry.value / total;

                  if (percentage < 0.01) return const SizedBox.shrink();

                  return Flexible(
                    flex: (percentage * 100).round(),
                    child: Tooltip(
                      message: '${config.$1}: ${entry.value} tracks',
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: config.$2,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: percentage > 0.1
                            ? Center(
                                child: Text(
                                  config.$1.substring(
                                    0,
                                    math.min(3, config.$1.length),
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context) {
    return SliverToBoxAdapter(
      child: Container(
        height: 50,
        margin: const EdgeInsets.only(bottom: 8),
        child: ListView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            _buildFilterChip(
              'all',
              AppLocalizations.of(context).allLanguages,
              Icons.library_music,
              MudooTheme.accent,
            ),
            ..._languageConfig.entries.map((entry) {
              final count = _languageDistribution[entry.key] ?? 0;
              return _buildFilterChip(
                entry.key,
                '${entry.value.$1} ($count)',
                entry.value.$3,
                entry.value.$2,
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    String value,
    String label,
    IconData icon,
    Color color,
  ) {
    final isSelected = _selectedLanguage == value;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: isSelected,
        onSelected: (selected) {
          if (selected) _loadTracksForLanguage(value);
        },
        avatar: Icon(icon, size: 16, color: isSelected ? Colors.white : color),
        label: Text(label),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : context.adaptiveText,
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        ),
        backgroundColor: context.adaptiveSurface,
        selectedColor: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
          side: BorderSide(
            color: isSelected
                ? color
                : context.adaptiveOutline.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }

  Widget _buildTrackList(BuildContext context, bool isDark) {
    if (_isLoading) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_currentTracks.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.music_off, size: 64, color: context.adaptiveMutedText),
              const SizedBox(height: 16),
              Text(
                'No tracks found',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: context.adaptiveMutedText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Run analysis to detect languages',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.adaptiveMutedText,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        final track = _currentTracks[index];
        return _TrackListTile(track: track, onTap: () => _playTrack(track));
      }, childCount: _currentTracks.length),
    );
  }

  void _playTrack(AudioTrack track) {
    final audioService = UnifiedAudioService.instance;
    final trackEntity = TrackEntity.fromAudioTrack(track);
    audioService.playTrack(trackEntity);
  }
}

/// Track list tile
class _TrackListTile extends StatelessWidget {
  final AudioTrack track;
  final VoidCallback onTap;

  const _TrackListTile({required this.track, required this.onTap});

  static const Map<String, Color> _languageColors = {
    'ht': Color(0xFF00E676),
    'en': Color(0xFF2196F3),
    'fr': Color(0xFFFF9800),
    'es': Color(0xFFE91E63),
    'other': Color(0xFF9E9E9E),
    'unknown': Color(0xFFBDBDBD),
  };

  @override
  Widget build(BuildContext context) {
    final lang = track.language ?? 'unknown';
    final langColor = _languageColors[lang] ?? Colors.grey;
    final confidence = track.languageConfidence ?? 0.0;

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              langColor.withValues(alpha: 0.8),
              langColor.withValues(alpha: 0.4),
            ],
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            lang.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
      title: Text(
        track.displayTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: context.adaptiveText,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(
              track.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: context.adaptiveMutedText),
            ),
          ),
          const SizedBox(width: 8),
          // Confidence indicator
          Container(
            width: confidence * 20,
            height: 3,
            decoration: BoxDecoration(
              color: confidence > 0.65 ? Colors.green : Colors.orange,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
      trailing: Text(
        track.formattedDuration,
        style: TextStyle(color: context.adaptiveMutedText, fontSize: 12),
      ),
    );
  }
}
