import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:mudoo/core/database/database_service.dart';
import 'package:mudoo/models/user_profile.dart';
import 'package:mudoo/services/user_profile_service.dart';

void main() {
  late Database database;

  final databaseService = MudooDatabase();
  final profileService = UserProfileService();

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await database.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT,
        value_type TEXT,
        date_modified INTEGER
      )
    ''');

    databaseService.setDatabaseForTesting(database);
    profileService.current.value = null;
  });

  tearDown(() async {
    profileService.current.value = null;
    databaseService.setDatabaseForTesting(null);
    await database.close();
  });

  test('publishes a profile only after its SQLite write succeeds', () async {
    final profile = UserProfile(
      id: 'local_user',
      name: 'Mudoo User',
      email: 'user@example.test',
      createdAt: DateTime.utc(2026, 12, 7),
    );

    await profileService.setProfile(profile);

    expect(profileService.current.value, same(profile));

    final rows = await database.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['user_profile_v1'],
      limit: 1,
    );

    expect(rows, hasLength(1));
    final stored = jsonDecode(rows.single['value']! as String)
        as Map<String, dynamic>;
    expect(stored['id'], profile.id);
    expect(stored['name'], profile.name);
    expect(stored['email'], profile.email);
  });

  test('keeps the previous in-memory profile when SQLite persistence fails',
      () async {
    final previous = UserProfile(
      id: 'local_user',
      name: 'Existing profile',
    );
    final replacement = UserProfile(
      id: 'local_user',
      name: 'Replacement profile',
    );

    profileService.current.value = previous;
    await database.execute('DROP TABLE settings');

    await expectLater(
      profileService.setProfile(replacement),
      throwsA(isA<DatabaseException>()),
    );

    expect(profileService.current.value, same(previous));
  });

  test('does not publish a generated guest profile when its write fails',
      () async {
    await database.execute('DROP TABLE settings');

    await expectLater(
      profileService.updateName('New display name'),
      throwsA(isA<DatabaseException>()),
    );

    expect(profileService.current.value, isNull);
  });

  test('propagates bio persistence failures to the caller', () async {
    await database.execute('DROP TABLE settings');

    await expectLater(
      profileService.updateBio('A local profile bio'),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('propagates profile initialization read failures and remains retryable',
      () async {
    await database.execute('DROP TABLE settings');

    await expectLater(
      profileService.initialize(),
      throwsA(isA<DatabaseException>()),
    );

    expect(profileService.isInitialized, isFalse);
  });

  test('propagates bio read failures instead of treating them as an empty bio',
      () async {
    await database.execute('DROP TABLE settings');

    await expectLater(
      profileService.getBio(),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('clears profile and bio atomically after SQLite commits', () async {
    final profile = UserProfile(
      id: 'local_user',
      name: 'Existing profile',
    );
    profileService.current.value = profile;
    await database.insert('settings', {
      'key': 'user_profile_bio',
      'value': 'Private bio',
    });
    await database.insert('settings', {
      'key': 'user_profile_v1',
      'value': jsonEncode(profile.toMap()),
    });

    await profileService.clearProfile();

    expect(profileService.current.value, isNull);
    expect(await database.query('settings'), isEmpty);
  });

  test('rolls back the bio deletion if profile deletion fails', () async {
    final profile = UserProfile(
      id: 'local_user',
      name: 'Existing profile',
    );
    profileService.current.value = profile;
    await database.insert('settings', {
      'key': 'user_profile_bio',
      'value': 'Private bio',
    });
    await database.insert('settings', {
      'key': 'user_profile_v1',
      'value': jsonEncode(profile.toMap()),
    });
    await database.execute('''
      CREATE TRIGGER reject_profile_delete
      BEFORE DELETE ON settings
      WHEN OLD.key = 'user_profile_v1'
      BEGIN
        SELECT RAISE(ABORT, 'simulated profile delete failure');
      END
    ''');

    await expectLater(
      profileService.clearProfile(),
      throwsA(isA<DatabaseException>()),
    );

    expect(profileService.current.value, same(profile));
    final rows = await database.query(
      'settings',
      where: 'key IN (?, ?)',
      whereArgs: ['user_profile_bio', 'user_profile_v1'],
    );
    expect(rows, hasLength(2));
  });

}
