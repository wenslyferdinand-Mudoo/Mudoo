import 'package:flutter/material.dart';

/// Text that scrolls right-to-left in a seamless loop when it overflows
/// its available width — falls back to an ellipsized [Text] when it fits.
class MarqueeText extends StatefulWidget {
  const MarqueeText(
    this.text, {
    super.key,
    this.style,
    this.gap = 48,
    this.pixelsPerSecond = 40,
  });

  final String text;
  final TextStyle? style;

  /// Blank space between the end of one copy and the start of the next.
  final double gap;

  /// Scroll speed in logical pixels per second.
  final double pixelsPerSecond;

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _cycleWidth = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scheduleRestart(double cycleWidth) {
    _cycleWidth = cycleWidth;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller.duration = Duration(
        milliseconds: (cycleWidth / widget.pixelsPerSecond * 1000).round(),
      );
      _controller.repeat();
    });
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? DefaultTextStyle.of(context).style;
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: 1,
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();

        if (painter.width <= constraints.maxWidth) {
          if (_controller.isAnimating) _controller.stop();
          return Text(
            widget.text,
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
        }

        final cycle = painter.width + widget.gap;
        if ((cycle - _cycleWidth).abs() > 0.5 || !_controller.isAnimating) {
          _scheduleRestart(cycle);
        }

        // La hauteur doit être bornée explicitement : dans une Row les
        // enfants reçoivent une contrainte de hauteur non bornée et
        // l'OverflowBox (qui cherche à être aussi grand que possible)
        // deviendrait infini en hauteur.
        return SizedBox(
          height: painter.height,
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return OverflowBox(
                  alignment: Alignment.centerLeft,
                  maxWidth: double.infinity,
                  child: Transform.translate(
                    offset: Offset(-_controller.value * cycle, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(widget.text, style: style, maxLines: 1),
                        SizedBox(width: widget.gap),
                        Text(widget.text, style: style, maxLines: 1),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
