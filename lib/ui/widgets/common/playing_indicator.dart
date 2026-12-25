import 'package:flutter/material.dart';

import '../../../models/track_entity.dart';
import '../../../services/unified_audio_service.dart';

/// Animated equalizer bars shown while a track is playing.
///
/// Direct port of Mudoo-Web `AudioEqualizerBars`
/// (src/components/AudioEqualizerBars.tsx) and its `mudoo-eq-*` keyframes:
/// 4 bottom-anchored bars, each with its own scaleY stop sequence, period,
/// and fastOutSlowIn easing (cubic-bezier(0.4, 0, 0.2, 1)).
class PlayingBarsIndicator extends StatefulWidget {
  const PlayingBarsIndicator({
    super.key,
    this.color = const Color(0xFF6C5CE7),
    this.colors,
    this.height = 14,
    this.barWidth = 2.5,
    this.gap = 2.0,
    this.animate = true,
  });

  /// Single bar color — web 'violet'/'brand'/'white' variants.
  /// Ignored for bars that have an entry in [colors].
  final Color color;

  /// Optional per-bar colors — web 'multi' palette
  /// (e.g. cyan, white, violet, white). Shorter lists fall back to [color].
  final List<Color>? colors;

  /// Max bar height (web: xs=12, sm=14, md=20).
  final double height;
  final double barWidth;
  final double gap;

  /// When false the bars render frozen at rest height (paused state).
  final bool animate;

  @override
  State<PlayingBarsIndicator> createState() => _PlayingBarsIndicatorState();
}

class _PlayingBarsIndicatorState extends State<PlayingBarsIndicator>
    with SingleTickerProviderStateMixin {
  // Exact LCM of the four bar periods (850/650/750/900 ms) so the combined
  // pattern loops seamlessly.
  static const int _loopMs = 994500;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _loopMs),
    );
    if (widget.animate) _controller.repeat();
  }

  @override
  void didUpdateWidget(PlayingBarsIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: widget.barWidth * 4 + widget.gap * 3,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _PlayingBarsPainter(
            timeSec: _controller.value * _loopMs / 1000,
            color: widget.color,
            colors: widget.colors,
            barWidth: widget.barWidth,
            gap: widget.gap,
            animate: widget.animate,
          ),
        ),
      ),
    );
  }
}

class _PlayingBarsPainter extends CustomPainter {
  _PlayingBarsPainter({
    required this.timeSec,
    required this.color,
    required this.colors,
    required this.barWidth,
    required this.gap,
    required this.animate,
  });

  final double timeSec;
  final Color color;
  final List<Color>? colors;
  final double barWidth;
  final double gap;
  final bool animate;

  // Web keyframes — scaleY at 0% / 25% / 50% / 75% / 100%.
  static const _periodsSec = [0.85, 0.65, 0.75, 0.9];
  static const _stops = [
    [0.20, 0.85, 0.35, 1.00, 0.20],
    [0.90, 0.30, 1.00, 0.45, 0.90],
    [0.35, 1.00, 0.50, 0.85, 0.35],
    [0.75, 0.25, 0.95, 0.40, 0.75],
  ];

  double _scaleAt(int bar, double phase) {
    final stops = _stops[bar];
    final segment = (phase * 4).floor().clamp(0, 3);
    final local = phase * 4 - segment;
    final eased = Curves.fastOutSlowIn.transform(local);
    return stops[segment] + (stops[segment + 1] - stops[segment]) * eased;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = barWidth;
    for (var i = 0; i < 4; i++) {
      final phase = animate ? (timeSec / _periodsSec[i]) % 1.0 : 0.0;
      final barHeight = size.height * _scaleAt(i, phase);
      final x = i * (barWidth + gap) + barWidth / 2;
      paint.color = (colors != null && i < colors!.length) ? colors![i] : color;
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x, size.height - barHeight),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PlayingBarsPainter oldDelegate) => true;
}

/// Dark scrim + animated equalizer bars overlaid on a track's artwork
/// while that track is the player's current track.
///
/// Renders nothing when another track (or none) is loaded, so it can sit
/// permanently in a `Stack` above the artwork. The bars animate while
/// playback runs and freeze at rest height when paused — the same visual
/// contract as the library track tiles.
class CurrentTrackPlayingOverlay extends StatelessWidget {
  const CurrentTrackPlayingOverlay({
    super.key,
    required this.trackId,
    this.barColor = Colors.white,
    this.scrimColor = const Color(0x99000000),
    this.height = 13,
    this.barWidth = 2.5,
    this.gap = 2.0,
    this.multiColor = true,
  });

  /// Track this overlay reacts to.
  final String trackId;
  final Color barColor;

  /// Scrim painted over the artwork so the bars stay readable —
  /// web reference: `bg-black/60` (Mudoo-Web TrackArtwork overlay).
  final Color scrimColor;
  final double height;
  final double barWidth;
  final double gap;

  /// Web 'multi' bar palette (cyan, white, violet, white) — the default
  /// for artwork overlays; set false for a single-color [barColor].
  final bool multiColor;

  // Mudoo-Web AudioEqualizerBars 'multi' palette.
  static const _multiColors = [
    Color(0xFF22D3EE), // cyan
    Colors.white,
    Color(0xFF8B5CF6), // violet
    Colors.white,
  ];

  @override
  Widget build(BuildContext context) {
    // The audio service is absent in widget tests and during the very
    // first startup frames — the indicator simply stays hidden then.
    if (!UnifiedAudioService.isInitialized) return const SizedBox.shrink();
    return ValueListenableBuilder<TrackEntity?>(
      valueListenable: UnifiedAudioService.instance.currentTrack,
      builder: (context, current, _) {
        if (current?.id != trackId) return const SizedBox.shrink();
        return Container(
          color: scrimColor,
          // Web reference: bars bottom-anchored with a small bottom
          // inset (`items-end justify-center pb-2`), not centered.
          padding: const EdgeInsets.only(bottom: 5),
          alignment: Alignment.bottomCenter,
          child: ValueListenableBuilder<bool>(
            valueListenable: UnifiedAudioService.instance.isPlaying,
            builder: (context, playing, _) => PlayingBarsIndicator(
              color: barColor,
              colors: multiColor ? _multiColors : null,
              height: height,
              barWidth: barWidth,
              gap: gap,
              animate: playing,
            ),
          ),
        );
      },
    );
  }
}

/// Animated equalizer bars shown while any of [trackIds] is the player's
/// current track — the playlist-level « something from this playlist is
/// playing » cue.
///
/// Renders [inactive] when none of the ids is current, which lets callers
/// swap a playlist's icon/letter for the bars without wiring the player
/// listeners themselves.
class PlaylistMembershipBars extends StatelessWidget {
  const PlaylistMembershipBars({
    super.key,
    required this.trackIds,
    required this.inactive,
    this.color = Colors.white,
    this.height = 16,
    this.barWidth = 3.0,
    this.gap = 2.5,
  });

  /// Ids of the tracks belonging to the playlist.
  final Set<String> trackIds;

  /// Rendered when no member track is the current one.
  final Widget inactive;

  final Color color;
  final double height;
  final double barWidth;
  final double gap;

  @override
  Widget build(BuildContext context) {
    // The audio service is absent in widget tests and during the very
    // first startup frames — the inactive content is rendered then.
    if (!UnifiedAudioService.isInitialized) return inactive;
    return ValueListenableBuilder<TrackEntity?>(
      valueListenable: UnifiedAudioService.instance.currentTrack,
      builder: (context, current, _) {
        final active = current != null && trackIds.contains(current.id);
        if (!active) return inactive;
        return Center(
          child: ValueListenableBuilder<bool>(
            valueListenable: UnifiedAudioService.instance.isPlaying,
            builder: (context, playing, _) => PlayingBarsIndicator(
              color: color,
              height: height,
              barWidth: barWidth,
              gap: gap,
              animate: playing,
            ),
          ),
        );
      },
    );
  }
}
