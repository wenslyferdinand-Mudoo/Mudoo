import '../../providers/audio_provider.dart';
// cspell:disable
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../models/audio_track.dart';
import '../../providers/library_provider.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import 'now_playing_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final libState = ref.watch(libraryProvider);
    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          if (libState.tracks.isEmpty)
            const SliverFillRemaining(child: Center(child: Text('No tracks found')))
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final track = libState.tracks[index];
                  return ListTile(
                    leading: Icon(Icons.music_note, color: MudooTheme.accent),
                    title: Text(track.displayTitle),
                    subtitle: Text(track.artist),
                    onTap: () => _playTrack(track, libState.tracks),
                  );
                },
                childCount: libState.tracks.length,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      floating: true,
      title: const Text('Mudoo'),
      backgroundColor: Colors.transparent,
      elevation: 0,
    );
  }

  void _playTrack(AudioTrack track, List<AudioTrack> queue) {
    HapticService().action();
    ref.read(audioControlProvider).playTrack(
      track.toTrackEntity(),
      queue: queue.map((t) => t.toTrackEntity()).toList(),
    );
    Navigator.push(context, MaterialPageRoute(builder: (_) => NowPlayingScreen(song: {'title': track.displayTitle, 'artist': track.artist})));
  }
}
