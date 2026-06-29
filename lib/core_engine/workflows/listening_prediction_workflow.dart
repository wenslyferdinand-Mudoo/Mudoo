import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../heuristic_intelligence/prediction_engine.dart';
import '../state_intelligence/state_model.dart';
import '../../utils/logger.dart';

/// Listening prediction workflow — uses PredictionEngine to anticipate
/// what the user will want to listen to next and pre-warms recommendations.
///
/// Priority: LOW | Type: BACKGROUND
class ListeningPredictionWorkflow extends Workflow {
  final HeuristicPredictionEngine _predictionEngine;

  ListeningPredictionWorkflow({HeuristicPredictionEngine? predictionEngine})
      : _predictionEngine = predictionEngine ?? HeuristicPredictionEngine();

  @override
  String get name => 'ListeningPredictionWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

  @override
  WorkflowType get type => WorkflowType.background;

  @override
  List<String> get dependencies => const ['MusicDnaWorkflow'];

  @override
  int get maxRetries => 1;

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.sessionStarted:
        await _predictForSession(event);
        break;
      case EventTypes.songPlayed:
        await _recordAndRefine(event);
        break;
      case EventTypes.userStateChanged:
        await _updatePredictionForState(event);
        break;
    }
  }

  Future<void> _predictForSession(MudooEvent event) async {
    final hour = DateTime.now().hour;
    final result = await _predictionEngine.predict(
      recentSongIds: const [],
      currentState: UserState.casualListening,
      hourOfDay: hour,
    );

    Logger.info(
      'ListeningPredictionWorkflow: session prediction ready '
      '— mood=${result.predictedMood}, '
      '${result.recommendedSongIds.length} recommendations',
    );
  }

  Future<void> _recordAndRefine(MudooEvent event) async {
    final songId = event.payload?['songId'] as String?;
    if (songId == null) return;
    await _predictionEngine.recordPlay(songId);
    Logger.debug('ListeningPredictionWorkflow: recorded play for $songId');
  }

  Future<void> _updatePredictionForState(MudooEvent event) async {
    final stateName = event.payload?['state'] as String?;
    if (stateName == null) return;

    final state = UserState.values.firstWhere(
      (s) => s.name == stateName,
      orElse: () => UserState.casualListening,
    );

    final result = await _predictionEngine.predict(
      recentSongIds: const [],
      currentState: state,
      hourOfDay: DateTime.now().hour,
    );

    Logger.info(
      'ListeningPredictionWorkflow: updated for state=$stateName '
      '— mood=${result.predictedMood}',
    );
  }
}
