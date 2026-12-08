import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/models/user_profile.dart';

void main() {
  group('UserProfile serialization', () {
    test('round-trips through the JSON representation used by local storage', () {
      final createdAt = DateTime.utc(2025, 3, 14, 9, 26);
      final updatedAt = DateTime.utc(2025, 4, 2, 11, 45, 12, 345);
      final profile = UserProfile(
        id: 'local_user',
        name: 'Mudoo User',
        email: 'user@example.test',
        avatarPath: 'avatars/local.png',
        createdAt: createdAt,
        updatedAt: updatedAt,
      );

      final encoded = jsonEncode(profile.toMap());
      final decoded = Map<String, dynamic>.from(jsonDecode(encoded) as Map);
      final restored = UserProfile.fromMap(decoded);

      expect(restored.id, profile.id);
      expect(restored.name, profile.name);
      expect(restored.email, profile.email);
      expect(restored.avatarPath, profile.avatarPath);
      expect(restored.createdAt, createdAt);
      expect(restored.createdAt!.isUtc, isTrue);
      expect(restored.updatedAt, updatedAt);
      expect(restored.updatedAt!.isUtc, isTrue);
      expect(restored.displayName, 'Mudoo User');
    });

    test('reads legacy epoch-second timestamps as UTC', () {
      final profile = UserProfile.fromMap({
        'id': 'legacy_user',
        'name': 'Legacy User',
        'created_at': 1741944360,
        'updated_at': 1741944360,
      });

      expect(profile.createdAt, DateTime.fromMillisecondsSinceEpoch(
        1741944360000,
        isUtc: true,
      ));
      expect(profile.createdAt!.isUtc, isTrue);
      expect(profile.updatedAt!.isUtc, isTrue);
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
