import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/lyrics_service.dart';
import '../lyrics_model.dart';
import '../../../providers/audio_provider.dart';

/// Provider for the LyricsService
final lyricsServiceProvider = Provider<LyricsService>((ref) {
  return LyricsService();
});

/// FutureProvider that fetches lyrics for a given songId
final lyricsProvider = FutureProvider.family<Lyrics?, String>((ref, songId) async {
  final service = ref.watch(lyricsServiceProvider);
  return service.getLyrics(songId);
});

/// Provider for the active lyric line index based on playback position
final activeLyricIndexProvider = Provider.family<int, String>((ref, songId) {
  final lyricsAsync = ref.watch(lyricsProvider(songId));
  final positionAsync = ref.watch(positionProvider);

  return lyricsAsync.when(
    data: (lyrics) {
      if (lyrics == null || !lyrics.isSynced) return -1;
      final position = positionAsync.valueOrNull ?? Duration.zero;
      return lyrics.activeIndexAt(position.inMilliseconds);
    },
    loading: () => -1,
    error: (_, __) => -1,
  );
});
