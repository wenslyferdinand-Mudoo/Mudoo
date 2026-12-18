// cspell:disable
import 'package:flutter/material.dart';
import '../../../core/services/equalizer_service.dart';
import '../../../ui/theme/app_theme.dart';
import '../../../ui/theme/theme_extensions.dart';

// ═══════════════════════════════════════════════════════════════════════════
// SHARED EQUALIZER WIDGETS
// ═══════════════════════════════════════════════════════════════════════════
// Widgets communs utilisés par EqualizerScreen (Principal) et
// EqualizerTab (Secondaire) pour assurer l'harmonie et éviter la duplication.

// ─────────────────────────────────────────────────────────────────────────────
// PALETTE PARTAGÉE
// ─────────────────────────────────────────────────────────────────────────────
const _kCyan = Color(0xFF00D4FF);
const _kPurple = MudooTheme.accent;
const _kOrange = Color(0xFFFF6B35);
const _kGreen = Color(0xFF00E676);

/// ============================================
/// PRESET SELECTOR WIDGET (Partagé)
/// ============================================
/// Sélecteur horizontal de préréglages avec animation.
class EqPresetSelector extends StatelessWidget {
  final EqualizerService eq;
  final VoidCallback onChanged;
  final bool compact;

  const EqPresetSelector({
    super.key,
    required this.eq,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: compact ? 34 : 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: EqualizerService.presetNames.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final name = EqualizerService.presetNames[i];
          final selected = eq.currentPreset == name;
          return _buildPresetChip(context, name, selected);
        },
      ),
    );
  }

  Widget _buildPresetChip(BuildContext context, String name, bool selected) {
    return GestureDetector(
      onTap: () {
        eq.applyPreset(name);
        onChanged();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 14,
          vertical: compact ? 6 : 8,
        ),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [_kPurple, _kCyan],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: selected ? null : context.adaptiveSurface,
          borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
          border: Border.all(
            color: selected ? Colors.transparent : context.adaptiveOutline,
            width: 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: _kPurple.withValues(alpha: 0.4),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ]
              : [],
        ),
        child: Text(
          name,
          style: TextStyle(
            color: selected ? context.adaptiveText : context.adaptiveMutedText,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: compact ? 12 : 13,
          ),
        ),
      ),
    );
  }
}

/// ============================================
/// EQ BAND SLIDER (Partagé)
/// ============================================
/// Slider vertical pour une bande d'égalisation.
class EqBandSlider extends StatelessWidget {
  final String label;
  final double gain;
  final bool enabled;
  final Color color;
  final ValueChanged<double> onChanged;
  final VoidCallback? onChangeEnd;
  final bool compact;

  const EqBandSlider({
    super.key,
    required this.label,
    required this.gain,
    required this.enabled,
    required this.color,
    required this.onChanged,
    this.onChangeEnd,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final thumbRadius = compact ? 6.0 : 8.0;

    return Column(
      children: [
        // Value display
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '${gain.toStringAsFixed(1)}dB',
            style: TextStyle(
              color: color,
              fontSize: compact ? 10 : 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Vertical Slider — Expanded absorbs the height left by the badge and
        // label so the column can never overflow its bounded parent.
        Expanded(
          child: SizedBox(
            width: compact ? 32 : 40,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: compact ? 3 : 4,
                thumbShape: RoundSliderThumbShape(
                  enabledThumbRadius: thumbRadius,
                ),
                overlayShape: RoundSliderOverlayShape(
                  overlayRadius: thumbRadius * 2,
                ),
                trackShape: const RectangularSliderTrackShape(),
              ),
              child: RotatedBox(
                quarterTurns: 3,
                child: Slider(
                  value: gain,
                  min: -15,
                  max: 15,
                  divisions: 30,
                  activeColor: color,
                  inactiveColor: context.adaptiveOutline,
                  onChanged: enabled ? onChanged : null,
                  onChangeEnd: (_) => onChangeEnd?.call(),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Frequency label
        Text(
          label,
          style: TextStyle(
            color: context.adaptiveMutedText,
            fontSize: compact ? 10 : 12,
          ),
        ),
      ],
    );
  }
}

/// ============================================
/// 5-BAND EQ CONTAINER (Partagé)
/// ============================================
/// Conteneur avec les 5 sliders de bandes.
class EqFiveBand extends StatelessWidget {
  final EqualizerService eq;
  final VoidCallback onChanged;
  final bool compact;

  const EqFiveBand({
    super.key,
    required this.eq,
    required this.onChanged,
    this.compact = false,
  });

  static const List<Color> _bandColors = [
    _kPurple,
    _kCyan,
    _kGreen,
    _kOrange,
    Color(0xFFE040FB),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: compact ? 200.0 : 230.0,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: context.adaptiveOutline, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.generate(5, (i) {
          return EqBandSlider(
            label: EqualizerService.bandLabels[i],
            gain: eq.bandGains[i],
            enabled: eq.enabled,
            color: _bandColors[i],
            onChanged: (v) {
              eq.bandGains[i] = v;
              eq.markCustom();
              onChanged();
            },
            onChangeEnd: () => eq.save(),
            compact: compact,
          );
        }),
      ),
    );
  }
}

/// ============================================
/// EFFECT SLIDER WIDGET (Partagé)
/// ============================================
/// Slider horizontal pour un effet (Bass, Virtualizer, etc.)
class EqEffectSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final IconData icon;
  final Color color;
  final ValueChanged<double> onChanged;
  final VoidCallback? onChangeEnd;
  final bool enabled;

  const EqEffectSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.icon,
    required this.color,
    required this.onChanged,
    this.onChangeEnd,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: context.adaptiveText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: 100,
            activeColor: color,
            inactiveColor: context.adaptiveOutline,
            onChanged: enabled ? onChanged : null,
            onChangeEnd: (_) => onChangeEnd?.call(),
          ),
        ),
        SizedBox(
          width: 45,
          child: Text(
            '${value.toInt()}%',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

/// ============================================
/// VOLUME SLIDER WIDGET (Partagé)
/// ============================================
class EqVolumeSlider extends StatelessWidget {
  final EqualizerService eq;
  final VoidCallback onChanged;

  const EqVolumeSlider({super.key, required this.eq, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _kGreen.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
              ),
              child: const Icon(
                Icons.volume_up_rounded,
                color: _kGreen,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Volume',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: context.adaptiveText,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _kGreen.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
              ),
              child: Text(
                '${eq.volume.round()}%',
                style: const TextStyle(
                  color: _kGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: _kGreen,
            inactiveTrackColor: _kGreen.withValues(alpha: 0.15),
            thumbColor: _kGreen,
            overlayColor: _kGreen.withValues(alpha: 0.15),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            trackHeight: 6,
          ),
          child: Slider(
            value: eq.volume,
            min: 0,
            max: 100,
            onChanged: eq.enabled
                ? (v) {
                    eq.volume = v;
                    onChanged();
                  }
                : null,
            onChangeEnd: (_) => eq.save(),
          ),
        ),
      ],
    );
  }
}

/// ============================================
/// REVERB DROPDOWN WIDGET (Partagé)
/// ============================================
class EqReverbDropdown extends StatelessWidget {
  final EqualizerService eq;
  final VoidCallback onChanged;

  const EqReverbDropdown({
    super.key,
    required this.eq,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: context.adaptiveOutline, width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _kPurple.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
            ),
            child: const Icon(
              Icons.spatial_audio_rounded,
              color: _kPurple,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Réverbe',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: context.adaptiveText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          DropdownButton<String>(
            value: eq.reverbPreset,
            dropdownColor: context.adaptiveSurfaceElevated,
            underline: const SizedBox(),
            icon: const Icon(Icons.arrow_drop_down_rounded, color: _kPurple),
            style: TextStyle(
              color: context.adaptiveText,
              fontWeight: FontWeight.w600,
            ),
            items: EqualizerService.reverbOptions.map((r) {
              return DropdownMenuItem(
                value: r,
                child: Text(r, style: TextStyle(color: context.adaptiveText)),
              );
            }).toList(),
            onChanged: eq.enabled
                ? (v) {
                    eq.reverbPreset = v!;
                    onChanged();
                    eq.save();
                  }
                : null,
          ),
        ],
      ),
    );
  }
}

/// ============================================
/// AMPLIFIER TOGGLE WIDGET (Partagé)
/// ============================================
class EqAmplifierToggle extends StatelessWidget {
  final EqualizerService eq;
  final VoidCallback onChanged;

  const EqAmplifierToggle({
    super.key,
    required this.eq,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: eq.amplifierEnabled
            ? _kOrange.withValues(alpha: 0.08)
            : context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(
          color: eq.amplifierEnabled
              ? _kOrange.withValues(alpha: 0.4)
              : context.adaptiveOutline,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _kOrange.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
            ),
            child: const Icon(Icons.bolt_rounded, color: _kOrange, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Amplificateur',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: context.adaptiveText,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Booste le signal audio global',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.adaptiveMutedText,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: eq.amplifierEnabled,
            onChanged: eq.enabled
                ? (v) {
                    eq.amplifierEnabled = v;
                    onChanged();
                    eq.save();
                  }
                : null,
            activeThumbColor: _kOrange,
            activeTrackColor: _kOrange.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}

/// ============================================
/// EQ CURVE VISUALIZATION (Partagé)
/// ============================================
class EqCurveVisualization extends StatelessWidget {
  final EqualizerService eq;
  final double height;

  const EqCurveVisualization({super.key, required this.eq, this.height = 90});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: _kCyan.withValues(alpha: 0.2), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        child: CustomPaint(
          painter: _EqCurvePainter(
            gains: eq.bandGains,
            enabled: eq.enabled,
            color: _kCyan,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// ============================================
/// CUSTOM PAINTER POUR LA COURBE EQ
/// ============================================
class _EqCurvePainter extends CustomPainter {
  final List<double> gains;
  final bool enabled;
  final Color color;

  _EqCurvePainter({
    required this.gains,
    required this.enabled,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!enabled) return;

    final paint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0.05)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();
    final fillPath = Path();

    // Points de contrôle basés sur les gains des 5 bandes
    final points = <Offset>[];
    final bandCount = gains.length;

    for (int i = 0; i < bandCount; i++) {
      final x = size.width * (i / (bandCount - 1));
      // Normaliser le gain de [-15, 15] à [height, 0]
      final normalizedGain = (gains[i] + 15) / 30; // 0 à 1
      final y = size.height * (1 - normalizedGain);
      points.add(Offset(x, y));
    }

    if (points.isEmpty) return;

    // Dessiner la courbe lissée
    fillPath.moveTo(0, size.height);
    fillPath.lineTo(points.first.dx, points.first.dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;

      fillPath.quadraticBezierTo(p0.dx, p0.dy, midX, (p0.dy + p1.dy) / 2);
      fillPath.quadraticBezierTo(midX, (p0.dy + p1.dy) / 2, p1.dx, p1.dy);
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    // Répéter pour le contour
    path.moveTo(points.first.dx, points.first.dy);
    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;

      path.quadraticBezierTo(p0.dx, p0.dy, midX, (p0.dy + p1.dy) / 2);
      path.quadraticBezierTo(midX, (p0.dy + p1.dy) / 2, p1.dx, p1.dy);
    }

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);

    // Dessiner les points
    final pointPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (final point in points) {
      canvas.drawCircle(point, 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============================================
/// HEADER AVEC TOGGLE (Partagé)
/// ============================================
class EqHeader extends StatelessWidget {
  final EqualizerService eq;
  final VoidCallback onToggle;
  final VoidCallback onReset;

  const EqHeader({
    super.key,
    required this.eq,
    required this.onToggle,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: eq.enabled ? _kCyan : context.adaptiveMutedText,
            boxShadow: eq.enabled
                ? [
                    BoxShadow(
                      color: _kCyan.withValues(alpha: 0.5),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ]
                : [],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Égaliseur',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: context.adaptiveText,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Switch.adaptive(
          value: eq.enabled,
          onChanged: (_) => onToggle(),
          activeThumbColor: _kCyan,
          activeTrackColor: _kCyan.withValues(alpha: 0.3),
        ),
        IconButton(
          onPressed: onReset,
          icon: Icon(Icons.refresh_rounded, color: context.adaptiveMutedText),
          tooltip: 'Réinitialiser',
        ),
      ],
    );
  }
}
