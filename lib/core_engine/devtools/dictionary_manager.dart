import 'dart:convert';
import 'dart:io';
import '../../utils/logger.dart';

/// Mudoo project vocabulary — known technical terms.
const List<String> _kBaseVocabulary = [
  'Mudoo',
  'CoreEngine',
  'WorkflowOrchestrator',
  'AIPlaylist',
  'PrefsManager',
  'MudooDatabase',
  'EventBus',
  'WorkflowRegistry',
  'WorkflowScheduler',
  'StateEngine',
  'StatePredictor',
  'StateMemory',
  'StateDispatcher',
  'MusicDna',
  'PredictionEngine',
  'MoodEngine',
  'Telemetry',
  'BackgroundManager',
  'FeatureManager',
  'WorkflowHealthMonitor',
  'AudioEventBridge',
  'ScanWorkflow',
  'PlaybackWorkflow',
  'AnalyticsWorkflow',
  'IncrementalScan',
  'SelfOptimization',
  'devtools',
  'quickfix',
  'cspell',
];

/// Manages `.mudoo_dictionary.json` at the project root.
/// Learns new words from analysis output and updates `cspell.json`.
class DictionaryManager {
  final String projectPath;

  DictionaryManager({required this.projectPath});

  String get _dictPath => '$projectPath/.mudoo_dictionary.json';
  String get _cspellPath => '$projectPath/cspell.json';

  // ── Initialization ─────────────────────────────────────────

  /// Load or create the dictionary file with the base Mudoo vocabulary.
  Future<Map<String, dynamic>> initialize() async {
    final file = File(_dictPath);
    if (!file.existsSync()) {
      final initial = _buildDictMap(_kBaseVocabulary);
      await file.writeAsString(_encode(initial));
      Logger.info('DictionaryManager: created .mudoo_dictionary.json');
      return initial;
    }

    final raw = await file.readAsString();
    final map = jsonDecode(raw) as Map<String, dynamic>;
    Logger.info(
      'DictionaryManager: loaded ${_wordCount(map)} words',
    );
    return map;
  }

  // ── Learning ───────────────────────────────────────────────

  /// Add [newWords] to the dictionary.
  /// Returns the count of actually new words added.
  Future<int> learnWords(List<String> newWords) async {
    if (newWords.isEmpty) return 0;

    final dict = await initialize();
    final existing = _getWords(dict);
    final toAdd = newWords.where((w) => !existing.contains(w) && w.isNotEmpty).toList();
    if (toAdd.isEmpty) {
      Logger.debug('DictionaryManager: all ${newWords.length} words already known');
      return 0;
    }

    existing.addAll(toAdd);
    existing.sort();
    dict['allowedWords'] = existing;
    dict['wordCount'] = existing.length;
    dict['lastUpdated'] = DateTime.now().toIso8601String();

    await File(_dictPath).writeAsString(_encode(dict));
    await _syncToCspell(existing);

    Logger.info('DictionaryManager: learned ${toAdd.length} new word(s): $toAdd');
    return toAdd.length;
  }

  /// Check if a word is already in the dictionary.
  Future<bool> isKnown(String word) async {
    final dict = await initialize();
    return _getWords(dict).contains(word);
  }

  /// Get all known words from the dictionary.
  Future<List<String>> getAllWords() async {
    final dict = await initialize();
    return _getWords(dict);
  }

  // ── cspell.json sync ───────────────────────────────────────

  /// Synchronize [words] into the `cspell.json` file at project root.
  Future<void> _syncToCspell(List<String> words) async {
    final file = File(_cspellPath);
    Map<String, dynamic> cspell = {};

    if (file.existsSync()) {
      final raw = await file.readAsString();
      try {
        cspell = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        cspell = {'version': '0.2'};
      }
    }

    final existing = (cspell['words'] as List<dynamic>?)?.cast<String>() ?? [];
    final merged = {...existing, ...words}.toList()..sort();
    cspell['words'] = merged;

    await file.writeAsString(_encode(cspell));
    Logger.info('DictionaryManager: synced ${merged.length} words to cspell.json');
  }

  // ── Private helpers ────────────────────────────────────────

  List<String> _getWords(Map<String, dynamic> dict) {
    final raw = dict['allowedWords'] as List<dynamic>? ?? [];
    return raw.cast<String>().toList();
  }

  int _wordCount(Map<String, dynamic> dict) => _getWords(dict).length;

  Map<String, dynamic> _buildDictMap(List<String> words) => {
    'version': '1.0',
    'projectName': 'mudoo',
    'allowedWords': words..sort(),
    'wordCount': words.length,
    'createdAt': DateTime.now().toIso8601String(),
    'lastUpdated': DateTime.now().toIso8601String(),
  };

  String _encode(Object obj) =>
      const JsonEncoder.withIndent('  ').convert(obj);
}
