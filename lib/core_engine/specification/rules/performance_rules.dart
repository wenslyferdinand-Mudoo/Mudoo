import '../models/constraint.dart';
import '../models/performance_target.dart';

/// Performance Rules — runtime enforcement of Mudoo's performance targets.
/// Compares measured values against [MudooPerformanceTargets] and
/// returns [RuleResult] with the appropriate [RuleAction].
class PerformanceRules {
  // ── RAM Rule ──────────────────────────────────────────────

  /// Validate current RAM usage. Suspends background workflows above threshold.
  RuleResult validateRam(double ramMb) {
    const target = MudooPerformanceTargets.ramUsageMb;
    if (ramMb > target.targetValue) {
      return RuleResult.suspend(
        'RAM usage ${ramMb.toStringAsFixed(0)} MB exceeds '
        '${target.targetValue.toStringAsFixed(0)} MB target.',
        fix: 'Call orchestrator.reduceBackgroundWorkflows() to free memory.',
      );
    }
    return const RuleResult.pass();
  }

  // ── Battery Rule ──────────────────────────────────────────

  /// Validate battery level. Suspends low-priority workflows below 20%.
  RuleResult validateBattery(double batteryLevel) {
    const target = MudooPerformanceTargets.batterySuspendThreshold;
    if (batteryLevel < target.targetValue) {
      return RuleResult.suspend(
        'Battery at ${(batteryLevel * 100).toStringAsFixed(0)}% — '
        'below ${(target.targetValue * 100).toStringAsFixed(0)}% threshold.',
        fix: 'Pause low-priority workflows via scheduler.pauseLowPriority().',
      );
    }
    return const RuleResult.pass();
  }

  // ── Playback Priority Rule ────────────────────────────────

  /// Block heavy background analysis when audio is actively playing.
  RuleResult validatePlaybackPriority({required bool audioPlaying}) {
    if (audioPlaying) {
      return const RuleResult.suspend(
        'Audio is playing — heavy background analysis is blocked.',
        fix: 'Defer heavy workflows until playback stops.',
      );
    }
    return const RuleResult.pass();
  }

  // ── Startup Time Rule ─────────────────────────────────────

  /// Validate measured startup time against the 2s target.
  RuleResult validateStartupTime(double startupMs) {
    const target = MudooPerformanceTargets.startupTimeMs;
    if (!target.isMet(startupMs)) {
      return RuleResult.warn(
        'Startup time ${startupMs.toStringAsFixed(0)} ms exceeds '
        '${target.targetValue.toStringAsFixed(0)} ms target.',
      );
    }
    return const RuleResult.pass();
  }

  // ── Playback Latency Rule ─────────────────────────────────

  /// Validate audio playback latency against the 100ms target.
  RuleResult validatePlaybackLatency(double latencyMs) {
    const target = MudooPerformanceTargets.playbackLatencyMs;
    if (!target.isMet(latencyMs)) {
      return RuleResult.warn(
        'Playback latency ${latencyMs.toStringAsFixed(0)} ms exceeds '
        '${target.targetValue.toStringAsFixed(0)} ms target.',
      );
    }
    return const RuleResult.pass();
  }

  // ── Composite check ───────────────────────────────────────

  /// Run all performance checks at once and return failures.
  List<RuleResult> validateAll({
    double? ramMb,
    double? batteryLevel,
    bool? audioPlaying,
  }) {
    final results = <RuleResult>[];

    if (ramMb != null) {
      final r = validateRam(ramMb);
      if (!r.passed) results.add(r);
    }
    if (batteryLevel != null) {
      final r = validateBattery(batteryLevel);
      if (!r.passed) results.add(r);
    }
    if (audioPlaying != null) {
      final r = validatePlaybackPriority(audioPlaying: audioPlaying);
      if (!r.passed) results.add(r);
    }

    return results;
  }
}
