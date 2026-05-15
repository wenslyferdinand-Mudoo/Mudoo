// cspell:disable
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ============================================
/// EQUALIZER SERVICE — MUDOO
/// ============================================
/// Gestion de l'état EQ, presets et persistence.
/// Singleton — utilisé par EqualizerTab.

class EqualizerService {
  static final EqualizerService _instance = EqualizerService._internal();
  factory EqualizerService() => _instance;
  EqualizerService._internal();

  // ---- State ----
  bool enabled = true;
  String currentPreset = 'Custom';

  /// 5 bandes : 60Hz, 230Hz, 910Hz, 3.6kHz, 14kHz — range [-15, +15] dB
  List<double> bandGains = [0, 0, 0, 0, 0];
  double bassBoost = 0; // 0 – 100
  double virtualizer = 0; // 0 – 100
  double volume = 75; // 0 – 100
  bool amplifierEnabled = false;
  String reverbPreset = 'None';

  // ValueNotifier pour l'état enabled
  final ValueNotifier<bool> isEnabledNotifier = ValueNotifier<bool>(true);

  // ---- Band labels ----
  static const List<String> bandLabels = [
    '60Hz',
    '230Hz',
    '910Hz',
    '3.6kHz',
    '14kHz',
  ];

  // ---- Reverb options ----
  static const List<String> reverbOptions = [
    'None',
    'Small Room',
    'Large Room',
    'Hall',
    'Cathedral',
    'Stadium',
  ];

  // ---- Presets ----
  static const Map<String, List<double>> presets = {
    'Normal': [0, 0, 0, 0, 0],
    'Custom': [0, 0, 0, 0, 0],
    'Pop': [-1, 3, 5, 3, -1],
    'Rock': [5, 3, -1, 3, 5],
    'Jazz': [4, 2, -1, 2, 4],
    'Hip-Hop': [5, 4, 1, 3, 2],
    'Dance': [6, 4, 1, 0, -2],
    'Classical': [5, 3, -2, 3, 4],
    'Electronic': [4, 3, 0, 3, 4],
    'Acoustic': [3, 2, 2, 3, 2],
    'Bass Boost': [10, 7, 2, 0, -1],
    'Treble': [-2, -1, 0, 4, 7],
  };

  static const List<String> presetNames = [
    'Custom',
    'Normal',
    'Pop',
    'Rock',
    'Jazz',
    'Hip-Hop',
    'Dance',
    'Classical',
    'Electronic',
    'Acoustic',
    'Bass Boost',
    'Treble',
  ];

  // ---- Persistence ----
  static const _kEnabled = 'eq_enabled';
  static const _kPreset = 'eq_preset';
  static const _kBands = 'eq_bands';
  static const _kBass = 'eq_bass';
  static const _kVirt = 'eq_virt';
  static const _kVolume = 'eq_volume';
  static const _kAmp = 'eq_amp';
  static const _kReverb = 'eq_reverb';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    enabled = prefs.getBool(_kEnabled) ?? true;
    currentPreset = prefs.getString(_kPreset) ?? 'Custom';
    bassBoost = prefs.getDouble(_kBass) ?? 0;
    virtualizer = prefs.getDouble(_kVirt) ?? 0;
    volume = prefs.getDouble(_kVolume) ?? 75;
    amplifierEnabled = prefs.getBool(_kAmp) ?? false;
    reverbPreset = prefs.getString(_kReverb) ?? 'None';

    final raw = prefs.getStringList(_kBands);
    if (raw != null && raw.length == 5) {
      bandGains = raw.map(double.parse).toList();
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, enabled);
    await prefs.setString(_kPreset, currentPreset);
    await prefs.setDouble(_kBass, bassBoost);
    await prefs.setDouble(_kVirt, virtualizer);
    await prefs.setDouble(_kVolume, volume);
    await prefs.setBool(_kAmp, amplifierEnabled);
    await prefs.setString(_kReverb, reverbPreset);
    await prefs.setStringList(
      _kBands,
      bandGains.map((v) => v.toString()).toList(),
    );
  }

  /// Apply a named preset and auto-save.
  Future<void> applyPreset(String name) async {
    if (presets.containsKey(name)) {
      currentPreset = name;
      bandGains = List<double>.from(presets[name]!);
    }
    await save();
  }

  /// Call after manually adjusting a band to mark as Custom and auto-save.
  Future<void> markCustom() async {
    currentPreset = 'Custom';
    await save();
  }

  /// Activer/désactiver l'égaliseur
  Future<void> setEnabled(bool value) async {
    enabled = value;
    isEnabledNotifier.value = value;
    await save();
  }

  /// Reset to defaults and auto-save.
  Future<void> reset() async {
    bandGains = [0, 0, 0, 0, 0];
    bassBoost = 0;
    virtualizer = 0;
    volume = 75;
    reverbPreset = 'None';
    currentPreset = 'Normal';
    amplifierEnabled = false;
    await save();
  }
}
