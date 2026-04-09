import 'dart:io';
import 'workflow.dart';
import '../events/event.dart';
import '../events/event_types.dart';
import '../devtools/analyzer_parser.dart';
import '../devtools/dictionary_manager.dart';
import '../../utils/logger.dart';

/// Dictionary Learning Workflow — automatically detects unknown project
/// vocabulary from `flutter analyze` output and persists new terms to
/// `.mudoo_dictionary.json` and `cspell.json`.
///
/// DEVELOPMENT-MODE ONLY.
/// Priority: LOW | Type: BACKGROUND
class DictionaryLearningWorkflow extends Workflow {
  final String projectPath;
  late final AnalyzerParser _parser;
  late final DictionaryManager _dictManager;

  DictionaryLearningWorkflow({String? projectPath})
      : projectPath = projectPath ?? Directory.current.path {
    _parser = AnalyzerParser();
    _dictManager = DictionaryManager(projectPath: this.projectPath);
  }

  @override
  String get name => 'DictionaryLearningWorkflow';

  @override
  WorkflowPriority get priority => WorkflowPriority.low;

  @override
  WorkflowType get type => WorkflowType.background;

  @override
  int get maxRetries => 0;

  @override
  bool canRun() => true;

  @override
  Future<void> execute(MudooEvent event) async {
    Logger.workflow(name, 'Processing ${event.type}');

    switch (event.type) {
      case EventTypes.dictionaryLearnRequested:
        await _learnFromEvent(event);
        break;
      case EventTypes.devAnalysisCompleted:
        await _learnFromAnalysis(event);
        break;
    }
  }

  /// Learn words from an explicit list in the event payload.
  Future<void> _learnFromEvent(MudooEvent event) async {
    final words = (event.payload?['words'] as List<dynamic>?)?.cast<String>() ?? [];
    if (words.isEmpty) {
      Logger.debug('DictionaryLearningWorkflow: no words in payload');
      return;
    }
    final learned = await _dictManager.learnWords(words);
    Logger.info('DictionaryLearningWorkflow: learned $learned / ${words.length} word(s)');
  }

  /// Learn unknown words discovered during a `flutter analyze` pass.
  Future<void> _learnFromAnalysis(MudooEvent event) async {
    // Re-analyze to collect fresh spelling issues
    final issues = await _parser.runAndParse(projectPath);
    final spelling = _parser.spellingIssues(issues);

    final unknownWords = spelling
        .map((i) => i.unknownWord)
        .whereType<String>()
        .where((w) => w.length > 2)
        .toList();

    if (unknownWords.isEmpty) {
      Logger.info('DictionaryLearningWorkflow: no unknown words detected');
      return;
    }

    final learned = await _dictManager.learnWords(unknownWords);
    Logger.info(
      'DictionaryLearningWorkflow: learned $learned new word(s) '
      'from ${spelling.length} spelling issue(s)',
    );
  }
}
