import 'package:flutter/material.dart';
import 'player_screen.dart';

class NowPlayingScreen extends StatelessWidget {
  final Map<String, dynamic>? song;
  const NowPlayingScreen({super.key, this.song});

  @override
  Widget build(BuildContext context) {
    return PlayerScreen(song: song);
  }
}
