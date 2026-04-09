import '../events/event.dart';

/// Execution priority levels for Mudoo workflows.
enum WorkflowPriority {
  /// Must execute immediately — blocking operations like playback recording.
  high,

  /// Standard priority — analytics, preferences, library updates.
  medium,

  /// Can be deferred or skipped under resource pressure.
  low,
}

/// Execution type — determines when the workflow is allowed to run.
enum WorkflowType {
  /// Must run synchronously on the main timeline (< 50ms target).
  realtime,

  /// Can run in background without blocking UI.
  background,

  /// Only run when the device is idle and resources are available.
  idle,
}

/// Abstract workflow interface.
/// All workflows must implement this to be registered with the orchestrator.
abstract class Workflow {
  /// Unique identifier for this workflow type.
  String get name;

  /// Execution priority — defaults to medium.
  WorkflowPriority get priority => WorkflowPriority.medium;

  /// Execution type — defaults to background.
  WorkflowType get type => WorkflowType.background;

  /// List of workflow names this workflow depends on (must complete first).
  List<String> get dependencies => const [];

  /// Maximum number of retry attempts on transient failure. 0 = no retry.
  int get maxRetries => 0;

  /// Retry delay in milliseconds between attempts.
  int get retryDelayMs => 500;

  /// Check if this workflow can run given current conditions.
  bool canRun();

  /// Execute the workflow with the given event context.
  Future<void> execute(MudooEvent event);

  /// Hook called by the scheduler before execution begins.
  void onWorkflowStart(MudooEvent event) {}

  /// Hook called by the scheduler after successful execution.
  void onWorkflowComplete(MudooEvent event) {}

  /// Hook called by the scheduler if execution throws an error.
  void onWorkflowError(MudooEvent event, Object error, StackTrace stackTrace) {}
}
