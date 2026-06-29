import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../localization/app_localizations.dart';
import '../../models/track_entity.dart';
import '../../providers/audio_provider.dart';
import '../theme/app_theme.dart';
import '../theme/theme_extensions.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'now_playing_screen.dart';
import 'profile_screen.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});
  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _currentIndex = 0;
  final List<Widget> _screens = [const HomeScreen(), const LibraryScreen(), const ProfileScreen()];

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: context.isDarkMode ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: context.adaptiveBackground,
        body: Stack(
          children: [
            IndexedStack(index: _currentIndex, children: _screens),
            Positioned(left: 0, right: 0, bottom: 64, child: _buildMiniPlayer()),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildMiniPlayer() {
    final currentTrack = ref.watch(currentTrackStreamProvider).valueOrNull;
    final isPlaying = ref.watch(isPlayingProvider).valueOrNull ?? false;
    final position = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final duration = ref.watch(durationProvider).valueOrNull ?? Duration.zero;
    if (currentTrack == null) return const SizedBox.shrink();
    final progress = duration.inMilliseconds > 0 ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0) : 0.0;
    return GestureDetector(
      onTap: () => _openFullPlayer(currentTrack),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: context.adaptiveSurfaceElevated, borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          border: Border.all(color: MudooTheme.accent.withValues(alpha: 0.3), width: 1),
          boxShadow: [...MudooTheme.shadowLg, BoxShadow(color: MudooTheme.accent.withValues(alpha: 0.1), blurRadius: 20, spreadRadius: 2)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(value: progress, minHeight: 2, backgroundColor: MudooTheme.outline.withValues(alpha: 0.3), valueColor: const AlwaysStoppedAnimation(MudooTheme.accent)),
            ListTile(
              leading: Icon(Icons.music_note, color: MudooTheme.accent),
              title: Text(currentTrack.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(currentTrack.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(icon: const Icon(Icons.skip_previous), onPressed: () => ref.read(audioControlProvider).previous()),
                  IconButton(icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow), onPressed: () => ref.read(audioControlProvider).playPause()),
                  IconButton(icon: const Icon(Icons.skip_next), onPressed: () => ref.read(audioControlProvider).next()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    final l10n = AppLocalizations.of(context);
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      onTap: (i) => setState(() => _currentIndex = i),
      items: [
        BottomNavigationBarItem(icon: const Icon(Icons.home), label: l10n.home),
        BottomNavigationBarItem(icon: const Icon(Icons.library_music), label: l10n.library),
        BottomNavigationBarItem(icon: const Icon(Icons.person), label: l10n.profile),
      ],
    );
  }

  void _openFullPlayer(TrackEntity track) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => NowPlayingScreen(song: {'title': track.title, 'artist': track.artist})));
  }
}
