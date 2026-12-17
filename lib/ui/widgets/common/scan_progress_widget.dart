import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/library_provider.dart';
import '../../../ui/theme/app_theme.dart';

/// ============================================
/// SCAN PROGRESS WIDGET — MUDOO
/// ============================================
/// Affiche la progression du scan de la bibliothèque
/// musicale. Se cache automatiquement quand le scan
/// est terminé. Connecté à libraryProvider.

class ScanProgressWidget extends ConsumerWidget {
  const ScanProgressWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider);

    final progress = library.totalCount > 0
        ? library.scannedCount / library.totalCount
        : 0.0;

    if (!library.isScanning && library.scannedCount == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceSm,
      ),
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: MudooTheme.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: MudooTheme.accent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _buildAnimatedIcon(library.isScanning),
              const SizedBox(width: MudooTheme.spaceSm),
              Expanded(
                child: Text(
                  library.isScanning
                      ? (library.scanMessage ?? 'Scan en cours…')
                      : 'Scan terminé',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: MudooTheme.onBackground,
                  ),
                ),
              ),
              Text(
                '${library.tracks.length} titres',
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: MudooTheme.accent),
              ),
            ],
          ),
          const SizedBox(height: MudooTheme.spaceSm),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
            child: LinearProgressIndicator(
              value: library.isScanning
                  ? (library.totalCount > 0 ? progress : null)
                  : 1.0,
              backgroundColor: MudooTheme.outline,
              valueColor: AlwaysStoppedAnimation<Color>(
                library.isScanning ? MudooTheme.accent : MudooTheme.success,
              ),
              minHeight: 6,
            ),
          ),
          if (library.isScanning && library.totalCount > 0) ...[
            const SizedBox(height: MudooTheme.spaceXs),
            Text(
              '${library.scannedCount} / ${library.totalCount} — ${(progress * 100).toStringAsFixed(0)}%',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: MudooTheme.onSurfaceMuted,
              ),
            ),
          ],
          if (library.error != null) ...[
            const SizedBox(height: MudooTheme.spaceSm),
            Row(
              children: [
                const Icon(
                  Icons.warning_rounded,
                  size: 14,
                  color: MudooTheme.warning,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    library.error!,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: MudooTheme.warning),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnimatedIcon(bool isScanning) {
    if (isScanning) {
      return SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: const AlwaysStoppedAnimation<Color>(MudooTheme.accent),
          backgroundColor: MudooTheme.accent.withValues(alpha: 0.2),
        ),
      );
    }
    return const Icon(
      Icons.check_circle_rounded,
      size: 18,
      color: MudooTheme.success,
    );
  }
}

/// Variante compacte pour inline dans un autre widget
class ScanProgressBadge extends ConsumerWidget {
  const ScanProgressBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider);

    if (!library.isScanning) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceSm,
        vertical: MudooTheme.spaceXs,
      ),
      decoration: BoxDecoration(
        color: MudooTheme.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
        border: Border.all(color: MudooTheme.accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              valueColor: const AlwaysStoppedAnimation<Color>(
                MudooTheme.accent,
              ),
              value: library.totalCount > 0
                  ? library.scannedCount / library.totalCount
                  : null,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Scan…',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: MudooTheme.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
