import '../events/event.dart';
import '../events/event_types.dart';
import 'workflow.dart';
import '../../features/media_library/services/duplicate_detection_service.dart';
import '../../utils/logger.dart';

/// Workflow to orchestrate duplicate detection.
class DuplicateWorkflow extends Workflow {
  final DuplicateDetectionService _service;

  DuplicateWorkflow({DuplicateDetectionService? service})
      : _service = service ?? DuplicateDetectionService();

  @override
  String get name => 'DuplicateWorkflow';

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
      case 'SCAN_DUPLICATES_REQUESTED':
        await _scanDuplicates();
        break;
      case EventTypes.newSongsAdded:
        // Schedule duplicate scan when new songs are added
        await _scanDuplicates();
        break;
    }
  }

  Future<void> _scanDuplicates() async {
    try {
      Logger.info('DuplicateWorkflow: Starting duplicate detection scan');
      await _service.findDuplicates();
      Logger.info('DuplicateWorkflow: Duplicate detection scan completed');
    } catch (e) {
      Logger.error('DuplicateWorkflow: Scan failed - $e');
    }
  }
}
