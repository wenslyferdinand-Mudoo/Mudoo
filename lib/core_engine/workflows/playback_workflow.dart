import '../workflows/workflow.dart';
import '../events/event.dart';
import '../storage/sqlite_helper.dart';
import '../storage/prefs_manager.dart';
import '../../utils/logger.dart';

/// Playback workflow - handles song playback events.
class PlaybackWorkflow extends Workflow {
  final SQLiteHelper _db;
  final PrefsManager _prefs;

  PlaybackWorkflow({SQLiteHelper? db, PrefsManager? prefs})
    : _db = db ?? SQLiteHelper(),
      _prefs = prefs ?? PrefsManager();

  @override
  String get name => 'PlaybackWorkflow';

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Executing for ${event.type}');

    switch (event.type) {
      case 'SONG_PLAYED':
        await _handleSongPlayed(event);
        break;
      case 'SONG_PAUSED':
        await _handleSongPaused(event);
        break;
      case 'SONG_RESUMED':
        await _handleSongResumed(event);
        break;
      case 'SONG_SKIPPED':
        await _handleSongSkipped(event);
        break;
      case 'PLAYLIST_COMPLETED':
        await _handlePlaylistCompleted(event);
        break;
    }
  }

  Future<void> _handleSongPlayed(MudooEvent event) async {
    final songId = event.payload?['songId'] as String?;
    final songTitle = event.payload?['songTitle'] as String?;
    final artist = event.payload?['artist'] as String?;
    final duration = event.payload?['duration'] as int?;

    if (songId == null) return;

    // Record play history
    await _db.insert('listening_history', {
      'song_id': songId,
      'song_title': songTitle ?? 'Unknown',
      'artist': artist ?? 'Unknown',
      'duration_seconds': duration ?? 0,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    });

    // Update last session
    await _prefs.setLastSession(DateTime.now());

    Logger.info('Recorded play: $songTitle by $artist');
  }

  Future<void> _handleSongPaused(MudooEvent event) async {
    final songId = event.payload?['songId'] as String?;
    final position = event.payload?['position'] as int?;

    if (songId != null && position != null) {
      await _prefs.setInt('resume_position_$songId', position);
      Logger.debug('Stored resume position for $songId: ${position}ms');
    }
  }

  Future<void> _handleSongResumed(MudooEvent event) async {
    final songId = event.payload?['songId'] as String?;

    if (songId != null) {
      await _prefs.remove('resume_position_$songId');
      Logger.debug('Cleared resume position for $songId');
    }
  }

  Future<void> _handleSongSkipped(MudooEvent event) async {
    final songId = event.payload?['songId'] as String?;
    final skipPosition = event.payload?['position'] as int? ?? 0;
    final duration = event.payload?['duration'] as int? ?? 0;

    if (songId == null || duration == 0) return;

    final skipRatio = skipPosition / duration;
    await _prefs.setDouble('skip_ratio_$songId', skipRatio);

    if (skipPosition < 30000) {
      Logger.info('Early skip detected for $songId at ${skipPosition}ms');
    }

    Logger.debug(
      'Skip ratio for $songId: ${(skipRatio * 100).toStringAsFixed(1)}%',
    );
  }

  Future<void> _handlePlaylistCompleted(MudooEvent event) async {
    final playlistName = event.payload?['playlistName'] as String?;
    Logger.info('Playlist completed: $playlistName');
  }
}
