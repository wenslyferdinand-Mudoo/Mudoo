import '../workflows/workflow.dart';
import '../events/event.dart';
import '../../core/services/recommendation_engine.dart';
import '../../utils/logger.dart';

/// AI playlist workflow - generates intelligent playlists using
/// the local [RecommendationEngine] (heuristic, no cloud).
class AIPlaylistWorkflow extends Workflow {
  final RecommendationEngine _engine;

  AIPlaylistWorkflow({RecommendationEngine? engine})
    : _engine = engine ?? RecommendationEngine();

  @override
  String get name => 'AIPlaylistWorkflow';

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case 'USER_PREFERENCE_DETECTED':
        await _generateSmartPlaylist(event);
        break;
      case 'SESSION_STARTED':
        await _prepareRecommendations(event);
        break;
    }
  }

  Future<void> _generateSmartPlaylist(MudooEvent event) async {
    final preferences =
        event.payload?['preferences'] as Map<String, dynamic>? ?? {};
    final seedTrackId = preferences['seedTrackId'] as String?;

    Logger.info('Generating smart playlist from engine');

    try {
      final trackIds = seedTrackId != null
          ? await _engine.getSimilarTracks(seedTrackId, limit: 30)
          : <String>[];

      Logger.info('AI generated playlist with ${trackIds.length} songs');
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to generate AI playlist',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _prepareRecommendations(MudooEvent event) async {
    Logger.info('Preparing AI recommendations for session');

    try {
      final recommendations = await _engine.getSimilarTracks(
        event.payload?['currentTrackId'] as String? ?? '',
        limit: 20,
      );
      Logger.info('Prepared ${recommendations.length} recommendations');
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to prepare recommendations',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }
}
