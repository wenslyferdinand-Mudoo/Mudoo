import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// ============================================
/// HIVE DATABASE SERVICE - Lightweight Storage
/// ============================================
/// Stockage rapide pour:
/// - Favoris
/// - Historique de lecture
/// - Préférences utilisateur
/// - Cache de métadonnées

class HiveDatabaseService {
  static final HiveDatabaseService _instance = HiveDatabaseService._internal();
  factory HiveDatabaseService() => _instance;
  HiveDatabaseService._internal();

  bool _isInitialized = false;

  // Box names
  static const String _favoritesBox = 'favorites';
  static const String _historyBox = 'history';
  static const String _preferencesBox = 'preferences';
  static const String _statsBox = 'stats';
  static const String _cacheBox = 'cache';

  /// Initialiser Hive
  Future<void> initialize() async {
    if (_isInitialized) return;

    await Hive.initFlutter();

    // Ouvrir les boxes
    await Hive.openBox<String>(
      _favoritesBox,
    ); // Stocke les IDs de chansons favoris
    await Hive.openBox<Map>(_historyBox); // Historique de lecture
    await Hive.openBox<dynamic>(_preferencesBox); // Préférences
    await Hive.openBox<int>(_statsBox); // Statistiques (playCount)
    await Hive.openBox<dynamic>(_cacheBox); // Cache général

    _isInitialized = true;
  }

  // ==========================================
  // FAVORIS
  // ==========================================

  /// Ajouter aux favoris
  Future<void> addToFavorites(String songId) async {
    final box = Hive.box<String>(_favoritesBox);
    await box.put(songId, songId);
  }

  /// Retirer des favoris
  Future<void> removeFromFavorites(String songId) async {
    final box = Hive.box<String>(_favoritesBox);
    await box.delete(songId);
  }

  /// Vérifier si favori
  bool isFavorite(String songId) {
    final box = Hive.box<String>(_favoritesBox);
    return box.containsKey(songId);
  }

  /// Obtenir tous les favoris
  List<String> getFavorites() {
    final box = Hive.box<String>(_favoritesBox);
    return box.values.toList();
  }

  // ==========================================
  // HISTORIQUE
  // ==========================================

  /// Ajouter une entrée d'historique
  Future<void> addToHistory(String songId, {DateTime? playedAt}) async {
    final box = Hive.box<Map>(_historyBox);
    final entry = {
      'songId': songId,
      'playedAt': (playedAt ?? DateTime.now()).toIso8601String(),
    };
    await box.add(entry);
  }

  /// Obtenir l'historique récent
  List<Map> getRecentHistory({int limit = 50}) {
    final box = Hive.box<Map>(_historyBox);
    final entries = box.values.toList().reversed.take(limit).toList();
    return entries;
  }

  /// Effacer l'historique
  Future<void> clearHistory() async {
    final box = Hive.box<Map>(_historyBox);
    await box.clear();
  }

  // ==========================================
  // STATISTIQUES
  // ==========================================

  /// Incrémenter le compteur de lectures
  Future<int> incrementPlayCount(String songId) async {
    final box = Hive.box<int>(_statsBox);
    final currentCount = box.get(songId) ?? 0;
    final newCount = currentCount + 1;
    await box.put(songId, newCount);
    return newCount;
  }

  /// Obtenir le nombre de lectures
  int getPlayCount(String songId) {
    final box = Hive.box<int>(_statsBox);
    return box.get(songId) ?? 0;
  }

  /// Obtenir les chansons les plus jouées
  List<MapEntry<dynamic, int>> getTopPlayed({int limit = 10}) {
    final box = Hive.box<int>(_statsBox);
    final entries = box.toMap().entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(limit).toList();
  }

  // ==========================================
  // PRÉFÉRENCES
  // ==========================================

  /// Définir une préférence
  Future<void> setPreference(String key, dynamic value) async {
    final box = Hive.box<dynamic>(_preferencesBox);
    await box.put(key, value);
  }

  /// Obtenir une préférence
  T? getPreference<T>(String key, {T? defaultValue}) {
    final box = Hive.box<dynamic>(_preferencesBox);
    final value = box.get(key);
    return value ?? defaultValue;
  }

  /// Supprimer une préférence
  Future<void> removePreference(String key) async {
    final box = Hive.box<dynamic>(_preferencesBox);
    await box.delete(key);
  }

  // ==========================================
  // CACHE
  // ==========================================

  /// Mettre en cache
  Future<void> setCache(String key, dynamic value, {Duration? expiry}) async {
    final box = Hive.box<dynamic>(_cacheBox);
    final entry = {
      'value': value,
      'expiry': expiry != null
          ? DateTime.now().add(expiry).toIso8601String()
          : null,
    };
    await box.put(key, entry);
  }

  /// Obtenir du cache
  dynamic getCache(String key) {
    final box = Hive.box<dynamic>(_cacheBox);
    final entry = box.get(key);
    if (entry == null) return null;

    final expiry = entry['expiry'];
    if (expiry != null) {
      final expiryDate = DateTime.parse(expiry);
      if (DateTime.now().isAfter(expiryDate)) {
        box.delete(key);
        return null;
      }
    }

    return entry['value'];
  }

  /// Nettoyer le cache expiré
  Future<void> cleanExpiredCache() async {
    final box = Hive.box<dynamic>(_cacheBox);
    final keysToDelete = <dynamic>[];

    for (final key in box.keys) {
      final entry = box.get(key);
      if (entry != null && entry['expiry'] != null) {
        final expiryDate = DateTime.parse(entry['expiry']);
        if (DateTime.now().isAfter(expiryDate)) {
          keysToDelete.add(key);
        }
      }
    }

    for (final key in keysToDelete) {
      await box.delete(key);
    }
  }

  // ==========================================
  // UTILITAIRES
  // ==========================================

  /// Effacer toutes les données
  Future<void> clearAll() async {
    await Hive.box<String>(_favoritesBox).clear();
    await Hive.box<Map>(_historyBox).clear();
    await Hive.box<dynamic>(_preferencesBox).clear();
    await Hive.box<int>(_statsBox).clear();
    await Hive.box<dynamic>(_cacheBox).clear();
  }

  /// Obtenir des statistiques de la base
  Map<String, int> getStats() {
    return {
      'favorites': Hive.box<String>(_favoritesBox).length,
      'history': Hive.box<Map>(_historyBox).length,
      'preferences': Hive.box<dynamic>(_preferencesBox).length,
      'playCounts': Hive.box<int>(_statsBox).length,
      'cache': Hive.box<dynamic>(_cacheBox).length,
    };
  }
}
