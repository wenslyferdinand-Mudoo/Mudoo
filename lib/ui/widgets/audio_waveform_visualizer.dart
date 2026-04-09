// cspell:disable
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/unified_audio_service.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// AUDIO WAVEFORM VISUALIZER - Mudoo
/// ============================================
/// Visualiseur audio Canvas personnalisé (sans audio_waveforms)
/// Génère une forme d'onde stylisée basée sur la position de lecture

class AudioWaveformVisualizer extends ConsumerStatefulWidget {
  final Color waveColor;
  final Color backgroundColor;
  final double height;

  const AudioWaveformVisualizer({
    super.key,
    this.waveColor = Colors.white,
    this.backgroundColor = Colors.transparent,
    this.height = 100,
  });

  @override
  ConsumerState<AudioWaveformVisualizer> createState() =>
      _AudioWaveformVisualizerState();
}

class _AudioWaveformVisualizerState
    extends ConsumerState<AudioWaveformVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  List<double> _waveformBars = [];
  double _progress = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    )..repeat();
    _generateWaveform();
    _listenToTrackChanges();
  }

  void _listenToTrackChanges() {
    if (!UnifiedAudioService.isInitialized) return;
    UnifiedAudioService.instance.currentTrack.addListener(_onTrackChanged);
  }

  void _onTrackChanged() {
    _generateWaveform();
  }

  void _generateWaveform() {
    final rng = math.Random(DateTime.now().millisecondsSinceEpoch);
    _waveformBars = List.generate(60, (_) => 0.15 + rng.nextDouble() * 0.85);
    if (mounted) setState(() {});
  }

  void _updateProgress() {
    if (!UnifiedAudioService.isInitialized) return;
    final svc = UnifiedAudioService.instance;
    final dur = svc.duration.value;
    final pos = svc.position.value;
    if (dur.inMilliseconds > 0) {
      _progress = (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0);
    }
  }

  @override
  void dispose() {
    if (UnifiedAudioService.isInitialized) {
      UnifiedAudioService.instance.currentTrack.removeListener(_onTrackChanged);
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        _updateProgress();
        return GestureDetector(
          onTapDown: (details) {
            final box = context.findRenderObject() as RenderBox?;
            if (box == null) return;
            final tapX = details.localPosition.dx;
            final fraction = (tapX / box.size.width).clamp(0.0, 1.0);
            if (!UnifiedAudioService.isInitialized) return;
            final dur = UnifiedAudioService.instance.duration.value;
            if (dur.inMilliseconds > 0) {
              UnifiedAudioService.instance.seek(
                Duration(milliseconds: (fraction * dur.inMilliseconds).round()),
              );
            }
          },
          child: CustomPaint(
            size: Size(double.infinity, widget.height),
            painter: _WaveformPainter(
              bars: _waveformBars,
              progress: _progress,
              liveColor: widget.waveColor,
              fixedColor: widget.waveColor.withAlpha(100),
              seekLineColor: MudooTheme.accent,
            ),
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> bars;
  final double progress;
  final Color liveColor;
  final Color fixedColor;
  final Color seekLineColor;

  _WaveformPainter({
    required this.bars,
    required this.progress,
    required this.liveColor,
    required this.fixedColor,
    required this.seekLineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    final barWidth = size.width / bars.length;
    final gap = barWidth * 0.25;
    final w = barWidth - gap;
    final seekX = progress * size.width;

    for (int i = 0; i < bars.length; i++) {
      final x = i * barWidth + gap / 2;
      final h = bars[i] * size.height * 0.9;
      final y = (size.height - h) / 2;
      final isPlayed = x + w <= seekX;

      final paint = Paint()
        ..color = isPlayed ? liveColor : fixedColor
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          const Radius.circular(2),
        ),
        paint,
      );
    }

    // Seek line
    final seekPaint = Paint()
      ..color = seekLineColor
      ..strokeWidth = 2;
    canvas.drawLine(Offset(seekX, 0), Offset(seekX, size.height), seekPaint);
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter old) =>
      old.progress != progress || old.bars != bars;
}

/// ============================================
/// REALTIME WAVE BAR VISUALIZER
/// ============================================
/// Visualiseur de barres réactif au son en temps réel

class RealtimeWaveBarVisualizer extends StatefulWidget {
  final List<double> frequencyData;
  final Color barColor;
  final double height;
  final int barCount;

  const RealtimeWaveBarVisualizer({
    super.key,
    required this.frequencyData,
    this.barColor = Colors.white,
    this.height = 60,
    this.barCount = 20,
  });

  @override
  State<RealtimeWaveBarVisualizer> createState() =>
      _RealtimeWaveBarVisualizerState();
}

class _RealtimeWaveBarVisualizerState extends State<RealtimeWaveBarVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Container(
          height: widget.height,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(widget.barCount, (index) {
              // Obtenir la valeur de fréquence correspondante
              final dataIndex =
                  (index * widget.frequencyData.length / widget.barCount)
                      .floor();
              final value =
                  widget.frequencyData.isNotEmpty &&
                      dataIndex < widget.frequencyData.length
                  ? widget.frequencyData[dataIndex]
                  : 0.0;

              // Animation de hauteur
              final height = (value * widget.height).clamp(4.0, widget.height);

              return AnimatedContainer(
                duration: const Duration(milliseconds: 50),
                width:
                    (MediaQuery.of(context).size.width - 40) /
                    widget.barCount *
                    0.7,
                height: height,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [widget.barColor.withAlpha(100), widget.barColor],
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}
