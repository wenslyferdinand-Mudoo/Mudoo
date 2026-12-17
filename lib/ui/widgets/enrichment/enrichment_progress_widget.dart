// cspell:disable
import 'package:flutter/material.dart';

import '../../../features/enrichment/models/track_enrichment.dart';
import '../../../features/enrichment/recognition_queue_service.dart';

/// Drop-in card that shows real-time Smart Music Intelligence progress.
///
/// Usage: place in any scroll view — the card is invisible when idle.
/// No global setState — uses ValueListenableBuilder internally.
class EnrichmentProgressCard extends StatelessWidget {
  const EnrichmentProgressCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<EnrichmentProgress>(
      valueListenable: RecognitionQueueService().progress,
      builder: (context, p, _) {
        if (!p.isRunning && !p.isDone) return const SizedBox.shrink();
        return _Card(progress: p);
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.progress});
  final EnrichmentProgress progress;

  @override
  Widget build(BuildContext context) {
    final theme  = Theme.of(context);
    final cs     = theme.colorScheme;
    final queue  = RecognitionQueueService();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: cs.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header ────────────────────────────────────────
            Row(
              children: [
                _StatusIcon(progress: progress),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _headerLabel,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (progress.isRunning) ...[
                  _IconBtn(
                    icon: progress.isPaused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    tooltip: progress.isPaused ? 'Reprendre' : 'Pause',
                    onTap: progress.isPaused ? queue.resume : queue.pause,
                    color: cs.primary,
                  ),
                  _IconBtn(
                    icon: Icons.close_rounded,
                    tooltip: 'Annuler',
                    onTap: queue.cancel,
                    color: cs.error,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            // ── Progress bar ──────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress.progressFraction,
                minHeight: 4,
                backgroundColor: cs.outline.withValues(alpha: 0.18),
                valueColor: AlwaysStoppedAnimation<Color>(
                  progress.isDone ? Colors.green : cs.primary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            // ── Stats row ─────────────────────────────────────
            Wrap(
              spacing: 20,
              runSpacing: 2,
              children: [
                _Stat(
                  '${progress.processed}/${progress.total}',
                  'analysés',
                ),
                _Stat(
                  '${progress.identified}',
                  'identifiés',
                  color: Colors.green,
                ),
                if (progress.coversDownloaded > 0)
                  _Stat(
                    '${progress.coversDownloaded}',
                    'covers',
                    color: cs.primary,
                  ),
                if (progress.failed > 0)
                  _Stat(
                    '${progress.failed}',
                    'échecs',
                    color: cs.error,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String get _headerLabel {
    if (progress.isDone) return 'Analyse terminée';
    if (progress.isPaused) return 'Analyse en pause';
    return 'Analyse intelligente de votre bibliothèque';
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.progress});
  final EnrichmentProgress progress;

  @override
  Widget build(BuildContext context) {
    if (progress.isDone) {
      return const Icon(
        Icons.check_circle_rounded,
        size: 16,
        color: Colors.green,
      );
    }
    if (progress.isPaused) {
      return Icon(
        Icons.pause_circle_rounded,
        size: 16,
        color: Theme.of(context).colorScheme.tertiary,
      );
    }
    return SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({
    required this.icon,
    required this.onTap,
    required this.color,
    this.tooltip = '',
  });
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Icon(icon, size: 20, color: color),
          ),
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, {this.color});
  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            color: color ?? theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
