import 'dart:convert';

import 'package:flutter/foundation.dart';
import '../models/user_profile.dart';
import '../core/database/database_service.dart';
import '../utils/logger.dart';

/// ============================================================
/// USER PROFILE SERVICE — Auto-save, ValueNotifier, Singleton
/// ============================================================
/// The local profile is stored as a JSON value in MudooDatabase's
/// existing settings table. This avoids introducing a second SQLite
/// database or requiring a schema migration for a single local profile.
/// ============================================================
class UserProfileService {
  static final UserProfileService _instance = UserProfileService._internal();
  factory UserProfileService() => _instance;
  UserProfileService._internal();

  // ignore: prefer_constructors_over_static_methods
  static UserProfileService get instance => UserProfileService();

  final ValueNotifier<UserProfile?> current = ValueNotifier<UserProfile?>(null);
  static const String _profileSettingKey = 'user_profile_v1';
  static const String _bioPreferenceKey = 'user_profile_bio';

  bool _initialized = false;
  bool get isInitialized => _initialized;

  /// Load the local profile after MudooDatabase is available.
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final raw = await MudooDatabase().getSetting(_profileSettingKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          current.value = UserProfile.fromMap(
            Map<String, dynamic>.from(decoded),
          );
        } else {
          throw const FormatException('Stored user profile is not a JSON object');
        }
      }
      _initialized = true;
      Logger.info(
        'UserProfileService initialized — profile: ${current.value?.displayName}',
      );
    } catch (error, stackTrace) {
      Logger.error('UserProfileService init error: $error');
      // Leave initialization retryable and make the read failure observable.
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// Set or replace the entire profile. AUTO-SAVES immediately.
  Future<void> setProfile(UserProfile profile) async {
    await _persist(profile);
    current.value = profile;
  }

  /// Update display name. AUTO-SAVES immediately.
  Future<void> updateName(String name) async {
    final existing = _ensureProfile();
    final updated = existing.copyWith(name: name);
    await _persist(updated);
    current.value = updated;
  }

  /// Update email. AUTO-SAVES immediately.
  Future<void> updateEmail(String email) async {
    final existing = _ensureProfile();
    final updated = existing.copyWith(email: email);
    await _persist(updated);
    current.value = updated;
  }

  /// Update avatar path. AUTO-SAVES immediately.
  Future<void> updateAvatar(String avatarPath) async {
    final existing = _ensureProfile();
    final updated = existing.copyWith(avatarPath: avatarPath);
    await _persist(updated);
    current.value = updated;
  }

  /// Update bio text in the canonical settings store.
  Future<void> updateBio(String? bio) async {
    final normalized = bio?.trim();
    try {
      if (normalized == null || normalized.isEmpty) {
        await MudooDatabase().deleteSetting(_bioPreferenceKey);
      } else {
        await MudooDatabase().setSetting(_bioPreferenceKey, normalized);
      }
    } catch (error, stackTrace) {
      Logger.error('UserProfileService.updateBio error: $error');
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// Read persisted bio text from the canonical settings store.
  Future<String?> getBio() async {
    try {
      final value = await MudooDatabase().getSetting(_bioPreferenceKey);
      final normalized = value?.trim();
      return (normalized == null || normalized.isEmpty) ? null : normalized;
    } catch (error, stackTrace) {
      Logger.error('UserProfileService.getBio error: $error');
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// Clear the local profile and its bio. Other settings and music data remain.
  Future<void> clearProfile() async {
    final db = await MudooDatabase().database;
    await db.transaction((txn) async {
      await txn.delete(
        'settings',
        where: 'key = ?',
        whereArgs: [_bioPreferenceKey],
      );
      await txn.delete(
        'settings',
        where: 'key = ?',
        whereArgs: [_profileSettingKey],
      );
    });
    current.value = null;
    Logger.info('UserProfileService: profile cleared');
  }

  // ── Read ──────────────────────────────────────────────────

  UserProfile? get profile => current.value;
  String get displayName => current.value?.displayName ?? 'Mudoo User';
  bool get hasProfile => current.value != null;

  // ── Internal ──────────────────────────────────────────────

  Future<void> _persist(UserProfile profile) async {
    try {
      await MudooDatabase().setSetting(
        _profileSettingKey,
        jsonEncode(profile.toMap()),
      );
      Logger.debug('UserProfile persisted: ${profile.id}');
    } catch (error, stackTrace) {
      Logger.error('UserProfile persist error: $error');
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  UserProfile _ensureProfile() {
    if (current.value != null) return current.value!;
    // Create a guest profile if none exists.
    final guest = UserProfile(
      id: 'local_user',
      name: 'Mudoo User',
      createdAt: DateTime.now(),
    );
    return guest;
  }
}
