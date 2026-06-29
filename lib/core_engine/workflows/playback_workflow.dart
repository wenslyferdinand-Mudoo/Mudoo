import '../workflows/workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../../core/database/database_service.dart';
import '../storage/prefs_manager.dart';
import '../../services/unified_audio_service.dart';
import '../../utils/logger.dart';

/// Playback workflow - handles song playback events and requests.
class PlaybackWorkflow extends Workflow {
  final MudooDatabase _db;
  final PrefsManager _prefs;
  final UnifiedAudioService _audioService;

  PlaybackWorkflow({
    MudooDatabase? db,
    PrefsManager? prefs,
    UnifiedAudioService? audioService,
  }) : _db = db ?? MudooDatabase(),
       _prefs = prefs ?? PrefsManager(),
       _audioService = audioService ?? UnifiedAudioService.instance;

  @override
  String get name => 'PlaybackWorkflow';

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Executing for ${event.type}');

    switch (event.type) {
      // ── Requests (Business Logic Entry Points) ────────────────
      case EventTypes.playbackPlayRequested:
        await _audioService.play();
        break;
      case EventTypes.playbackPauseRequested:
        await _audioService.pause();
        break;
      case EventTypes.playbackToggleRequested:
        await _audioService.playPause();
        break;
      case EventTypes.playbackNextRequested:
        await _audioService.next();
        break;
      case EventTypes.playbackPrevRequested:
        await _audioService.previous();
        break;
      case EventTypes.playbackStopRequested:
        await _audioService.stop();
        break;
      case EventTypes.playbackSeekRequested:
        final posMs = event.payload?['position'] as int?;
        if (posMs != null) {
          await _audioService.seek(Duration(milliseconds: posMs));
        }
        break;

      // ── State Change Handlers (Side Effects) ──────────────────
      case EventTypes.songPlayed:
        await _handleSongPlayed(event);
        break;
      case EventTypes.songPaused:
        await _handleSongPaused(event);
        break;
      case EventTypes.songResumed:
        await _handleSongResumed(event);
        break;
      case EventTypes.songSkipped:
        await _handleSongSkipped(event);
        break;
      case EventTypes.playlistCompleted:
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
