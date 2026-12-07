import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudoo/core/services/play_history_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = PlayHistoryService();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await service.initialize();
  });

  setUp(() async {
    await service.clearHistory();
  });

  group('PlayHistoryService persistence', () {
    test('records play count and keeps newest track first', () async {
      await service.recordPlayById('track-a');
      await service.recordPlayById('track-b');
      await service.recordPlayById('track-a');

      expect(service.getPlayCount('track-a'), 2);
      expect(service.getPlayCount('track-b'), 1);
      expect(service.recentTrackIds, ['track-a', 'track-b']);
    });

    test('persists statistics and recent IDs to SharedPreferences', () async {
      await service.recordPlayById('track-persisted');

      final prefs = await SharedPreferences.getInstance();
      final encoded = prefs.getString('mudoo_play_stats');
      final recent = prefs.getStringList('mudoo_recent_tracks');

      expect(encoded, isNotNull);
      final decoded = jsonDecode(encoded!) as Map<String, dynamic>;
      expect(decoded['track-persisted']['playCount'], 1);
      expect(recent, ['track-persisted']);
    });

    test('setFavorite is idempotent and persists explicit state', () async {
      await service.setFavorite('track-favorite', favorite: true);
      await service.setFavorite('track-favorite', favorite: true);

      expect(service.isFavorite('track-favorite'), isTrue);
      expect(service.favoriteTrackIds, ['track-favorite']);

      await service.setFavorite('track-favorite', favorite: false);
      expect(service.isFavorite('track-favorite'), isFalse);
      expect(service.favoriteTrackIds, isEmpty);
    });

    test('emits change notification after persisted mutation', () async {
      final notification = expectLater(service.changes, emits(isNull));

      await service.recordPlayById('track-notification');

      await notification;
    });

    test('limits recent track IDs to fifty unique entries', () async {
      for (var index = 0; index < 55; index++) {
        await service.recordPlayById('track-$index');
      }

      expect(service.recentTrackIds, hasLength(50));
      expect(service.recentTrackIds.first, 'track-54');
      expect(service.recentTrackIds.last, 'track-5');
      expect(service.recentTrackIds.toSet(), hasLength(50));
    });
  });
}
