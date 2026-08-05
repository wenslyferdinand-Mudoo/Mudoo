import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudoo/core/services/play_history_service.dart';
import 'package:mudoo/models/audio_track.dart';

void main() {
  group('PrivacySettings — PlayHistoryService', () {
    late PlayHistoryService playHistoryService;
    final track1 = AudioTrack(
      id: 'track1',
      path: '/path/1',
      title: 'Track One',
      artist: 'Artist One',
      album: 'Album One',
      durationMs: 120000,
    );
    final track2 = AudioTrack(
      id: 'track2',
      path: '/path/2',
      title: 'Track Two',
      artist: 'Artist Two',
      album: 'Album Two',
      durationMs: 180000,
    );

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      playHistoryService = PlayHistoryService();
      playHistoryService.resetForTesting();
    });

    test('should NOT record plays when s_history is disabled', () async {
      SharedPreferences.setMockInitialValues({'s_history': false});
      // Re-initialize to reload preferences
      await playHistoryService.initialize();

      await playHistoryService.recordPlay(track1);

      expect(playHistoryService.getPlayCount('track1'), equals(0));
      expect(playHistoryService.recentTrackIds, isEmpty);
    });

    test('should record plays when s_history is enabled (default)', () async {
      SharedPreferences.setMockInitialValues({'s_history': true});
      await playHistoryService.initialize();

      await playHistoryService.recordPlay(track1);

      expect(playHistoryService.getPlayCount('track1'), equals(1));
      expect(playHistoryService.recentTrackIds, contains('track1'));
    });

    test('clearHistory should clear play counts and recent list, but preserve favorites', () async {
      SharedPreferences.setMockInitialValues({'s_history': true});
      await playHistoryService.initialize();

      // Record a play and mark as favorite
      await playHistoryService.recordPlay(track1);
      await playHistoryService.setFavorite('track1', favorite: true);

      // Record a play and NOT a favorite
      await playHistoryService.recordPlay(track2);

      expect(playHistoryService.isFavorite('track1'), isTrue);
      expect(playHistoryService.isFavorite('track2'), isFalse);
      expect(playHistoryService.getPlayCount('track1'), equals(1));
      expect(playHistoryService.getPlayCount('track2'), equals(1));
      expect(playHistoryService.recentTrackIds.length, equals(2));

      // Clear History
      await playHistoryService.clearHistory();

      // play count must be reset, but favorite status must be retained
      expect(playHistoryService.isFavorite('track1'), isTrue);
      expect(playHistoryService.isFavorite('track2'), isFalse);
      expect(playHistoryService.getPlayCount('track1'), equals(0));
      expect(playHistoryService.getPlayCount('track2'), equals(0));
      expect(playHistoryService.recentTrackIds, isEmpty);
    });
  });
}
