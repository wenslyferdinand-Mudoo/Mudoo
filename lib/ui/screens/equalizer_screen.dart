// cspell:disable
import 'package:flutter/material.dart';
import '../../core/services/equalizer_service.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import '../widgets/common/equalizer_widgets.dart';

/// ============================================
/// EQUALIZER PRINCIPAL — Mudoo Audio Enhancement
/// ============================================
/// Interface complète et unifiée pour l'égaliseur.
///
/// FONCTIONNALITÉS COMPLÈTES:
/// - 5 bandes d'égalisation avec visualisation de courbe
/// - Préréglages (Normal, Pop, Rock, Jazz, etc.)
/// - Bass Boost et Virtualizer 3D
/// - Réverbération (6 types)
/// - Contrôle de volume intégré
/// - Amplificateur audio
/// - Toggle On/Off global
///
/// Ce widget utilise les composants partagés pour assurer
/// l'harmonie avec l'égaliseur secondaire (EqualizerTab).

class EqualizerScreen extends StatefulWidget {
  const EqualizerScreen({super.key});

  @override
  State<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends State<EqualizerScreen> {
  final EqualizerService _eq = EqualizerService();
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    await _eq.load();
    if (mounted) setState(() => _loaded = true);
  }

  void _saveAndRefresh(VoidCallback fn) {
    setState(fn);
    _eq.save();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (!_loaded) {
      return Scaffold(
        backgroundColor: context.adaptiveBackground,
        body: const Center(
          child: CircularProgressIndicator(color: MudooTheme.accent),
        ),
      );
    }

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          l10n.equalizerMain,
          style: TextStyle(
            color: context.adaptiveText,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.adaptiveText),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header avec toggle et reset
            EqHeader(
              eq: _eq,
              onToggle: () => _saveAndRefresh(() => _eq.enabled = !_eq.enabled),
              onReset: () => _saveAndRefresh(_eq.reset),
            ),

            const SizedBox(height: 24),

            // Sélecteur de préréglages
            EqPresetSelector(eq: _eq, onChanged: () => _saveAndRefresh(() {})),

            const SizedBox(height: 24),

            // Visualisation de la courbe EQ
            EqCurveVisualization(eq: _eq, height: 100),

            const SizedBox(height: 16),

            // 5 bandes d'égalisation
            EqFiveBand(eq: _eq, onChanged: () => setState(() {})),

            const SizedBox(height: 24),

            // Effets: Bass Boost et Virtualizer
            _buildEffectsSection(l10n),

            const SizedBox(height: 16),

            // Réverbération
            EqReverbDropdown(eq: _eq, onChanged: () => setState(() {})),

            const SizedBox(height: 16),

            // Volume
            EqVolumeSlider(eq: _eq, onChanged: () => setState(() {})),

            const SizedBox(height: 16),

            // Amplificateur
            EqAmplifierToggle(eq: _eq, onChanged: () => setState(() {})),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildEffectsSection(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: context.adaptiveOutline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.audioEffects,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: context.adaptiveText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          EqEffectSlider(
            label: l10n.bassBoost,
            value: _eq.bassBoost,
            min: 0,
            max: 100,
            icon: Icons.speaker,
            color: const Color(0xFFFF6B35),
            onChanged: (v) => setState(() => _eq.bassBoost = v),
            onChangeEnd: () => _eq.save(),
            enabled: _eq.enabled,
          ),
          const SizedBox(height: 12),
          EqEffectSlider(
            label: '${l10n.virtualizer} 3D',
            value: _eq.virtualizer,
            min: 0,
            max: 100,
            icon: Icons.surround_sound,
            color: const Color(0xFF00D4FF),
            onChanged: (v) => setState(() => _eq.virtualizer = v),
            onChangeEnd: () => _eq.save(),
            enabled: _eq.enabled,
          ),
        ],
      ),
    );
  }
}
