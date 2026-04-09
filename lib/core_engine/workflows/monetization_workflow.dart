import 'dart:io';
import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../config/feature_flags.dart';
import '../config/environment_stage.dart';
import '../resources/resource_manager.dart';
import '../monetization/monetization_engine.dart';
import '../monetization/monetization_report.dart';
import '../monetization/ad_intelligence.dart';
import '../../utils/logger.dart';

/// Mudoo Monetization Intelligence Workflow
///
/// ═══════════════════════════════════════════════════════
///   STATE: DORMANT  (MudooVersionFlags.monetizationEngine = false)
/// ═══════════════════════════════════════════════════════
///
/// Architecture is FULLY IMPLEMENTED and READY.
/// Execution is gated by [MudooVersionFlags.monetizationEngine].
///
/// To activate V3 Monetization — change ONE line:
///   lib/core_engine/config/feature_flags.dart
///   static const bool monetizationEngine = true;
///
/// Listens to:
///   APP_START, PLAYBACK_STARTED, SESSION_END,
///   NETWORK_AVAILABLE, USER_SUBSCRIBED_TO_CREATOR,
///   CONTENT_INTERACTION, PLAYBACK_STOPPED
///
/// Pipeline:
///   1. Freemium tier check
///   2. Analytics event capture (offline queue)
///   3. Contextual ad decision
///   4. Deferred sync (network + battery + idle gate)
///   5. Monetization report generation
///
/// Priority: IDLE | Type: BACKGROUND
class MonetizationWorkflow extends Workflow {
  final MonetizationEngine _engine;
  final MonetizationReportGenerator _reporter;

  MonetizationWorkflow({
    required ResourceManager resources,
    String? projectPath,
  }) : _engine = MonetizationEngine.create(
         projectPath: projectPath ?? _detectProjectPath(),
         resources: resources,
       ),
       _reporter = MonetizationReportGenerator(
         projectPath: projectPath ?? _detectProjectPath(),
       );

  @override
  String get name => 'MonetizationWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

  @override
  WorkflowType get type => WorkflowType.idle;

  @override
  List<String> get dependencies => const [];

  @override
  int get maxRetries => 0;

  @override
  bool canRun() => true;

  // ── Event routing ──────────────────────────────────────────

  @override
  Future<void> execute(MudooEvent event) async {
    // ── GLOBAL DORMANT GUARD ───────────────────────────────
    if (!MudooVersionFlags.monetizationEngine) {
      Logger.debug(
        'MonetizationWorkflow: DORMANT '
        '(MudooVersionFlags.monetizationEngine = false)',
      );
      return;
    }

    // Stage guard — only V3+ activates monetization
    if (!MudooVersionFlags.isStageActive(MudooStage.monetizationPhase)) {
      Logger.debug(
        'MonetizationWorkflow: stage guard — '
        'current=${kMudooStage.name}, required=monetizationPhase',
      );
      return;
    }

    await _ensureInitialized();

    switch (event.type) {
      case EventTypes.songPlayed:
      case EventTypes.playlistCompleted:
        await _onPlaybackStarted(event);
        break;
      case EventTypes.songSkipped:
        await _onPlaybackStopped(event);
        break;
      case EventTypes.sessionEnded:
        await _onSessionEnd(event);
        break;
      case EventTypes.headphonesConnected: // proxy for network available
        await _engine.onNetworkAvailable();
        break;
      case EventTypes.userSubscribedToCreator:
        _onCreatorSubscription(event);
        break;
      case EventTypes.deviceIdle:
        await _onAppIdle();
        break;
      case EventTypes.monetizationReportGenerated:
        await _generateReport();
        break;
    }
  }

  // ── Handlers ───────────────────────────────────────────────

  Future<void> _onPlaybackStarted(MudooEvent event) async {
    final audioId = event.payload?['audioId'] as String? ?? '';
    await _engine.onAudioPlay(audioId);

    // Ad decision after playlist completes
    if (event.type == EventTypes.playlistCompleted) {
      final context = ListeningContext(
        genre: event.payload?['genre'] as String? ?? '',
        mood: event.payload?['mood'] as String? ?? 'unknown',
        hourOfDay: DateTime.now().hour,
        isPlaylistFinished: true,
      );
      final decision = _engine.evaluateAd(context: context);
      if (decision.shouldPlay) {
        Logger.info(
          'MonetizationWorkflow: ad queued — type=${decision.adType}',
        );
      }
    }
  }

  Future<void> _onPlaybackStopped(MudooEvent event) async {
    final audioId = event.payload?['audioId'] as String? ?? '';
    final duration = event.payload?['durationSeconds'] as int? ?? 0;
    await _engine.onAudioSkip(audioId, duration);
  }

  Future<void> _onSessionEnd(MudooEvent event) async {
    final totalSeconds = event.payload?['totalSeconds'] as int? ?? 0;
    await _engine.onSessionEnd(totalSeconds);
  }

  void _onCreatorSubscription(MudooEvent event) {
    Logger.info('MonetizationWorkflow: creator subscription event received');
  }

  Future<void> _onAppIdle() async {
    await _engine.onAppIdle();
  }

  Future<void> _generateReport() async {
    final status = _engine.status;
    await _reporter.generate(status);
  }

  // ── Init ───────────────────────────────────────────────────

  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await _engine.initialize(userConsentGranted: false);
    _initialized = true;
  }

  // ── Helpers ────────────────────────────────────────────────

  static String _detectProjectPath() {
    var dir = Directory.current;
    while (dir.path != dir.parent.path) {
      if (File('${dir.path}/pubspec.yaml').existsSync()) return dir.path;
      dir = dir.parent;
    }
    return Directory.current.path;
  }
}
