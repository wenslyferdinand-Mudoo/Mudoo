// cspell:disable
import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import 'dashboard_service.dart';
import '../core/services/play_history_service.dart';
import '../utils/logger.dart';

/// ============================================================
/// ACHIEVEMENT SERVICE — Evaluation, Persistence, Stream
/// ============================================================
/// Loads/unlocks achievements from MudooAchievements.defaults,
/// evaluates progress based on real stats, persists unlocked
/// state to SharedPreferences, emits reactive stream.
/// ============================================================
class AchievementService {
  static final AchievementService _instance = AchievementService._internal();
  factory AchievementService() => _instance;
  AchievementService._internal();

  static const String _keyPrefix = 'mudoo_ach_';
  static const String _keyXp = 'mudoo_ach_xp';
  static const String _keyFirstPlaylist = 'mudoo_ach_playlist';

  // Reactive stream
  final StreamController<List<Achievement>> _stream =
      StreamController<List<Achievement>>.broadcast();
  Stream<List<Achievement>> get changes => _stream.stream;

  // Cache of current achievements (evaluated + persisted unlocked)
  List<Achievement> _achievements = [];
  int _totalXp = 0;
  bool _playlistCreated = false;

  /// Current list (cached). Call [evaluate] for fresh state.
  List<Achievement> get all => List.unmodifiable(_achievements);

  /// Unlocked achievements only.
  List<Achievement> get unlocked =>
      _achievements.where((a) => a.isUnlocked).toList();

  /// In-progress (not yet unlocked).
  List<Achievement> get inProgress =>
      _achievements.where((a) => !a.isUnlocked).toList();

  /// Total XP accumulated.
  int get totalXp => _totalXp;

  /// Level derived from total XP (100 XP per level).
  int get level => (_totalXp / 100).floor() + 1;

  /// XP within current level (0..99).
  int get xpInLevel => _totalXp % 100;

  /// Level names (FR) aligned with level numbers.
  static const List<String> _levelNames = [
    'Débutant',
    'Auditeur',
    'Mélomane',
    'Curateur',
    'Explorateur',
    'Collectionneur',
    'Audiophile',
    'Maître',
    'Légende',
    'Immortel',
  ];
  String get levelName {
    final idx = (level - 1).clamp(0, _levelNames.length - 1);
    return _levelNames[idx];
  }

  bool _initialized = false;

  // ── Lifecycle ─────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      // 1. Load base definitions
      _achievements = MudooAchievements.defaults;
      await _loadPlaylistCreatedFlag();
      // 2. Restore unlocked state from prefs
      await _restoreUnlocked();
      // 3. Evaluate once to ensure any missing unlocks (in case stats already exist)
      await evaluate();
      _initialized = true;
      Logger.info(
        'AchievementService initialized — ${unlocked.length}/${_achievements.length} unlocked',
      );
    } catch (e, st) {
      Logger.error('AchievementService init error: $e\n$st');
    }
  }

  // ── Evaluation ────────────────────────────────────────────

  /// Re-evaluates all achievements against current stats.
  /// Unlocks new ones, persists state, emits stream.
  Future<void> evaluate() async {
    try {
      final stats = _currentStatsSnapshot();

      bool changed = false;
      final newList = _achievements.map((ach) {
        if (ach.isUnlocked) return ach;
        final next = _evaluateSingle(ach, stats);
        if (next.isUnlocked) changed = true;
        return next;
      }).toList();

      _achievements = newList;
      _totalXp = unlocked.fold(0, (sum, a) => sum + _xpFor(a.id));

      if (changed) {
        await _persistUnlocked();
      }
      _stream.add(List.unmodifiable(_achievements));
    } catch (e) {
      Logger.error('AchievementService evaluate error: $e');
    }
  }

  /// Mark a user-created playlist (for 'first_playlist' achievement).
  Future<void> markPlaylistCreated() async {
    final prefs = await SharedPreferences.getInstance();
    final already = prefs.getBool(_keyFirstPlaylist) ?? false;
    if (!already) {
      await prefs.setBool(_keyFirstPlaylist, true);
      _playlistCreated = true;
      await evaluate();
    }
  }

  // ── Internal ───────────────────────────────────────────────

  _StatsSnapshot _currentStatsSnapshot() {
    final dash = DashboardService();
    final hist = PlayHistoryService();
    return _StatsSnapshot(
      totalListeningHours: dash.totalListeningMs ~/ 3600000,
      totalPlays: hist.totalPlayCount,
      uniqueTracksPlayed: hist.uniqueTracksPlayed,
      favoritesCount: hist.favoriteTrackIds.length,
      listeningDays: dash.activityDaysCount,
      streakDays: dash.currentStreak,
      hasListenedAtNight: dash.hasListenedAtNight,
    );
  }

  Achievement _evaluateSingle(Achievement ach, _StatsSnapshot s) {
    final conditions = <bool Function()>[
      // first_play
      () => ach.id == 'first_play' && s.totalPlays >= 1,
      // ten_songs
      () => ach.id == 'ten_songs' && s.uniqueTracksPlayed >= 10,
      // hundred_songs
      () => ach.id == 'hundred_songs' && s.uniqueTracksPlayed >= 100,
      // first_favorite
      () => ach.id == 'first_favorite' && s.favoritesCount >= 1,
      // first_playlist
      () => ach.id == 'first_playlist' && _hasPlaylistCreated(),
      // one_hour
      () => ach.id == 'one_hour' && s.totalListeningHours >= 1,
      // night_owl
      () => ach.id == 'night_owl' && s.hasListenedAtNight,
    ];

    final meets = conditions.any((fn) => fn());
    if (!meets) return ach;

    return ach.unlock();
  }

  bool _hasPlaylistCreated() {
    return _playlistCreated;
  }

  Future<void> _loadPlaylistCreatedFlag() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _playlistCreated = prefs.getBool(_keyFirstPlaylist) ?? false;
    } catch (_) {
      _playlistCreated = false;
    }
  }

  int _xpFor(String id) {
    return switch (id) {
      'first_play' => 10,
      'ten_songs' => 20,
      'hundred_songs' => 50,
      'first_favorite' => 15,
      'first_playlist' => 15,
      'one_hour' => 20,
      'night_owl' => 25,
      _ => 10,
    };
  }

  Future<void> _restoreUnlocked() async {
    final prefs = await SharedPreferences.getInstance();
    _achievements = _achievements.map((ach) {
      final key = '$_keyPrefix${ach.id}';
      final unlocked = prefs.getBool(key) ?? false;
      if (unlocked) {
        return ach.copyWith(
          isUnlocked: true,
          progress: 1.0,
          unlockedAt: DateTime.fromMillisecondsSinceEpoch(
            prefs.getInt('${key}_at') ?? DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }
      return ach;
    }).toList();
    _totalXp = unlocked.fold(0, (sum, a) => sum + _xpFor(a.id));
  }

  Future<void> _persistUnlocked() async {
    final prefs = await SharedPreferences.getInstance();
    for (final a in _achievements.where((x) => x.isUnlocked)) {
      await prefs.setBool('$_keyPrefix${a.id}', true);
      await prefs.setInt(
        '$_keyPrefix${a.id}_at',
        a.unlockedAt?.millisecondsSinceEpoch ??
            DateTime.now().millisecondsSinceEpoch,
      );
    }
    await prefs.setInt(_keyXp, _totalXp);
  }
}

/// Helper data holder for evaluation context.
class _StatsSnapshot {
  final int totalListeningHours;
  final int totalPlays;
  final int uniqueTracksPlayed;
  final int favoritesCount;
  final int listeningDays;
  final int streakDays;
  final bool hasListenedAtNight;

  const _StatsSnapshot({
    required this.totalListeningHours,
    required this.totalPlays,
    required this.uniqueTracksPlayed,
    required this.favoritesCount,
    required this.listeningDays,
    required this.streakDays,
    required this.hasListenedAtNight,
  });
}
