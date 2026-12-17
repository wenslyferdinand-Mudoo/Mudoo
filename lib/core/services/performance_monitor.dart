// cspell:disable
import 'dart:io';

import '../logger.dart';

/// ================================================================
/// PERFORMANCE MONITOR SERVICE
///
/// Performance Profiling — Axis 3
///
/// Lightweight singleton that tracks:
///   - Startup time  : checkpoints from init_start to first_frame
///   - Memory RSS    : current process memory via ProcessInfo
///   - Audio latency : time from play() call to first position > 0
///
/// Usage:
///   PerformanceMonitorService().mark('init_start');
///   // ... later ...
///   PerformanceMonitorService().mark('init_done');
///   print(PerformanceMonitorService().report);
/// ================================================================
class PerformanceMonitorService {
  static final PerformanceMonitorService _instance =
      PerformanceMonitorService._internal();
  factory PerformanceMonitorService() => _instance;
  PerformanceMonitorService._internal() {
    _stopwatch.start();
  }

  final _stopwatch   = Stopwatch();
  final _checkpoints = <String, int>{};

  // Audio latency tracking
  int? _playCallMs;
  int? _firstPositionMs;

  // ── Checkpoints ──────────────────────────────────────────

  /// Records a named checkpoint at the current elapsed time.
  void mark(String label) {
    final ms = _stopwatch.elapsedMilliseconds;
    _checkpoints[label] = ms;
    Logger.info('PERF [$label] +${ms}ms');
  }

  /// Returns elapsed ms between two checkpoints, or null if either missing.
  int? elapsed(String fromLabel, String toLabel) {
    final a = _checkpoints[fromLabel];
    final b = _checkpoints[toLabel];
    if (a == null || b == null) return null;
    return b - a;
  }

  /// Total startup duration: init_start → init_done.
  int? get startupMs => elapsed('init_start', 'init_done');

  /// Duration from first_frame mark to now.
  int? get timeSinceFirstFrame {
    final ff = _checkpoints['first_frame'];
    if (ff == null) return null;
    return _stopwatch.elapsedMilliseconds - ff;
  }

  // ── Audio latency ────────────────────────────────────────

  /// Call immediately before triggering playback.
  void markPlayCall() => _playCallMs = _stopwatch.elapsedMilliseconds;

  /// Call when position first exceeds zero (audio actually started).
  void markFirstAudioFrame() {
    if (_playCallMs == null) return;
    _firstPositionMs = _stopwatch.elapsedMilliseconds;
    final latency = _firstPositionMs! - _playCallMs!;
    Logger.info('PERF [audio_latency] ${latency}ms');
  }

  /// Measured audio pipeline latency in ms (null if not yet measured).
  int? get audioLatencyMs {
    if (_playCallMs == null || _firstPositionMs == null) return null;
    return _firstPositionMs! - _playCallMs!;
  }

  // ── Memory ───────────────────────────────────────────────

  /// Current process RSS memory in megabytes.
  double get memoryMb {
    try {
      return ProcessInfo.currentRss / (1024 * 1024);
    } catch (_) {
      return 0;
    }
  }

  // ── Report ───────────────────────────────────────────────

  /// Full text report for logging / debug screen.
  String get report {
    final sb = StringBuffer()
      ..writeln('╔═══════════════════════════════')
      ..writeln('║  MUDOO PERFORMANCE REPORT')
      ..writeln('╠═══════════════════════════════');

    if (_checkpoints.isNotEmpty) {
      sb.writeln('║  Checkpoints:');
      for (final e in _checkpoints.entries) {
        sb.writeln('║    ${e.key.padRight(22)}: ${e.value}ms');
      }
    }

    final su = startupMs;
    if (su != null) sb.writeln('║  Startup total          : ${su}ms');

    final al = audioLatencyMs;
    if (al != null) sb.writeln('║  Audio latency          : ${al}ms');

    sb
      ..writeln('║  RAM (RSS)              : ${memoryMb.toStringAsFixed(1)} MB')
      ..writeln('╚═══════════════════════════════');
    return sb.toString();
  }

  /// Resets all measurements (useful between test runs).
  void reset() {
    _checkpoints.clear();
    _playCallMs      = null;
    _firstPositionMs = null;
    _stopwatch
      ..reset()
      ..start();
  }
}
