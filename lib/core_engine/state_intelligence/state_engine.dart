import 'state_model.dart';
import 'state_analyzer.dart';
import 'state_memory.dart';
import 'state_predictor.dart';
import 'state_dispatcher.dart';
import 'state_rules.dart';
import '../../utils/logger.dart';

/// The Mudoo State Intelligence Engine - the brain of the adaptive system.
/// Orchestrates all state intelligence components to create an adaptive experience.
class StateEngine {
  final StateAnalyzer analyzer;
  final StateMemory memory;
  final StatePredictor predictor;
  final StateDispatcher dispatcher;
  final StateRules rules;

  bool _isRunning = false;
  bool _isDisposed = false;
  UserState? _lastState;

  StateEngine({
    required this.analyzer,
    required this.memory,
    required this.predictor,
    required this.dispatcher,
    required this.rules,
  });

  /// Start the state intelligence engine
  void start() {
    if (_isRunning || _isDisposed) return;
    _isRunning = true;
    Logger.info('StateEngine started');
  }

  /// Stop the state intelligence engine
  void stop() {
    if (!_isRunning) return;
    _isRunning = false;
    Logger.info('StateEngine stopped');
  }

  /// Dispose the state engine
  void dispose() {
    if (_isDisposed) return;
    stop();
    _isDisposed = true;
    Logger.info('StateEngine disposed');
  }

  /// Check if engine is running
  bool get isRunning => _isRunning;

  /// Check if engine has been disposed
  bool get isDisposed => _isDisposed;

  /// Update state based on new listening statistics
  /// This is the main entry point for state updates
  void update(ListeningStats stats) {
    if (!_isRunning || _isDisposed) {
      Logger.debug('StateEngine not running, skipping update');
      return;
    }

    try {
      // Analyze current stats to determine state
      final detectedState = analyzer.analyze(stats);

      // Calculate confidence in this detection
      final confidence = analyzer.calculateConfidence(stats, detectedState);

      // Create snapshot
      final snapshot = StateSnapshot(
        state: detectedState,
        confidence: confidence,
        timestamp: DateTime.now(),
      );

      // Store in memory for learning
      memory.add(snapshot);

      Logger.state(detectedState.name, confidence: confidence);

      // Check if state has meaningfully changed
      if (_shouldApplyStateChange(detectedState, confidence)) {
        _lastState = detectedState;

        Logger.info('State changed to: ${detectedState.name} (${(confidence * 100).toStringAsFixed(1)}%)');

        // Apply the new state through dispatcher
        dispatcher.apply(detectedState, confidence: confidence);
      }
    } catch (e, stackTrace) {
      Logger.error('Error updating state', error: e, stackTrace: stackTrace);
    }
  }

  /// Predict next likely state based on current context
  UserState predictNext() {
    try {
      return predictor.predict(memory);
    } catch (e, stackTrace) {
      Logger.error('Error predicting next state', error: e, stackTrace: stackTrace);
      return UserState.idle;
    }
  }

  /// Predict state for a specific hour (for preloading/preparation)
  UserState? predictForHour(int hour) {
    if (hour < 0 || hour > 23) {
      Logger.warning('Invalid hour: $hour');
      return null;
    }
    try {
      return predictor.predictForHour(memory, hour);
    } catch (e, stackTrace) {
      Logger.error('Error predicting state for hour $hour', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Get current system state
  UserState? get currentState => dispatcher.currentState;

  /// Get state history for analysis
  List<StateSnapshot> get stateHistory => memory.all;

  /// Get dominant state from recent history
  UserState? get dominantState => memory.dominantRecentState;

  /// Get time since a specific state was last detected
  Duration? timeSince(UserState state) => memory.timeSince(state);

  /// Get statistics about state distribution
  Map<UserState, int> get stateDistribution => memory.stateDistribution;

  /// Force re-evaluation of current state
  void refresh() {
    if (!_isRunning || _isDisposed) return;
    dispatcher.refresh();
  }

  /// Determine if a state change should be applied based on confidence and threshold
  bool _shouldApplyStateChange(UserState newState, double confidence) {
    // Always apply if confidence is high enough
    if (confidence < 0.6) return false;

    // If same state, only reapply if confidence improved significantly
    if (_lastState == newState) return false;

    // Don't rapidly switch between states - require stability
    final recent = memory.recent(3);
    if (recent.length >= 3) {
      final stateCount = recent.where((s) => s.state == newState).length;
      if (stateCount < 2) return false; // Need at least 2 of 3 recent to be this state
    }

    return true;
  }

  /// Get recommended actions for current state
  List<String> get currentRecommendations {
    final state = currentState;
    if (state == null) return [];
    return rules.workflowsFor(state);
  }

  /// Check if a specific workflow is allowed in current state
  bool isWorkflowAllowed(String workflow) {
    final state = currentState;
    if (state == null) return true; // Default allow if no state detected
    return rules.isWorkflowAllowed(workflow, state);
  }
}
