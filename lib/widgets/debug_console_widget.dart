import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../core/debug_console.dart';

/// Widget pour afficher la Debug Console
class DebugConsoleWidget extends StatefulWidget {
  const DebugConsoleWidget({super.key});

  @override
  State<DebugConsoleWidget> createState() => _DebugConsoleWidgetState();
}

class _DebugConsoleWidgetState extends State<DebugConsoleWidget> {
  final DebugConsole _debugConsole = DebugConsole();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _autoScroll = true;
  bool _showData = true;
  bool _showTimestamp = true;
  final ScrollController _scrollController = ScrollController();
  final Set<LogLevel> _selectedLevels = {};

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.toLowerCase();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1C1C2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2D2D44),
        elevation: 0,
        title: const Text(
          'Debug Console',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          // Bouton effacer
          IconButton(
            onPressed: _clearLogs,
            icon: const Icon(Icons.delete_outline, color: Colors.white70),
            tooltip: 'Effacer les logs',
          ),
          // Bouton export
          IconButton(
            onPressed: _exportLogs,
            icon: const Icon(Icons.download, color: Colors.white70),
            tooltip: 'Exporter les logs',
          ),
          // Bouton statistiques
          IconButton(
            onPressed: _showStatistics,
            icon: const Icon(Icons.pie_chart, color: Colors.white70),
            tooltip: 'Statistiques',
          ),
        ],
      ),
      body: Column(
        children: [
          // Barre de recherche et filtres
          _buildSearchBar(),
          _buildFilterChips(),
          _buildOptions(),

          // Liste des logs
          Expanded(
            child: StreamBuilder<List<LogEntry>>(
              stream: _debugConsole.logsStream,
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyState();
                }

                final logs = _filterLogs(snapshot.data!);

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_autoScroll && _scrollController.hasClients) {
                    _scrollController.jumpTo(
                      _scrollController.position.maxScrollExtent,
                    );
                  }
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(8),
                  itemCount: logs.length,
                  itemBuilder: (context, index) {
                    return _buildLogEntry(logs[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Construire la barre de recherche
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Rechercher dans les logs...',
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
          prefixIcon: const Icon(Icons.search, color: Colors.white70),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                  },
                  icon: const Icon(Icons.clear, color: Colors.white70),
                )
              : null,
          filled: true,
          fillColor: const Color(0xFF2D2D44),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  /// Construire les chips de filtre
  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Wrap(
        spacing: 8,
        children: LogLevel.values.map((level) {
          return FilterChip(
            selected: _selectedLevels.contains(level),
            label: Text(
              level.levelName,
              style: TextStyle(color: level.levelColor, fontSize: 12),
            ),
            backgroundColor: const Color(0xFF2D2D44),
            selectedColor: level.levelColor.withValues(alpha: 0.2),
            checkmarkColor: level.levelColor,
            side: BorderSide(color: level.levelColor.withValues(alpha: 0.3)),
            onSelected: (selected) {
              setState(() {
                if (selected) {
                  _selectedLevels.add(level);
                } else {
                  _selectedLevels.remove(level);
                }
              });
            },
          );
        }).toList(),
      ),
    );
  }

  /// Construire les options
  Widget _buildOptions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Auto-scroll
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _autoScroll,
                onChanged: (value) {
                  setState(() {
                    _autoScroll = value ?? true;
                  });
                },
                activeColor: const Color(0xFF6C5CE7),
              ),
              const Text(
                'Auto-scroll',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),

          // Afficher données
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _showData,
                onChanged: (value) {
                  setState(() {
                    _showData = value ?? true;
                  });
                },
                activeColor: const Color(0xFF6C5CE7),
              ),
              const Text(
                'Données',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),

          // Afficher timestamp
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: _showTimestamp,
                onChanged: (value) {
                  setState(() {
                    _showTimestamp = value ?? true;
                  });
                },
                activeColor: const Color(0xFF6C5CE7),
              ),
              const Text(
                'Timestamp',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Construire l'état vide
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.bug_report,
            size: 64,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun log à afficher',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  /// Construire une entrée de log
  Widget _buildLogEntry(LogEntry log) {
    final category = log.category ?? 'General';
    final String message = log.message;
    if (_searchQuery.isNotEmpty &&
        !message.toLowerCase().contains(_searchQuery) &&
        !category.toLowerCase().contains(_searchQuery)) {
      return const SizedBox.shrink();
    }

    return Card(
      color: const Color(0xFF2D2D44),
      margin: const EdgeInsets.only(bottom: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header avec niveau, timestamp et catégorie
            Row(
              children: [
                // Icône de niveau
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: log.level.levelColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(
                    log.level.levelIcon,
                    color: log.level.levelColor,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 8),

                // Timestamp
                if (_showTimestamp)
                  Text(
                    _formatTimestamp(log.timestamp),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 11,
                    ),
                  ),

                const SizedBox(width: 8),

                // Catégorie
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6C5CE7).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    log.category ?? 'General',
                    style: const TextStyle(
                      color: Color(0xFF6C5CE7),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                const Spacer(),

                // Niveau
                Text(
                  log.level.levelName,
                  style: TextStyle(
                    color: log.level.levelColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Message
            Text(
              log.message,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),

            // Données supplémentaires
            if (_showData && log.data != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  log.data.toString(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ],

            // Stack trace
            if (log.stackTrace != null) ...[
              const SizedBox(height: 8),
              ExpansionTile(
                title: Text(
                  'Stack Trace',
                  style: TextStyle(
                    color: Colors.red.withValues(alpha: 0.8),
                    fontSize: 11,
                  ),
                ),
                tilePadding: EdgeInsets.zero,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      log.stackTrace.toString(),
                      style: TextStyle(
                        color: Colors.red.withValues(alpha: 0.8),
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
      ),
    );
  }

  /// Formater le timestamp
  String _formatTimestamp(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}:${timestamp.second.toString().padLeft(2, '0')}.${timestamp.millisecond.toString().padLeft(3, '0')}';
  }

  /// Filtrer les logs
  List<LogEntry> _filterLogs(List<LogEntry> logs) {
    return logs.where((log) {
      final matchesLevel =
          _selectedLevels.isEmpty || _selectedLevels.contains(log.level);
      if (!matchesLevel) return false;
      if (_searchQuery.isEmpty) return true;
      return log.message.toLowerCase().contains(_searchQuery) ||
          (log.category?.toLowerCase().contains(_searchQuery) ?? false);
    }).toList();
  }

  /// Effacer les logs
  void _clearLogs() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2D2D44),
        title: const Text('Confirmer', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Voulez-vous vraiment effacer tous les logs ?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              _debugConsole.clearLogs();
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Effacer'),
          ),
        ],
      ),
    );
  }

  /// Exporter les logs
  Future<void> _exportLogs() async {
    final logsJson = _debugConsole.exportLogs();

    try {
      // Créer un fichier temporaire avec les logs
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
      final file = File('${tempDir.path}/mudoo_logs_$timestamp.txt');
      await file.writeAsString(logsJson);

      // Partager le fichier
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Mudoo - Logs de debug',
        text: 'Logs exportés de Mudoo',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du partage: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Afficher les statistiques
  void _showStatistics() {
    final stats = _debugConsole.getStatistics();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2D2D44),
        title: const Text(
          'Statistiques',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: stats.entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    entry.key,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  Text(
                    entry.value.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}
