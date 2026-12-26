import 'dart:convert';

import 'database_service.dart';

/// Compatibility facade for application services that need persistence.
///
/// All writes are delegated to the canonical MudooDatabase and its existing
/// tables. This class does not open a second database or change the schema.
class MudooPersistenceStore {
  MudooPersistenceStore._();

  static final MudooPersistenceStore instance = MudooPersistenceStore._();

  static const String _profileSettingKey = 'mudoo_user_profile_v1';

  final MudooDatabase _database = MudooDatabase.instance;

  Future<void> recordPlaybackEvent({
    required String trackId,
    required int durationPlayedMs,
  }) {
    return _database.recordPlayEvent(
      trackId: trackId,
      durationListenedMs: durationPlayedMs,
    );
  }

  /// Confirmed playback start — increments the SQLite « Écoutes »
  /// counter atomically. Never call this for a failed load.
  Future<void> recordPlayStart({required String trackId}) {
    return _database.recordPlayStart(trackId: trackId);
  }

  /// Finished listening session with the duration ACTUALLY listened.
  Future<bool> recordListeningSession({
    required String trackId,
    required int listenedMs,
    double? completionPercentage,
  }) {
    return _database.recordListeningSession(
      trackId: trackId,
      durationListenedMs: listenedMs,
      completionPercentage: completionPercentage,
    );
  }

  Future<void> addFavorite(String trackId) {
    return _database.setFavorite(trackId, favorite: true);
  }

  Future<void> removeFavorite(String trackId) {
    return _database.setFavorite(trackId, favorite: false);
  }

  Future<void> setDbPreference(String key, Object value) {
    return _database.setSetting(key, value);
  }

  Future<T?> getDbPreference<T>(String key) async {
    final value = await _database.getSetting(key);
    if (value == null) return null;

    if (T == String) return value as T;
    if (T == bool) {
      if (value == 'true') return true as T;
      if (value == 'false') return false as T;
      throw FormatException('Invalid boolean preference: $key');
    }
    if (T == int) return int.parse(value) as T;
    if (T == double) return double.parse(value) as T;

    throw UnsupportedError('Unsupported preference type: $T');
  }

  Future<void> deleteDbPreference(String key) async {
    await _database.deleteSetting(key);
  }

  /// The current profile is stored as JSON in the existing settings table.
  /// This avoids introducing a new users table or a schema migration.
  Future<Map<String, dynamic>?> getCurrentUser() async {
    final encoded = await _database.getSetting(_profileSettingKey);
    if (encoded == null || encoded.isEmpty) return null;

    final decoded = jsonDecode(encoded);
    if (decoded is! Map) {
      throw const FormatException('Stored user profile is not a JSON object');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<void> upsertUser(Map<String, dynamic> profile) async {
    final id = profile['id'];
    if (id is! String || id.isEmpty) {
      throw ArgumentError.value(id, 'profile.id', 'Must be a non-empty string');
    }
    await _database.setSetting(_profileSettingKey, jsonEncode(profile));
  }

  Future<void> deleteUser(String id) async {
    final current = await getCurrentUser();
    if (current?['id'] == id) {
      await _database.deleteSetting(_profileSettingKey);
    }
  }
}
