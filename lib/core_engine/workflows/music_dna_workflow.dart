import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../heuristic_intelligence/music_dna_engine.dart';
import '../../utils/logger.dart';

/// Music DNA workflow — triggers acoustic profile analysis for tracks.
/// Builds the local DNA database used by similarity matching and
/// the listening prediction engine.
///
/// Priority: LOW | Type: IDLE — only runs when device is idle.
class MusicDnaWorkflow extends Workflow {
  final HeuristicMusicDnaEngine _dnaEngine;

  MusicDnaWorkflow({HeuristicMusicDnaEngine? dnaEngine})
      : _dnaEngine = dnaEngine ?? HeuristicMusicDnaEngine();

  @override
  String get name => 'MusicDnaWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

  @override
  WorkflowType get type => WorkflowType.idle;

  @override
  List<String> get dependencies => const [];

  @override
  int get maxRetries => 1;

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.musicDnaAnalysisRequested:
        await _analyseRequested(event);
        break;
      case EventTypes.newSongsAdded:
        await _analyseNewSongs(event);
        break;
      case EventTypes.deviceIdle:
        await _analyseBacklog(event);
        break;
    }
  }

  Future<void> _analyseRequested(MudooEvent event) async {
    final songId = event.payload?['songId'] as String?;
    if (songId == null) {
      Logger.warning('MusicDnaWorkflow: missing songId in payload');
      return;
    }
    await _analyseTrack(
      songId: songId,
      durationSeconds: event.payload?['durationSeconds'] as int? ?? 180,
      bpm: (event.payload?['bpm'] as num?)?.toDouble(),
    );
  }

  Future<void> _analyseNewSongs(MudooEvent event) async {
    final songs =
        (event.payload?['songs'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];

    for (final song in songs) {
      await _analyseTrack(
        songId: song['id'] as String? ?? '',
        durationSeconds: song['durationSeconds'] as int? ?? 180,
        bpm: (song['bpm'] as num?)?.toDouble(),
      );
    }

    Logger.info('MusicDnaWorkflow: analysed ${songs.length} new song(s)');
  }

  Future<void> _analyseBacklog(MudooEvent event) async {
    Logger.debug('MusicDnaWorkflow: device idle — backlog analysis placeholder');
    // In production: query DB for un-analysed tracks and process them
  }

  Future<void> _analyseTrack({
    required String songId,
    required int durationSeconds,
    double? bpm,
  }) async {
    if (songId.isEmpty) return;
    if (_dnaEngine.profileFor(songId) != null) {
      Logger.debug('MusicDnaWorkflow: $songId already analysed — skipping');
      return;
    }
    await _dnaEngine.analyse(
      songId: songId,
      durationSeconds: durationSeconds,
      bpm: bpm,
    );
  }
}
