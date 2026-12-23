import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudoo/core/services/play_history_service.dart';

void main() {
  final service = PlayHistoryService();

  setUp(() async {
    service.resetForTesting();
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    service.resetForTesting();
  });

  test('strict writes fail closed before initialization without mutating cache', () async {
    await expectLater(
      service.recordPlayByIdStrict('track-1'),
      throwsA(isA<StateError>()),
    );
    expect(service.getPlayCount('track-1'), 0);
    expect(service.recentTrackIds, isEmpty);
  });

  test('strict play and favorite writes persist before publishing cache changes', () async {
    await service.initialize();
    final playedAt = DateTime.fromMillisecondsSinceEpoch(123456);

    await service.recordPlayByIdStrict('track-1', playedAt: playedAt);
    await service.setFavoriteStrict('track-1', favorite: true);
    await service.setFavoriteStrict('track-1', favorite: true);

    expect(service.getPlayCount('track-1'), 1);
    expect(service.getStats('track-1')?.lastPlayed, playedAt);
    expect(service.isFavorite('track-1'), isTrue);

    final prefs = await SharedPreferences.getInstance();
    final decoded = jsonDecode(prefs.getString('mudoo_play_stats')!)
        as Map<String, dynamic>;
    expect(decoded['track-1']['playCount'], 1);
    expect(decoded['track-1']['isFavorite'], isTrue);
    expect(prefs.getStringList('mudoo_recent_tracks'), ['track-1']);
  });
}
