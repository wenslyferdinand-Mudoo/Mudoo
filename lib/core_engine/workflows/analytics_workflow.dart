import '../workflows/workflow.dart';
import '../events/event.dart';
import '../storage/prefs_manager.dart';
import '../../utils/logger.dart';

/// Analytics workflow - collects and processes usage analytics.
class AnalyticsWorkflow extends Workflow {
  final PrefsManager _prefs;
  DateTime? _sessionStart;
  int _totalListeningSeconds = 0;

  AnalyticsWorkflow({PrefsManager? prefs}) : _prefs = prefs ?? PrefsManager();

  @override
  String get name => 'AnalyticsWorkflow';

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    await _logEvent(event);

    switch (event.type) {
      case 'SESSION_STARTED':
        await _startSession(event);
        break;
      case 'SESSION_ENDED':
        await _endSession(event);
        break;
      case 'LISTENING_TIME_UPDATED':
        await _updateListeningStats(event);
        break;
    }
  }

  Future<void> _logEvent(MudooEvent event) async {
    // Log to debug for now, could be extended to analytics service
    Logger.debug('Analytics: ${event.type} at ${event.timestamp}');
  }

  Future<void> _startSession(MudooEvent event) async {
    _sessionStart = DateTime.now();
    _totalListeningSeconds = 0;
    Logger.info('Session started: $_sessionStart');
  }

  Future<void> _endSession(MudooEvent event) async {
    if (_sessionStart == null) return;

    final sessionDuration = DateTime.now().difference(_sessionStart!);
    final listeningMinutes = _totalListeningSeconds ~/ 60;

    Logger.info(
      'Session ended: ${sessionDuration.inMinutes}min total, ${listeningMinutes}min listening',
    );

    // Store session summary
    await _prefs.setInt(
      'last_session_duration_seconds',
      sessionDuration.inSeconds,
    );
    await _prefs.setInt(
      'last_session_listening_seconds',
      _totalListeningSeconds,
    );

    _sessionStart = null;
    _totalListeningSeconds = 0;
  }

  Future<void> _updateListeningStats(MudooEvent event) async {
    final duration = event.payload?['durationSeconds'] as int? ?? 0;
    _totalListeningSeconds += duration;

    // Update total listening time in prefs
    final currentTotal = _prefs.getInt('total_listening_seconds') ?? 0;
    await _prefs.setInt('total_listening_seconds', currentTotal + duration);

    Logger.debug(
      'Updated listening stats: +${duration}s (total: ${currentTotal + duration}s)',
    );
  }
}
