import '../workflows/workflow.dart';
import '../events/event.dart';
import '../storage/prefs_manager.dart';
import '../../utils/logger.dart';

/// Library scan workflow - manages media library scanning operations.
class ScanWorkflow extends Workflow {
  final PrefsManager _prefs;
  int _scanStartTime = 0;

  ScanWorkflow({PrefsManager? prefs}) : _prefs = prefs ?? PrefsManager();

  @override
  String get name => 'ScanWorkflow';

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case 'LIBRARY_SCAN_STARTED':
        await _handleScanStarted(event);
        break;
      case 'LIBRARY_SCAN_COMPLETED':
        await _handleScanCompleted(event);
        break;
      case 'NEW_SONGS_ADDED':
        await _handleNewSongs(event);
        break;
      case 'DUPLICATES_FOUND':
        await _handleDuplicates(event);
        break;
    }
  }

  Future<void> _handleScanStarted(MudooEvent event) async {
    _scanStartTime = DateTime.now().millisecondsSinceEpoch;
    Logger.info('Library scan started');
  }

  Future<void> _handleScanCompleted(MudooEvent event) async {
    final stats = event.payload?['stats'] as Map<String, dynamic>?;
    final duration = DateTime.now().millisecondsSinceEpoch - _scanStartTime;

    final songsFound = stats?['songsFound'] as int? ?? 0;
    final duplicatesFound = stats?['duplicatesFound'] as int? ?? 0;

    Logger.info(
      'Scan completed: $songsFound songs, $duplicatesFound duplicates in ${duration}ms',
    );

    // Store library stats
    await _prefs.setInt('library_song_count', songsFound);
    await _prefs.setInt(
      'last_scan_timestamp',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<void> _handleNewSongs(MudooEvent event) async {
    final songs = event.payload?['songs'] as List<dynamic>? ?? [];
    Logger.info('Processing ${songs.length} new songs');

    // Could trigger metadata fetching or analysis here
    for (final song in songs) {
      Logger.debug('New song: ${song['title']} by ${song['artist']}');
    }
  }

  Future<void> _handleDuplicates(MudooEvent event) async {
    final duplicates = event.payload?['duplicates'] as List<dynamic>? ?? [];
    Logger.info('Found ${duplicates.length} duplicate songs');

    // Could trigger duplicate review UI here
    await _prefs.setInt('pending_duplicate_count', duplicates.length);
  }
}
