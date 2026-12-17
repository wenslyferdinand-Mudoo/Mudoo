import 'package:flutter/foundation.dart';
import '../models/user_profile.dart';
import '../core/database/mudoo_persistence_store.dart';
import '../utils/logger.dart';

/// ============================================================
/// USER PROFILE SERVICE — Auto-save, ValueNotifier, Singleton
/// ============================================================
/// Single source of truth for the current user profile.
/// Every mutation is immediately persisted to the canonical local settings store.
/// UI should observe [current] via ValueListenableBuilder.
/// ============================================================
class UserProfileService {
  static final UserProfileService _instance = UserProfileService._internal();
  factory UserProfileService() => _instance;
  UserProfileService._internal();

  // ignore: prefer_constructors_over_static_methods
  static UserProfileService get instance => UserProfileService();

  final ValueNotifier<UserProfile?> current = ValueNotifier<UserProfile?>(null);
  static const String _bioPreferenceKey = 'user_profile_bio';

  bool _initialized = false;
  bool get isInitialized => _initialized;

  // ── Lifecycle ─────────────────────────────────────────────

  /// Load from the canonical local settings store on startup. Call after DatabaseService.initialize().
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final raw = await MudooPersistenceStore.instance.getCurrentUser();
      if (raw != null) {
        current.value = UserProfile.fromMap(raw);
      }
      _initialized = true;
      Logger.info(
        'UserProfileService initialized — profile: ${current.value?.displayName}',
      );
    } catch (e) {
      Logger.error('UserProfileService init error: $e');
      _initialized = true;
    }
  }

  // ── Write (auto-save) ─────────────────────────────────────

  /// Set or replace the entire profile. AUTO-SAVES immediately.
  Future<void> setProfile(UserProfile profile) async {
    current.value = profile;
    await _persist(profile);
  }

  /// Update display name. AUTO-SAVES immediately.
  Future<void> updateName(String name) async {
    final existing = _ensureProfile();
    final updated = existing.copyWith(name: name);
    current.value = updated;
    await _persist(updated);
  }

  /// Update email. AUTO-SAVES immediately.
  Future<void> updateEmail(String email) async {
    final existing = _ensureProfile();
    final updated = existing.copyWith(email: email);
    current.value = updated;
    await _persist(updated);
  }

  /// Update avatar path. AUTO-SAVES immediately.
  Future<void> updateAvatar(String avatarPath) async {
    final existing = _ensureProfile();
    final updated = existing.copyWith(avatarPath: avatarPath);
    current.value = updated;
    await _persist(updated);
  }

  /// Update bio text persisted in DB preferences.
  Future<void> updateBio(String? bio) async {
    final normalized = bio?.trim();
    try {
      if (normalized == null || normalized.isEmpty) {
        await MudooPersistenceStore.instance.deleteDbPreference(_bioPreferenceKey);
      } else {
        await MudooPersistenceStore.instance.setDbPreference(_bioPreferenceKey, normalized);
      }
    } catch (e) {
      Logger.error('UserProfileService.updateBio error: $e');
    }
  }

  /// Read persisted bio text from DB preferences.
  Future<String?> getBio() async {
    try {
      final value = await MudooPersistenceStore.instance.getDbPreference<String>(
        _bioPreferenceKey,
      );
      final normalized = value?.trim();
      return (normalized == null || normalized.isEmpty) ? null : normalized;
    } catch (e) {
      Logger.error('UserProfileService.getBio error: $e');
      return null;
    }
  }

  /// Clear user data (logout). Also removes from the canonical local settings store.
  Future<void> clearProfile() async {
    final id = current.value?.id;
    current.value = null;
    await MudooPersistenceStore.instance.deleteDbPreference(_bioPreferenceKey);
    if (id != null) {
      await MudooPersistenceStore.instance.deleteUser(id);
    }
    Logger.info('UserProfileService: profile cleared');
  }

  // ── Read ──────────────────────────────────────────────────

  UserProfile? get profile => current.value;
  String get displayName => current.value?.displayName ?? 'Mudoo User';
  bool get hasProfile => current.value != null;

  // ── Internal ──────────────────────────────────────────────

  Future<void> _persist(UserProfile profile) async {
    try {
      await MudooPersistenceStore.instance.upsertUser(profile.toMap());
      Logger.debug('UserProfile persisted: ${profile.id}');
    } catch (e) {
      Logger.error('UserProfile persist error: $e');
    }
  }

  UserProfile _ensureProfile() {
    if (current.value != null) return current.value!;
    // Create a guest profile if none exists
    final guest = UserProfile(
      id: 'local_user',
      name: 'Mudoo User',
      createdAt: DateTime.now(),
    );
    current.value = guest;
    return guest;
  }
}
