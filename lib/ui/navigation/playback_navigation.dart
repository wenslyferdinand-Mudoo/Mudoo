import 'package:flutter/material.dart';

import '../../models/audio_track.dart';
import '../../services/audio_library_manager.dart';
import '../screens/futurist_now_playing_screen.dart';

class PlaybackNavigation {
  static Future<void> playAndOpenNowPlaying(
    BuildContext context,
    AudioTrack track,
    List<AudioTrack> queue,
  ) async {
    await AudioLibraryManager().playTrack(track, queue: queue);
    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => NowPlayingScreen(
          song: {'title': track.displayTitle, 'artist': track.artist},
        ),
      ),
    );
  }
}
