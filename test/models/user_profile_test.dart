import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/user_profile.dart';

void main() {
  group('UserProfile serialization', () {
    test('round-trips through the JSON representation used by local storage', () {
      final createdAt = DateTime.utc(2025, 3, 14, 9, 26);
      final profile = UserProfile(
        id: 'local_user',
        name: 'Mudoo User',
        email: 'user@example.test',
        avatarPath: 'avatars/local.png',
        createdAt: createdAt,
      );

      final encoded = jsonEncode(profile.toMap());
      final decoded = Map<String, dynamic>.from(jsonDecode(encoded) as Map);
      final restored = UserProfile.fromMap(decoded);

      expect(restored.id, profile.id);
      expect(restored.name, profile.name);
      expect(restored.email, profile.email);
      expect(restored.avatarPath, profile.avatarPath);
      expect(restored.createdAt, createdAt);
      expect(restored.displayName, 'Mudoo User');
    });

    test('copyWith preserves immutable identity and creation time', () {
      final createdAt = DateTime.utc(2025, 1, 1);
      final profile = UserProfile(
        id: 'local_user',
        name: 'Original',
        createdAt: createdAt,
      );

      final updated = profile.copyWith(name: 'Updated');

      expect(updated.id, profile.id);
      expect(updated.createdAt, createdAt);
      expect(updated.name, 'Updated');
      expect(updated.updatedAt, isNotNull);
    });

    test('empty names use the stable display-name fallback', () {
      const profile = UserProfile(id: 'local_user', name: '  ');
      expect(profile.displayName, 'Mudoo User');
    });
  });
}
