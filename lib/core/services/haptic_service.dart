import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../logger.dart';

/// ============================================
/// HAPTIC SERVICE — Mudoo
/// ============================================
/// Retour tactile et sonore centralisé.
/// Respecte les préférences utilisateur (activé / désactivé).

enum HapticType {
  /// Tap léger — navigation, liste, items
  light,

  /// Tap moyen — actions importantes (play/pause, like)
  medium,

  /// Tap fort — actions critiques (supprimer, confirmer)
  heavy,

  /// Clic sélection — toggles, checkboxes, radio
  selection,

  /// Erreur / avertissement
  error,

  /// Succès
  success,
}

class HapticService {
  static final HapticService _instance = HapticService._internal();
  factory HapticService() => _instance;
  HapticService._internal();

  static const _keyHapticEnabled = 'mudoo_haptic_enabled';
  static const _keySoundEnabled = 'mudoo_sound_enabled';

  bool _hapticEnabled = true;
  bool _soundEnabled = true;

  bool get isHapticEnabled => _hapticEnabled;
  bool get isSoundEnabled => _soundEnabled;

  // ──────────────────────────────────────────
  // INITIALISATION
  // ──────────────────────────────────────────

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _hapticEnabled = prefs.getBool(_keyHapticEnabled) ?? true;
      _soundEnabled = prefs.getBool(_keySoundEnabled) ?? true;
    } catch (e) {
      Logger.error('HapticService init error: $e');
    }
  }

  // ──────────────────────────────────────────
  // PRÉFÉRENCES
  // ──────────────────────────────────────────

  Future<void> setHapticEnabled(bool enabled) async {
    _hapticEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyHapticEnabled, enabled);
    } catch (_) {}
  }

  Future<void> setSoundEnabled(bool enabled) async {
    _soundEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keySoundEnabled, enabled);
    } catch (_) {}
  }

  // ──────────────────────────────────────────
  // VIBRATION / HAPTIC
  // ──────────────────────────────────────────

  Future<void> feedback(HapticType type) async {
    if (!_hapticEnabled) return;
    try {
      switch (type) {
        case HapticType.light:
          await HapticFeedback.lightImpact();
        case HapticType.medium:
          await HapticFeedback.mediumImpact();
        case HapticType.heavy:
          await HapticFeedback.heavyImpact();
        case HapticType.selection:
          await HapticFeedback.selectionClick();
        case HapticType.error:
          await HapticFeedback.vibrate();
        case HapticType.success:
          await HapticFeedback.mediumImpact();
      }
    } catch (_) {}
  }

  // ──────────────────────────────────────────
  // SON SYSTÈME
  // ──────────────────────────────────────────

  Future<void> playSound(SystemSoundType sound) async {
    if (!_soundEnabled) return;
    try {
      await SystemSound.play(sound);
    } catch (_) {}
  }

  // ──────────────────────────────────────────
  // COMBINAISONS PRÊTES À L'EMPLOI
  // ──────────────────────────────────────────

  /// Tap standard — navigation, boutons UI, liste
  Future<void> tap() => feedback(HapticType.light);

  /// Light impact — for melody haptics
  Future<void> light() => feedback(HapticType.light);

  /// Tap action — play/pause, like, confirmer
  Future<void> action() => feedback(HapticType.medium);

  /// Tap fort — supprimer, reset, bouton destructeur
  Future<void> destructive() => feedback(HapticType.heavy);

  /// Toggle/switch ON
  Future<void> toggleOn() async {
    await feedback(HapticType.selection);
    await playSound(SystemSoundType.click);
  }

  /// Toggle/switch OFF
  Future<void> toggleOff() => feedback(HapticType.selection);

  /// Erreur — permission refusée, action échouée
  Future<void> error() => feedback(HapticType.error);

  /// Succès — scan terminé, sauvegarde OK
  Future<void> success() => feedback(HapticType.success);

  /// Long press — maintien d'un bouton, glissement
  Future<void> longPress() => feedback(HapticType.heavy);

  /// Avertissement — doublon détecté, fichier manquant
  Future<void> warning() async {
    await feedback(HapticType.medium);
    await Future.delayed(const Duration(milliseconds: 80));
    await feedback(HapticType.medium);
  }

  /// Double vibration rapide — changement de piste, notification
  Future<void> doubleTap() async {
    await feedback(HapticType.light);
    await Future.delayed(const Duration(milliseconds: 60));
    await feedback(HapticType.light);
  }

  /// Réinitialiser les préférences aux valeurs par défaut
  Future<void> resetDefaults() async {
    await setHapticEnabled(true);
    await setSoundEnabled(true);
  }
}
