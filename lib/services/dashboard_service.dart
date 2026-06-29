// cspell:disable
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/logger.dart';
import '../services/unified_audio_service.dart';

// ============================================================
// DASHBOARD DATA MODEL
// ============================================================

class DashboardData {
  final int totalListeningMs;
  final int totalPlays;
  final int currentStreak;
  final int sessionsCount;

  const DashboardData({
    required this.totalListeningMs,
    required this.totalPlays,
    required this.currentStreak,
    required this.sessionsCount,
  });

  static const DashboardData empty = DashboardData(
    totalListeningMs: 0,
    totalPlays: 0,
    currentStreak: 0,
    sessionsCount: 0,
  );

  /// e.g. "2h 34m" or "47m"
  String get formattedListeningTime {
    final totalMinutes = totalListeningMs ~/ 60000;
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    return '${m}m';
  }

  DashboardData copyWith({
    int? totalListeningMs,
    int? totalPlays,
    int? currentStreak,
    int? sessionsCount,
  }) => DashboardData(
    totalListeningMs: totalListeningMs ?? this.totalListeningMs,
    totalPlays: totalPlays ?? this.totalPlays,
    currentStreak: currentStreak ?? this.currentStreak,
    sessionsCount: sessionsCount ?? this.sessionsCount,
  );
}

// ============================================================
// DASHBOARD SERVICE — Intelligent stats engine
// ============================================================
// Tracks in real-time:
//   • Listening time  — accumulated from position deltas
//   • Daily streak    — consecutive days with listening
//   • Sessions count  — distinct listening sessions
//
// Architecture:
//   UnifiedAudioService (listen-only via ValueNotifier)
//     ↓
//   DashboardService (accumulate + persist)
//     ↓ StreamController.broadcast()
//   dashboardProvider (Riverpod)
//     ↓
//   HomeScreen._buildDashboardStats()
//
// Auto-init: triggered by InitializationManager step 11.6
// Local DB sync: SharedPreferences (offline-first)
// ============================================================

class DashboardService {
  static final DashboardService _instance = DashboardService._internal();
  factory DashboardService() => _instance;
  DashboardService._internal();

  // ── SharedPreferences keys ─────────────────────────────────
  static const String _keyTotalMs = 'mudoo_dash_total_ms';
  static const String _keyDates = 'mudoo_dash_dates';
  static const String _keySessions = 'mudoo_dash_sessions';
  static const String _keyLastSession = 'mudoo_dash_last_session_ms';
  static const String _keyNightPlay = 'mudoo_dash_night';

  // ── Thresholds ─────────────────────────────────────────────
  static const Duration _sessionGap = Duration(minutes: 30);
  static const Duration _persistEvery = Duration(seconds: 30);
  static const Duration _maxDelta = Duration(seconds: 3);

  // ── Reactive stream ────────────────────────────────────────
  final StreamController<void> _changes = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;

  // ── State ──────────────────────────────────────────────────
  int _totalListeningMs = 0;
  int _sessionsCount = 0;
  int _lastSessionMs = 0;
  final Set<String> _activityDates = {};

  Duration _lastPosition = Duration.zero;
  bool _wasPlaying = false;
  bool _hasNightPlay = false;
  DateTime _lastPersist = DateTime(1970);
  bool _initialized = false;

  late final VoidCallback _playListener;
  late final VoidCallback _posListener;
  late final VoidCallback _trackListener;

  // ── Lifecycle ──────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;
    if (!UnifiedAudioService.isInitialized) {
      Logger.error('DashboardService: UnifiedAudioService not ready');
      return;
    }
    try {
      await _loadFromPrefs();

      final audio = UnifiedAudioService.instance;
      _playListener = _onPlayChanged;
      _posListener = _onPositionChanged;
      _trackListener = _onTrackChanged;

      audio.isPlaying.addListener(_playListener);
      audio.position.addListener(_posListener);
      audio.currentTrack.addListener(_trackListener);

      _lastPosition = audio.position.value;
      _wasPlaying = audio.isPlaying.value;

      _initialized = true;
      Logger.info(
        'DashboardService initialized '
        '($formattedListeningTime, streak: $currentStreak, '
        'sessions: $_sessionsCount)',
      );
    } catch (e) {
      Logger.error('DashboardService init error: $e');
    }
  }

  void dispose() {
    if (!_initialized) return;
    final audio = UnifiedAudioService.instance;
    audio.isPlaying.removeListener(_playListener);
    audio.position.removeListener(_posListener);
    audio.currentTrack.removeListener(_trackListener);
    _flushNow().ignore();
    _initialized = false;
  }

  // ── Listeners ──────────────────────────────────────────────

  void _onPlayChanged() {
    final audio = UnifiedAudioService.instance;
    final playing = audio.isPlaying.value;

    if (playing && !_wasPlaying) {
      // ── Playback started ─────────────────────────────────
      final now = DateTime.now().millisecondsSinceEpoch;
      final gap = now - _lastSessionMs;
      if (_lastSessionMs == 0 || gap > _sessionGap.inMilliseconds) {
        _sessionsCount++;
      }
      _lastSessionMs = now;
      _markDailyActivity();
      // Detect night listening (00:00–03:59)
      final hour = DateTime.now().hour;
      if (hour < 4 && !_hasNightPlay) {
        _hasNightPlay = true;
        _flushIfDue();
      }
      _notifyChange();
    } else if (!playing && _wasPlaying) {
      // ── Playback stopped ─────────────────────────────────
      _flushIfDue();
      _notifyChange();
    }

    _wasPlaying = playing;
    _lastPosition = audio.position.value;
  }

  void _onPositionChanged() {
    if (!_wasPlaying) return;

    final newPos = UnifiedAudioService.instance.position.value;
    final delta = newPos - _lastPosition;

    // Count only small, forward deltas (filters seeks and jumps)
    if (delta > Duration.zero && delta < _maxDelta) {
      _totalListeningMs += delta.inMilliseconds;
      _flushIfDue();
      _notifyChange();
    }
    _lastPosition = newPos;
  }

  void _onTrackChanged() {
    _lastPosition = Duration.zero;
    if (_wasPlaying) _markDailyActivity();
  }

  // ── Business logic ─────────────────────────────────────────

  void _markDailyActivity() {
    final key = _dateKey(DateTime.now());
    if (_activityDates.add(key)) {
      // Trim to max 366 entries (1 year)
      if (_activityDates.length > 366) {
        final sorted = _activityDates.toList()..sort();
        _activityDates.removeAll(sorted.take(sorted.length - 366).toList());
      }
      _flushIfDue();
      _notifyChange();
    }
  }

  // ── Public getters ─────────────────────────────────────────

  int get totalListeningMs => _totalListeningMs;
  int get sessionsCount => _sessionsCount;
  int get activityDaysCount => _activityDates.length;
  bool get hasListenedAtNight => _hasNightPlay;

  /// Returns 7 values (Mon–Sun of current ISO week), 1.0 = listened that day.
  List<double> get weeklyActivityLast7Days {
    final today = DateTime.now();
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return List.generate(7, (i) {
      final day = monday.add(Duration(days: i));
      return _activityDates.contains(_dateKey(day)) ? 1.0 : 0.0;
    });
  }

  String get formattedListeningTime {
    final totalMinutes = _totalListeningMs ~/ 60000;
    final h = totalMinutes ~/ 60;
    final m = totalMinutes % 60;
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    return '${m}m';
  }

  int get currentStreak {
    if (_activityDates.isEmpty) return 0;

    final today = _dateKey(DateTime.now());
    final yesterday = _dateKey(
      DateTime.now().subtract(const Duration(days: 1)),
    );

    // Streak must include today or yesterday
    if (!_activityDates.contains(today) &&
        !_activityDates.contains(yesterday)) {
      return 0;
    }

    var checkDate = _activityDates.contains(today)
        ? DateTime.now()
        : DateTime.now().subtract(const Duration(days: 1));
    var streak = 0;

    while (_activityDates.contains(_dateKey(checkDate))) {
      streak++;
      checkDate = checkDate.subtract(const Duration(days: 1));
    }
    return streak;
  }

  // ── Persistence ────────────────────────────────────────────

  void _flushIfDue() {
    final now = DateTime.now();
    if (now.difference(_lastPersist) >= _persistEvery) {
      _lastPersist = now;
      _flushNow().ignore();
    }
  }

  Future<void> _flushNow() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyTotalMs, _totalListeningMs);
      await prefs.setInt(_keySessions, _sessionsCount);
      await prefs.setInt(_keyLastSession, _lastSessionMs);
      await prefs.setBool(_keyNightPlay, _hasNightPlay);
      await prefs.setString(_keyDates, jsonEncode(_activityDates.toList()));
    } catch (e) {
      Logger.error('DashboardService flush error: $e');
    }
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _totalListeningMs = prefs.getInt(_keyTotalMs) ?? 0;
      _sessionsCount = prefs.getInt(_keySessions) ?? 0;
      _lastSessionMs = prefs.getInt(_keyLastSession) ?? 0;
      _hasNightPlay = prefs.getBool(_keyNightPlay) ?? false;

      final raw = prefs.getString(_keyDates);
      if (raw != null) {
        final list = (jsonDecode(raw) as List<dynamic>).cast<String>();
        _activityDates.addAll(list);
      }
    } catch (e) {
      Logger.error('DashboardService load error: $e');
    }
  }

  // ── Helpers ────────────────────────────────────────────────

  String _dateKey(DateTime dt) =>
      '${dt.year}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';

  void _notifyChange() {
    if (!_changes.isClosed) _changes.add(null);
  }
}
