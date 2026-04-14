// cspell:disable
/// ============================================================
/// DURATION EXTENSIONS — Formatting helpers for audio playback
/// ============================================================
extension DurationFormatting on Duration {
  /// "3:45" or "1:03:45" for durations >= 1 hour.
  String get mmss {
    if (isNegative) return '0:00';
    final h = inHours;
    final m = inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0
        ? '$h:$m:$s'
        : '$m:$s'; // h is simple identifier, no braces needed
  }

  /// "3 min 45 s" long-form.
  String get longForm {
    if (isNegative) return '0 s';
    final m = inMinutes.remainder(60);
    final s = inSeconds.remainder(60);
    if (inHours > 0) return '$inHours h $m min';
    if (m > 0) return '$m min $s s';
    return '$s s';
  }

  /// Progress ratio in [0, 1] relative to [total].
  double progressOf(Duration total) {
    if (total.inMilliseconds <= 0) return 0.0;
    return (inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
  }

  /// Remaining time: [total] - this.
  Duration remainingFrom(Duration total) => total - this;

  /// True if this duration is longer than 5 minutes.
  bool get isLongTrack => this >= const Duration(minutes: 5);

  /// True if this duration is 0 or negative.
  bool get isEmpty => inMilliseconds <= 0;
}
