// cspell:disable
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/services/equalizer_service.dart';
import '../../localization/app_localizations.dart';
import '../theme/theme_extensions.dart';
import '../widgets/common/equalizer_widgets.dart';

/// ============================================
/// ÉGALISEUR SECONDAIRE — Mudoo Profile Tab
/// ============================================
/// Version compacte de l'égaliseur pour le profil.
///
/// FONCTIONNALITÉS ESSENTIELLES:
/// - Toggle On/Off rapide
/// - Préréglages rapides
/// - Visualisation de la courbe EQ
/// - Bass Boost et Virtualizer (knobs rotatifs)
/// - Réverbération
/// - Volume
/// - Amplificateur
///
/// Synchronisé avec l'égaliseur principal via EqualizerService.

class EqualizerTab extends StatefulWidget {
  const EqualizerTab({super.key});

  @override
  State<EqualizerTab> createState() => _EqualizerTabState();
}

class _EqualizerTabState extends State<EqualizerTab>
    with TickerProviderStateMixin {
  final _eq = EqualizerService();
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  bool _loaded = false;

  // ─────────────────────────────────────────────
  // PALETTE LOCALE
  // ─────────────────────────────────────────────
  static const _kCyan = Color(0xFF00D4FF);
  static const _kOrange = Color(0xFFFF6B35);

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    await _eq.load();
    if (mounted) setState(() => _loaded = true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _saveAndRefresh(VoidCallback fn) {
    setState(fn);
    _eq.save();
  }

  void _reset() {
    _saveAndRefresh(_eq.reset);
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.equalizerReset),
        backgroundColor: context.adaptiveSurface,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (!_loaded) {
      return const Center(child: CircularProgressIndicator(color: _kCyan));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context, l10n),
          const SizedBox(height: 16),
          // Préréglages compact (widget partagé)
          EqPresetSelector(
            eq: _eq,
            onChanged: () => _saveAndRefresh(() {}),
            compact: true,
          ),
          const SizedBox(height: 20),
          // Courbe EQ (widget partagé)
          EqCurveVisualization(eq: _eq, height: 80),
          const SizedBox(height: 16),
          // 5 bandes compact (widget partagé)
          EqFiveBand(eq: _eq, onChanged: () => setState(() {}), compact: true),
          const SizedBox(height: 24),
          // Knobs Bass/Virtualizer (spécifique secondaire)
          _buildKnobsRow(context, l10n),
          const SizedBox(height: 24),
          // Réverbération (widget partagé)
          EqReverbDropdown(eq: _eq, onChanged: () => setState(() {})),
          const SizedBox(height: 24),
          // Volume (widget partagé)
          EqVolumeSlider(eq: _eq, onChanged: () => setState(() {})),
          const SizedBox(height: 24),
          // Amplificateur (widget partagé)
          EqAmplifierToggle(eq: _eq, onChanged: () => setState(() {})),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // HEADER
  // ─────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, AppLocalizations l10n) {
    return Row(
      children: [
        AnimatedBuilder(
          animation: _pulseAnim,
          builder: (_, __) => Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _eq.enabled ? _kCyan : context.adaptiveMutedText,
              boxShadow: _eq.enabled
                  ? [
                      BoxShadow(
                        color: _kCyan.withValues(alpha: _pulseAnim.value),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ]
                  : [],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            l10n.equalizer,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: context.adaptiveText,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
        ),
        // Enable toggle
        Switch.adaptive(
          value: _eq.enabled,
          onChanged: (v) => _saveAndRefresh(() => _eq.enabled = v),
          activeThumbColor: _kCyan,
          activeTrackColor: _kCyan.withValues(alpha: 0.3),
        ),
        // Reset
        IconButton(
          onPressed: _reset,
          icon: Icon(Icons.refresh_rounded, color: context.adaptiveMutedText),
          tooltip: l10n.reset,
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // KNOBS (Bass + Virtualizer)
  // ─────────────────────────────────────────────
  Widget _buildKnobsRow(BuildContext context, AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(
          child: _RotaryKnob(
            label: l10n.bassBoost,
            value: _eq.bassBoost,
            color: _kOrange,
            enabled: _eq.enabled,
            onChanged: (v) => _saveAndRefresh(() => _eq.bassBoost = v),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: _RotaryKnob(
            label: l10n.virtualizer,
            value: _eq.virtualizer,
            color: _kCyan,
            enabled: _eq.enabled,
            onChanged: (v) => _saveAndRefresh(() => _eq.virtualizer = v),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// ROTARY KNOB WIDGET (Spécifique au secondaire)
// ═══════════════════════════════════════════════════════════════════════════
class _RotaryKnob extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final bool enabled;
  final ValueChanged<double> onChanged;

  const _RotaryKnob({
    required this.label,
    required this.value,
    required this.color,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Knob container
        Container(
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [context.adaptiveSurface, context.adaptiveBackground],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(2, 4),
              ),
            ],
          ),
          child: Center(
            child: GestureDetector(
              onPanUpdate: enabled
                  ? (d) {
                      final delta = d.delta.dy;
                      double newVal = value - delta * 0.5;
                      newVal = newVal.clamp(0.0, 100.0);
                      onChanged(newVal);
                    }
                  : null,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: enabled
                        ? color.withValues(alpha: 0.6)
                        : context.adaptiveOutline,
                    width: 3,
                  ),
                ),
                child: CustomPaint(
                  painter: _KnobPainter(
                    value: value,
                    color: color,
                    enabled: enabled,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Label
        Text(
          label,
          style: TextStyle(
            color: context.adaptiveMutedText,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        // Value
        Text(
          '${value.toInt()}%',
          style: TextStyle(
            color: enabled ? color : context.adaptiveMutedText,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _KnobPainter extends CustomPainter {
  final double value;
  final Color color;
  final bool enabled;

  _KnobPainter({
    required this.value,
    required this.color,
    required this.enabled,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!enabled) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    // Background arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * 0.8,
      math.pi * 1.4,
      false,
      paint,
    );

    // Active arc
    final activePaint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final sweepAngle = (value / 100) * math.pi * 1.4;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * 0.8,
      sweepAngle,
      false,
      activePaint,
    );

    // Knob indicator
    final indicatorAngle = math.pi * 0.8 + sweepAngle;
    final indicatorX = center.dx + radius * math.cos(indicatorAngle);
    final indicatorY = center.dy + radius * math.sin(indicatorAngle);

    final indicatorPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(indicatorX, indicatorY), 5, indicatorPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
