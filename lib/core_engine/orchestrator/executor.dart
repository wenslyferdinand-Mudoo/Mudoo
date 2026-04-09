import '../events/event.dart';
import '../workflows/workflow.dart';
import '../../utils/logger.dart';

/// Executes workflows with error handling, retry logic, and monitoring hooks.
class WorkflowExecutor {
  /// Execute a single workflow with full error isolation, retry support,
  /// and lifecycle hooks (onWorkflowStart / onWorkflowComplete / onWorkflowError).
  Future<void> execute(Workflow workflow, MudooEvent event) async {
    if (!workflow.canRun()) return;

    workflow.onWorkflowStart(event);

    int attempt = 0;
    final maxAttempts = workflow.maxRetries + 1;

    while (attempt < maxAttempts) {
      try {
        await workflow.execute(event);
        workflow.onWorkflowComplete(event);
        return;
      } catch (e, stackTrace) {
        attempt++;
        workflow.onWorkflowError(event, e, stackTrace);
        Logger.error(
          'WorkflowExecutor: ${workflow.name} failed (attempt $attempt/$maxAttempts)',
          error: e,
          stackTrace: stackTrace,
        );
        if (attempt < maxAttempts && workflow.retryDelayMs > 0) {
          await Future<void>.delayed(
            Duration(milliseconds: workflow.retryDelayMs),
          );
        }
      }
    }
  }

  /// Execute multiple workflows in parallel.
  Future<void> executeParallel(
    List<Workflow> workflows,
    MudooEvent event,
  ) async {
    await Future.wait(workflows.map((w) => execute(w, event)));
  }

  /// Execute workflows sequentially, respecting dependency order.
  Future<void> executeSequential(
    List<Workflow> workflows,
    MudooEvent event,
  ) async {
    for (final workflow in workflows) {
      await execute(workflow, event);
    }
  }
}
