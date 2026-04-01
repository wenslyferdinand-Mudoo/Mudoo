import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Niveaux de log
enum LogLevel { debug, info, warning, error, critical }

/// Extension pour LogLevel
extension LogLevelExtension on LogLevel {
  /// Obtenir la couleur du niveau
  Color get levelColor {
    switch (this) {
      case LogLevel.debug:
        return Colors.grey;
      case LogLevel.info:
        return Colors.blue;
      case LogLevel.warning:
        return Colors.orange;
      case LogLevel.error:
        return Colors.red;
      case LogLevel.critical:
        return Colors.purple;
    }
  }

  /// Obtenir l'icône du niveau
  IconData get levelIcon {
    switch (this) {
      case LogLevel.debug:
        return Icons.bug_report;
      case LogLevel.info:
        return Icons.info;
      case LogLevel.warning:
        return Icons.warning;
      case LogLevel.error:
        return Icons.error;
      case LogLevel.critical:
        return Icons.dangerous;
    }
  }

  /// Obtenir le nom du niveau
  String get levelName {
    switch (this) {
      case LogLevel.debug:
        return 'DEBUG';
      case LogLevel.info:
        return 'INFO';
      case LogLevel.warning:
        return 'WARNING';
      case LogLevel.error:
        return 'ERROR';
      case LogLevel.critical:
        return 'CRITICAL';
    }
  }
}

/// Entrée de log
class LogEntry {
  final DateTime timestamp;
  final LogLevel level;
  final String message;
  final String? category;
  final Map<String, dynamic>? data;
  final StackTrace? stackTrace;

  LogEntry({
    required this.timestamp,
    required this.level,
    required this.message,
    this.category,
    this.data,
    this.stackTrace,
  });

  /// Créer depuis JSON
  factory LogEntry.fromJson(Map<String, dynamic> json) {
    return LogEntry(
      timestamp: DateTime.parse(json['timestamp'] as String),
      level: LogLevel.values.firstWhere(
        (e) => e.toString() == json['level'],
        orElse: () => LogLevel.debug,
      ),
      message: json['message'] as String,
      category: json['category'] as String?,
      data: json['data'] as Map<String, dynamic>?,
      stackTrace: json['stackTrace'] != null
          ? StackTrace.fromString(json['stackTrace'] as String)
          : null,
    );
  }

  /// Convertir en JSON
  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'level': level.toString(),
      'message': message,
      'category': category,
      'data': data,
      'stackTrace': stackTrace?.toString(),
    };
  }

  /// Formater le timestamp
  String get formattedTime => DateFormat('HH:mm:ss.SSS').format(timestamp);

  @override
  String toString() {
    return '[$formattedTime] ${level.name.toUpperCase()}${category != null ? ' [$category]' : ''}: $message';
  }
}

/// Système de logging avancé pour Mudoo
class DebugConsole {
  static final DebugConsole _instance = DebugConsole._internal();
  factory DebugConsole() => _instance;
  DebugConsole._internal();

  final List<LogEntry> _logs = [];
  final List<String> _categories = [];
  final Map<LogLevel, bool> _levelFilters = {
    for (var level in LogLevel.values) level: true,
  };
  final Set<String> _categoryFilters = {};

  // Contrôleurs pour les streams
  final StreamController<LogEntry> _logController =
      StreamController<LogEntry>.broadcast();
  final StreamController<List<LogEntry>> _logsController =
      StreamController<List<LogEntry>>.broadcast();

  // Configuration
  bool _isEnabled = true;
  int _maxLogs = 1000;
  LogLevel _minLevel = LogLevel.debug;

  // Getters
  Stream<LogEntry> get logStream => _logController.stream;
  Stream<List<LogEntry>> get logsStream => _logsController.stream;
  List<LogEntry> get logs => List.unmodifiable(_logs);
  List<String> get categories => List.unmodifiable(_categories);
  Map<LogLevel, bool> get levelFilters => Map.unmodifiable(_levelFilters);
  Set<String> get categoryFilters => Set.unmodifiable(_categoryFilters);
  bool get isEnabled => _isEnabled;

  /// Activer/désactiver le logging
  void setEnabled(bool enabled) {
    _isEnabled = enabled;
    if (enabled) {
      info('Logging activé', category: 'DebugConsole');
    }
  }

  /// Définir le niveau minimum de log
  void setMinLevel(LogLevel level) {
    _minLevel = level;
    info('Niveau minimum défini à: ${level.name}', category: 'DebugConsole');
  }

  /// Définir le nombre maximum de logs
  void setMaxLogs(int maxLogs) {
    _maxLogs = maxLogs;
    _trimLogs();
    info('Nombre maximum de logs défini à: $maxLogs', category: 'DebugConsole');
  }

  /// Logger un message de debug
  void debug(String message, {String? category, Map<String, dynamic>? data}) {
    _log(LogLevel.debug, message, category: category, data: data);
  }

  /// Logger un message d'info
  void info(String message, {String? category, Map<String, dynamic>? data}) {
    _log(LogLevel.info, message, category: category, data: data);
  }

  /// Logger un avertissement
  void warning(String message, {String? category, Map<String, dynamic>? data}) {
    _log(LogLevel.warning, message, category: category, data: data);
  }

  /// Logger une erreur
  void error(
    String message, {
    String? category,
    Map<String, dynamic>? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      LogLevel.error,
      message,
      category: category,
      data: data,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Logger une erreur critique
  void critical(
    String message, {
    String? category,
    Map<String, dynamic>? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      LogLevel.critical,
      message,
      category: category,
      data: data,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// Méthode interne de logging
  void _log(
    LogLevel level,
    String message, {
    String? category,
    Map<String, dynamic>? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!_isEnabled || level.index < _minLevel.index) return;

    final entry = LogEntry(
      timestamp: DateTime.now(),
      level: level,
      message: message,
      category: category,
      data: data,
      stackTrace: stackTrace,
    );

    // Ajouter aux logs
    _logs.add(entry);
    _trimLogs();

    // Ajouter la catégorie si nouvelle
    if (category != null && !_categories.contains(category)) {
      _categories.add(category);
      _categories.sort();
    }

    // Envoyer aux streams
    _logController.add(entry);
    _logsController.add(List.from(_logs));

    // Logger vers la console Flutter
    _logToConsole(entry);

    // Logger vers la console système si disponible
    if (!kReleaseMode) {
      _logToSystemConsole(entry);
    }
  }

  /// Logger vers la console Flutter
  void _logToConsole(LogEntry entry) {
    final logMessage = entry.toString();
    if (entry.data != null) {
      debugPrint('$logMessage\nData: ${entry.data}');
    } else {
      debugPrint(logMessage);
    }

    if (entry.stackTrace != null) {
      debugPrint('Stack Trace:\n${entry.stackTrace}');
    }
  }

  /// Logger vers la console système
  void _logToSystemConsole(LogEntry entry) {
    try {
      final logFile = File('debug_logs.txt');
      final logLine = '${entry.toJson()}\n';
      logFile.writeAsStringSync(logLine, mode: FileMode.append);
    } catch (e) {
      debugPrint('Cannot write to log file: \$e');
    }
  }

  /// Limiter le nombre de logs
  void _trimLogs() {
    if (_logs.length > _maxLogs) {
      _logs.removeRange(0, _logs.length - _maxLogs);
    }
  }

  /// Vider tous les logs
  void clearLogs() {
    _logs.clear();
    _logsController.add([]);
    info('Logs cleared', category: 'DebugConsole');
  }

  /// Filtrer par niveau
  void setLevelFilter(LogLevel level, bool enabled) {
    _levelFilters[level] = enabled;
    _logsController.add(_getFilteredLogs());
  }

  /// Filtrer par catégorie
  void setCategoryFilter(String category, bool enabled) {
    if (enabled) {
      _categoryFilters.add(category);
    } else {
      _categoryFilters.remove(category);
    }
    _logsController.add(_getFilteredLogs());
  }

  /// Réinitialiser tous les filtres
  void resetFilters() {
    for (var level in LogLevel.values) {
      _levelFilters[level] = true;
    }
    _categoryFilters.clear();
    _logsController.add(_getFilteredLogs());
  }

  /// Obtenir les logs filtrés
  List<LogEntry> _getFilteredLogs() {
    return _logs.where((entry) {
      // Filtrer par niveau
      if (!_levelFilters[entry.level]!) return false;

      // Filtrer par catégorie
      if (_categoryFilters.isNotEmpty &&
          (entry.category == null ||
              !_categoryFilters.contains(entry.category!))) {
        return false;
      }

      return true;
    }).toList();
  }

  /// Importer des logs depuis JSON
  void importLogs(String jsonData) {
    try {
      final data = jsonDecode(jsonData) as Map<String, dynamic>;
      final logsData = data['logs'] as List<dynamic>;

      for (final logData in logsData) {
        final entry = LogEntry.fromJson(logData as Map<String, dynamic>);
        _logs.add(entry);
      }

      _trimLogs();
      _logsController.add(List.from(_logs));
      info('Logs imported: ${logsData.length}', category: 'DebugConsole');
    } catch (e) {
      error('Failed to import logs', category: 'DebugConsole', error: e);
    }
  }

  /// Exporter les logs en JSON
  String exportLogs() {
    final exportData = {
      'exported_at': DateTime.now().toIso8601String(),
      'total_logs': _logs.length,
      'categories': _categories,
      'logs': _logs.map((log) => log.toJson()).toList(),
    };
    return jsonEncode(exportData);
  }

  /// Obtenir des statistiques sur les logs
  Map<String, dynamic> getStatistics() {
    final stats = <String, dynamic>{};

    // Compter par niveau
    for (var level in LogLevel.values) {
      stats['count_${level.name}'] = _logs
          .where((log) => log.level == level)
          .length;
    }

    // Compter par catégorie
    for (var category in _categories) {
      stats['count_category_$category'] = _logs
          .where((log) => log.category == category)
          .length;
    }

    stats['total_logs'] = _logs.length;
    stats['total_categories'] = _categories.length;
    stats['oldest_log'] = _logs.isNotEmpty ? _logs.first.timestamp : null;
    stats['newest_log'] = _logs.isNotEmpty ? _logs.last.timestamp : null;

    return stats;
  }

  /// Libérer les ressources
  void dispose() {
    _logController.close();
    _logsController.close();
  }
}

/// Extension pour faciliter le logging
extension DebugExtension on Object {
  void logDebug(String message, {Map<String, dynamic>? data}) {
    DebugConsole().debug(message, category: runtimeType.toString(), data: data);
  }

  void logInfo(String message, {Map<String, dynamic>? data}) {
    DebugConsole().info(message, category: runtimeType.toString(), data: data);
  }

  void logWarning(String message, {Map<String, dynamic>? data}) {
    DebugConsole().warning(
      message,
      category: runtimeType.toString(),
      data: data,
    );
  }

  void logError(
    String message, {
    Map<String, dynamic>? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    DebugConsole().error(
      message,
      category: runtimeType.toString(),
      data: data,
      error: error,
      stackTrace: stackTrace,
    );
  }

  void logCritical(
    String message, {
    Map<String, dynamic>? data,
    Object? error,
    StackTrace? stackTrace,
  }) {
    DebugConsole().critical(
      message,
      category: runtimeType.toString(),
      data: data,
      error: error,
      stackTrace: stackTrace,
    );
  }
}

/// Widget pour afficher la console de debug
class DebugConsoleWidget extends StatefulWidget {
  const DebugConsoleWidget({super.key});

  @override
  State<DebugConsoleWidget> createState() => _DebugConsoleWidgetState();
}

class _DebugConsoleWidgetState extends State<DebugConsoleWidget> {
  final DebugConsole _debugConsole = DebugConsole();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<LogEntry> _filteredLogs = [];
  bool _autoScroll = true;
  bool _showData = false;
  bool _showTimestamp = true;

  @override
  void initState() {
    super.initState();
    _debugConsole.logsStream.listen((logs) {
      setState(() {
        _filteredLogs = logs;
        if (_autoScroll) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debugConsole.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1C2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2D2D44),
        title: const Text('Debug Console'),
        actions: [
          IconButton(
            onPressed: _clearLogs,
            icon: const Icon(Icons.clear_all),
            tooltip: 'Clear logs',
          ),
          IconButton(
            onPressed: _exportLogs,
            icon: const Icon(Icons.download),
            tooltip: 'Export logs',
          ),
          IconButton(
            onPressed: _showStatistics,
            icon: const Icon(Icons.analytics),
            tooltip: 'Statistiques',
          ),
        ],
      ),
      body: Column(
        children: [
          // Barre de recherche et filtres
          _buildSearchAndFilters(),

          // Liste des logs
          Expanded(child: _buildLogsList()),
        ],
      ),
    );
  }

  /// Construire la barre de recherche et filtres
  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Color(0xFF2D2D44),
        border: Border(bottom: BorderSide(color: Colors.white12)),
      ),
      child: Column(
        children: [
          // Barre de recherche
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search in logs...',
              hintStyle: const TextStyle(color: Colors.white54),
              prefixIcon: const Icon(Icons.search, color: Colors.white70),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                      icon: const Icon(Icons.clear, color: Colors.white70),
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.white24),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.white24),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF6C5CE7)),
              ),
            ),
            style: const TextStyle(color: Colors.white),
          ),

          const SizedBox(height: 12),

          // Filtres de niveau
          Row(
            children: [
              const Text('Levels:', style: TextStyle(color: Colors.white70)),
              const SizedBox(width: 8),
              ...LogLevel.values.map(
                (level) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(
                      level.name,
                      style: TextStyle(
                        color: _debugConsole.levelFilters[level] == true
                            ? Colors.white
                            : Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    selected: _debugConsole.levelFilters[level] == true,
                    onSelected: (selected) {
                      _debugConsole.setLevelFilter(level, selected);
                    },
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    selectedColor: level.levelColor.withValues(alpha: 0.8),
                    checkmarkColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Options
          Row(
            children: [
              Switch(
                value: _autoScroll,
                onChanged: (value) => setState(() => _autoScroll = value),
                activeThumbColor: const Color(0xFF6C5CE7),
              ),
              const Text(
                'Auto-scroll',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(width: 16),
              Switch(
                value: _showData,
                onChanged: (value) => setState(() => _showData = value),
                activeThumbColor: const Color(0xFF6C5CE7),
              ),
              const Text('Show data', style: TextStyle(color: Colors.white70)),
              const SizedBox(width: 16),
              Switch(
                value: _showTimestamp,
                onChanged: (value) => setState(() => _showTimestamp = value),
                activeThumbColor: const Color(0xFF6C5CE7),
              ),
              const Text(
                'Show timestamp',
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Construire la liste des logs
  Widget _buildLogsList() {
    if (_filteredLogs.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, color: Colors.white24, size: 64),
            SizedBox(height: 16),
            Text(
              'No logs found',
              style: TextStyle(color: Colors.white70, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(8),
      itemCount: _filteredLogs.length,
      itemBuilder: (context, index) {
        final log = _filteredLogs[index];
        return _buildLogEntry(log);
      },
    );
  }

  /// Construire une entrée de log
  Widget _buildLogEntry(LogEntry log) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: log.level.levelColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: log.level.levelColor, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header avec niveau, timestamp et catégorie
          Row(
            children: [
              Icon(log.level.levelIcon, color: log.level.levelColor, size: 16),
              const SizedBox(width: 8),
              if (_showTimestamp)
                Text(
                  log.formattedTime,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              if (log.category != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    log.category!,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                log.level.name.toUpperCase(),
                style: TextStyle(
                  color: log.level.levelColor,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const SizedBox(height: 4),

          // Message
          Text(
            log.message,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),

          // Données additionnelles
          if (_showData && log.data != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                _formatData(log.data!),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontFamily: 'monospace',
                ),
              ),
            ),
          ],

          // Stack trace
          if (log.stackTrace != null) ...[
            const SizedBox(height: 8),
            ExpansionTile(
              title: const Text(
                'Stack Trace',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    log.stackTrace.toString(),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Formater les données pour l'affichage
  String _formatData(Map<String, dynamic> data) {
    try {
      return const JsonEncoder.withIndent('  ').convert(data);
    } catch (e) {
      return data.toString();
    }
  }

  /// Actions
  void _onSearchChanged(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredLogs = _debugConsole.logs;
      } else {
        _filteredLogs = _debugConsole.logs.where((log) {
          return log.message.toLowerCase().contains(query.toLowerCase()) ||
              (log.category?.toLowerCase().contains(query.toLowerCase()) ??
                  false);
        }).toList();
      }
    });
  }

  void _clearLogs() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2D2D44),
        title: const Text(
          'Clear all logs?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to clear all logs?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _debugConsole.clearLogs();
              Navigator.pop(context);
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportLogs() async {
    try {
      final logsJson = _debugConsole.exportLogs();

      // Create a temporary file with the logs
      final directory = await getTemporaryDirectory();
      final timestamp = DateFormat(
        'yyyy-MM-dd_HH-mm-ss',
      ).format(DateTime.now());
      final file = File('${directory.path}/mudoo_logs_$timestamp.json');
      await file.writeAsString(logsJson);

      // Share the file
      await Share.shareXFiles(
        [XFile(file.path, name: 'mudoo_logs_$timestamp.json')],
        subject: 'Mudoo Debug Logs',
        text:
            'Debug logs exported from Mudoo app on ${DateTime.now().toString()}',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Logs exported successfully (${logsJson.length} chars)',
          ),
          backgroundColor: const Color(0xFF6C5CE7),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to export logs: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showStatistics() {
    final stats = _debugConsole.getStatistics();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2D2D44),
        title: const Text(
          'Log Statistics',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: stats.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 150,
                      child: Text(
                        entry.key,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      entry.value?.toString() ?? 'N/A',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
