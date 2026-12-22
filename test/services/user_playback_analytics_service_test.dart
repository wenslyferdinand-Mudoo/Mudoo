import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mudoo/core/services/play_history_service.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/services/user_playback_analytics_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final history = PlayHistoryService();
  final analytics = UserPlaybackAnalyticsService();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await history.initialize();
  });

  setUp(() async {
    await history.clearHistory();
  });

  test('aggregates real play counts with the active library metadata', () async {
    final compasTrack = AudioTrack(
      id: 'track-compas',
      path: '/music/compas.mp3',
      title: 'Compas Track',
      artist: 'Artist One',
      genre: 'Compas',
      durationMs: 210000,
    );
    final gospelTrack = AudioTrack(
      id: 'track-gospel',
      path: '/music/gospel.mp3',
      title: 'Gospel Track',
      artist: 'Artist Two',
      genre: 'Gospel',
      durationMs: 190000,
    );

    await history.recordPlayById(compasTrack.id);
    await history.recordPlayById(compasTrack.id);
    await history.recordPlayById(gospelTrack.id);

    final snapshot = analytics.snapshot(
      tracks: [compasTrack, gospelTrack],
    );

    expect(snapshot.totalPlays, 3);
    expect(snapshot.topTracks, hasLength(2));
    expect(snapshot.topTracks.first.trackId, compasTrack.id);
    expect(snapshot.topTracks.first.title, compasTrack.displayTitle);
    expect(snapshot.topGenres.first.name, 'Compas');
    expect(snapshot.topGenres.first.plays, 2);
    expect(snapshot.uniqueArtistsCount, 2);
  });

  test('does not count unknown artist metadata as a real artist', () async {
    final track = AudioTrack(
      id: 'track-unknown',
      path: '/music/unknown.mp3',
      title: 'Unknown Track',
      artist: 'Unknown Artist',
      durationMs: 180000,
    );

    await history.recordPlayById(track.id);

    final snapshot = analytics.snapshot(tracks: [track]);

    expect(snapshot.uniqueArtistsCount, 0);
    expect(snapshot.topTracks.single.artist, 'Unknown Artist');
  });
}
