import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/lyrics/lyrics_model.dart';
import '../features/lyrics/services/lyrics_service.dart';

/// Provider for the LyricsService instance.
final lyricsServiceProvider = Provider<LyricsService>((ref) {
  return LyricsService();
});

/// FutureProvider that fetches lyrics for a specific track ID.
/// Prevents redundant fetches and provides a clean state for the UI.
final lyricsProvider = FutureProvider.family<Lyrics?, String>((ref, trackId) async {
  final service = ref.watch(lyricsServiceProvider);
  return service.getLyrics(trackId);
});
