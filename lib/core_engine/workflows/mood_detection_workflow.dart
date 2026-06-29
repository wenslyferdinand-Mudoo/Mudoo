import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../heuristic_intelligence/mood_engine.dart';
import '../../utils/logger.dart';

/// Mood detection workflow — runs the HeuristicMoodEngine on listening signals
/// and emits MOOD_DETECTED events for the UI and other workflows.
///
/// Priority: MEDIUM | Type: BACKGROUND
class MoodDetectionWorkflow extends Workflow {
  final HeuristicMoodEngine _moodEngine;

  MoodDetectionWorkflow({HeuristicMoodEngine? moodEngine})
      : _moodEngine = moodEngine ?? HeuristicMoodEngine();

  @override
  String get name => 'MoodDetectionWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.medium;

  @override
  WorkflowType get type => WorkflowType.background;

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
      case EventTypes.moodDetectionRequested:
        await _detectFromPayload(event);
        break;
      case EventTypes.listeningTimeUpdated:
        await _detectFromListeningUpdate(event);
        break;
      case EventTypes.sessionEnded:
        await _detectFromSession(event);
        break;
    }
  }

  Future<void> _detectFromPayload(MudooEvent event) async {
    final skipRate = (event.payload?['skipRate'] as num?)?.toDouble() ?? 0.0;
    final avgBpm = (event.payload?['avgBpm'] as num?)?.toDouble();
    final sessionMinutes = event.payload?['sessionMinutes'] as int? ?? 0;

    await _runDetection(
      skipRate: skipRate,
      avgBpm: avgBpm,
      sessionMinutes: sessionMinutes,
    );
  }

  Future<void> _detectFromListeningUpdate(MudooEvent event) async {
    final totalSeconds = event.payload?['durationSeconds'] as int? ?? 0;
    await _runDetection(
      skipRate: 0.0,
      sessionMinutes: totalSeconds ~/ 60,
    );
  }

  Future<void> _detectFromSession(MudooEvent event) async {
    final durationSeconds =
        event.payload?['durationSeconds'] as int? ?? 0;
    await _runDetection(
      skipRate: 0.1,
      sessionMinutes: durationSeconds ~/ 60,
    );
  }

  Future<void> _runDetection({
    required double skipRate,
    double? avgBpm,
    required int sessionMinutes,
  }) async {
    final reading = await _moodEngine.detect(
      skipRate: skipRate,
      avgBpm: avgBpm,
      sessionMinutes: sessionMinutes,
      hourOfDay: DateTime.now().hour,
    );

    Logger.info(
      'MoodDetectionWorkflow: detected ${reading.mood.name} '
      '(${(reading.confidence * 100).toStringAsFixed(1)}%)',
    );
  }
}
