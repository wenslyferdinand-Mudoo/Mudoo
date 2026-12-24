import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/local/db/dao/track_dao.dart';
import '../../services/media_library_service.dart';
import '../../services/music_scanner_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_extensions.dart';

// ─────────────────────────────────────────────────────────────────────────────
/// Écran « Diagnostic du scan » — compteurs de cohérence bibliothèque/SQLite.
///
/// Affiche :
///   • fichiers trouvés au dernier scan (chemins bruts)
///   • chemins canoniques uniques retenus
///   • alias ignorés (bruts − canoniques)
///   • pistes en mémoire vs lignes SQLite
///   • chemins résolus différents des chemins bruts en base (doit être 0)
// ─────────────────────────────────────────────────────────────────────────────
class ScanDiagnosticsScreen extends StatefulWidget {
  const ScanDiagnosticsScreen({super.key});

  @override
  State<ScanDiagnosticsScreen> createState() => _ScanDiagnosticsScreenState();
}

class _ScanDiagnosticsScreenState extends State<ScanDiagnosticsScreen> {
  bool _loading = true;
  int _rawCount = 0;
  int _canonicalCount = 0;
  int? _scanAt;
  int _memoryCount = 0;
  int _sqliteCount = 0;
  int _resolvedDiffer = 0;
  List<String> _differExamples = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _rawCount = prefs.getInt(MediaLibraryService.diagRawCountKey) ?? 0;
      _canonicalCount =
          prefs.getInt(MediaLibraryService.diagCanonicalCountKey) ?? 0;
      _scanAt = prefs.getInt(MediaLibraryService.diagScanAtKey);

      // Bibliothèque en mémoire (aucun rescan forcé)
      final memory = await MediaLibraryService().getAllSongs();
      _memoryCount = memory.length;

      // Lignes SQLite + chemins dont la forme canonique diffère du brut
      final rows = await TrackDao().getAll();
      _sqliteCount = rows.length;
      final differing = <String>[];
      for (final row in rows) {
        final canonical = MusicScannerService.canonicalScanPath(row.path);
        if (canonical != row.path) differing.add(row.path);
      }
      _resolvedDiffer = differing.length;
      _differExamples = differing.take(5).toList(growable: false);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final aliasIgnored = (_rawCount - _canonicalCount).clamp(0, _rawCount);
    final scanAtLabel = _scanAt == null
        ? '—'
        : DateTime.fromMillisecondsSinceEpoch(
            _scanAt!,
          ).toString().substring(0, 19);

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      appBar: AppBar(
        backgroundColor: context.adaptiveBackground,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: context.adaptiveText),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Diagnostic du scan',
          style: TextStyle(
            color: context.adaptiveText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: MudooTheme.accent),
            )
          : ListView(
              padding: const EdgeInsets.all(MudooTheme.spaceMd),
              children: [
                _row('Fichiers trouvés (dernier scan)', '$_rawCount'),
                _row('Chemins canoniques uniques', '$_canonicalCount'),
                _row('Alias ignorés', '$aliasIgnored'),
                _row('Pistes en mémoire', '$_memoryCount'),
                _row('Lignes SQLite (tracks)', '$_sqliteCount'),
                _row(
                  'Chemins résolus ≠ bruts',
                  '$_resolvedDiffer',
                  highlight: _resolvedDiffer != 0,
                ),
                _row('Dernier scan', scanAtLabel),
                if (_differExamples.isNotEmpty) ...[
                  const SizedBox(height: MudooTheme.spaceMd),
                  Text(
                    'Exemples de chemins non canoniques :',
                    style: TextStyle(
                      color: context.adaptiveMutedText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final ex in _differExamples)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        ex,
                        style: TextStyle(
                          color: context.adaptiveMutedText,
                          fontSize: 11,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: MudooTheme.spaceLg),
                Text(
                  'Après un scan complet, « Chemins résolus ≠ bruts » doit '
                  'valoir 0 : les chemins sont canonicalisés avant insertion '
                  'et en mémoire, donc les ids (hash du chemin) concordent '
                  'partout (playlists, historique, favoris).',
                  style: TextStyle(
                    color: context.adaptiveMutedText,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _row(String label, String value, {bool highlight = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: MudooTheme.spaceSm),
      padding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: context.adaptiveSurface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: context.adaptiveText, fontSize: 14),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: highlight ? MudooTheme.error : MudooTheme.accent,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
