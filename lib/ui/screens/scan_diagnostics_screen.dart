import 'package:flutter/material.dart';
import '../../services/music_scanner_service.dart';
import '../../ui/theme/theme_extensions.dart';

/// Read-only counters from the most recent full scan.
class ScanDiagnosticsScreen extends StatelessWidget {
  const ScanDiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final snapshot = MusicScannerService().lastDiagnosticSnapshot;
    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      appBar: AppBar(
        title: const Text('Diagnostic du scan'),
        backgroundColor: context.adaptiveBackground,
        foregroundColor: context.adaptiveText,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Dernier scan complet — compteurs en mémoire uniquement.',
            style: TextStyle(color: context.adaptiveMutedText),
          ),
          const SizedBox(height: 16),
          _DiagnosticRow(label: 'Fichiers trouvés', value: snapshot.filesFound),
          _DiagnosticRow(label: 'Alias ignorés', value: snapshot.aliasesIgnored),
          _DiagnosticRow(
            label: 'Chemins résolus différents du chemin brut',
            value: snapshot.resolvedPathDifferences,
          ),
          const SizedBox(height: 16),
          Text(
            'Ces valeurs sont réinitialisées au prochain scan complet. Elles ne sont pas enregistrées dans la base de données.',
            style: TextStyle(color: context.adaptiveMutedText),
          ),
        ],
      ),
    );
  }
}

class _DiagnosticRow extends StatelessWidget {
  final String label;
  final int value;

  const _DiagnosticRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: context.adaptiveSurface,
      child: ListTile(
        title: Text(label, style: TextStyle(color: context.adaptiveText)),
        trailing: Text(
          value.toString(),
          style: TextStyle(
            color: context.adaptiveText,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
    );
  }
}
