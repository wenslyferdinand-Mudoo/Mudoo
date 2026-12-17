// cspell:disable
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'unified_audio_service.dart';
import '../utils/logger.dart';

/// ============================================================
/// SLEEP TIMER SERVICE — Mudoo Auto-Stop Engine
/// ============================================================
/// Singleton service managing automatic playback stop.
///
/// Features:
/// - Background-safe: Timer lives at service level, not UI level
/// - Configurable duration: minutes or seconds
/// - End-of-track mode: stops at end of current track
/// - Persistent: survives screen disposal and hot restart
/// - Reactive: ValueNotifiers for real-time UI countdown
///
/// Usage:
///   SleepTimerService().set(30);          // 30-minute timer
///   SleepTimerService().setSeconds(120);  // 2-minute timer
///   SleepTimerService().cancel();         // cancel active timer
/// ============================================================
class SleepTimerService {
  static final SleepTimerService _instance = SleepTimerService._internal();
  factory SleepTimerService() => _instance;
  SleepTimerService._internal();

  // ignore: prefer_constructors_over_static_methods
  static SleepTimerService get instance => SleepTimerService();

  // ── SharedPreferences keys ────────────────────────────────
  static const _kEndEpochMs = 'sleep_timer_end_epoch_ms';

  // ── Reactive state ────────────────────────────────────────
  /// Remaining seconds until stop. null = timer inactive.
  final ValueNotifier<int?> remainingSeconds = ValueNotifier(null);

  /// Whether a sleep timer is currently active.
  final ValueNotifier<bool> isActive = ValueNotifier(false);

  // ── Internal state ────────────────────────────────────────
  Timer? _ticker;
  int? _endEpochMs;

  // ── Lifecycle ─────────────────────────────────────────────

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final epoch = prefs.getInt(_kEndEpochMs);
      if (epoch != null) {
        final remaining = epoch - DateTime.now().millisecondsSinceEpoch;
        if (remaining > 1000) {
          // Resume countdown from persisted end-time
          _endEpochMs = epoch;
          _startTicker();
          Logger.info(
            'SleepTimerService resumed: ${(remaining / 1000).ceil()}s remaining',
          );
        } else {
          // Timer would have fired while app was closed — clear and stop
          await prefs.remove(_kEndEpochMs);
          await UnifiedAudioService.instance.pause();
          Logger.info('SleepTimerService: timer expired while app was closed');
        }
      } else {
        Logger.info('SleepTimerService initialized (no active timer)');
      }
    } catch (e) {
      Logger.error('SleepTimerService init error: $e');
    }
  }

  void dispose() {
    _ticker?.cancel();
    _ticker = null;
  }

  // ── Public API ────────────────────────────────────────────

  /// Set timer for [minutes] minutes. Persists to SharedPreferences.
  Future<void> set(int minutes) async {
    if (minutes <= 0) {
      cancel();
      return;
    }
    await setSeconds(minutes * 60);
  }

  /// Set timer for [seconds] seconds (used by end-of-track mode).
  Future<void> setSeconds(int seconds) async {
    if (seconds <= 0) {
      cancel();
      return;
    }
    cancel(persist: false);

    _endEpochMs = DateTime.now().millisecondsSinceEpoch + seconds * 1000;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kEndEpochMs, _endEpochMs!);
    } catch (e) {
      Logger.error('SleepTimerService persist error: $e');
    }

    _startTicker();
    Logger.info('SleepTimer set: ${seconds}s');
  }

  /// Cancel any active sleep timer.
  void cancel({bool persist = true}) {
    _ticker?.cancel();
    _ticker = null;
    _endEpochMs = null;
    remainingSeconds.value = null;
    isActive.value = false;

    if (persist) {
      _clearPersistence();
      Logger.info('SleepTimer cancelled');
    }
  }

  // ── Internal ──────────────────────────────────────────────

  void _startTicker() {
    _ticker?.cancel();
    isActive.value = true;
    _updateRemaining();

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateRemaining();
    });
  }

  void _updateRemaining() {
    if (_endEpochMs == null) return;
    final remaining =
        ((_endEpochMs! - DateTime.now().millisecondsSinceEpoch) / 1000).ceil();
    if (remaining > 0) {
      remainingSeconds.value = remaining;
    } else {
      _fire();
    }
  }

  void _clearPersistence() {
    SharedPreferences.getInstance()
        .then((p) => p.remove(_kEndEpochMs))
        .ignore();
  }

  Future<void> _fire() async {
    _ticker?.cancel();
    _ticker = null;
    _endEpochMs = null;
    remainingSeconds.value = null;
    isActive.value = false;

    try {
      await SharedPreferences.getInstance().then((p) => p.remove(_kEndEpochMs));
    } catch (_) {}

    try {
      await UnifiedAudioService.instance.pause();
      Logger.info('SleepTimer fired — playback paused');
    } catch (e) {
      Logger.error('SleepTimer fire error: $e');
    }
  }
}
