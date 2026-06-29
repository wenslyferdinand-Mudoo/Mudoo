// cspell:disable
import 'package:flutter/foundation.dart';

import '../../data/repositories/artwork_repository.dart';
import '../../services/unified_audio_service.dart';
import '../logger.dart';

/// ================================================================
/// COVER PREFETCH SERVICE
///
/// Cache Intelligence Layer — Axis 2
///
/// Listens to [UnifiedAudioService.currentTrack] changes and
/// pre-warms [ArtworkRepository] for the next [_prefetchAhead]
/// tracks in the queue.
///
/// Benefits:
///   - Covers appear instantly when user navigates to next track
///   - Fire-and-forget (never blocks UI thread)
///   - Self-throttled: only prefetches when queue actually changes
/// ================================================================
class CoverPrefetchService {
  static final CoverPrefetchService _instance =
      CoverPrefetchService._internal();
  factory CoverPrefetchService() => _instance;
  CoverPrefetchService._internal();

  static const _prefetchAhead = 3;

  VoidCallback? _trackListener;
  String? _lastPrefetchedTrackId;

  // ── Lifecycle ────────────────────────────────────────────

  Future<void> initialize() async {
    _trackListener = _onTrackChanged;
    UnifiedAudioService.instance.currentTrack.addListener(_trackListener!);
    // Trigger once immediately for the current track
    _onTrackChanged();
  }

  void dispose() {
    final listener = _trackListener;
    if (listener != null) {
      UnifiedAudioService.instance.currentTrack.removeListener(listener);
      _trackListener = null;
    }
  }

  // ── Logic ────────────────────────────────────────────────

  void _onTrackChanged() {
    final current = UnifiedAudioService.instance.currentTrack.value;
    if (current == null) return;
    if (current.id == _lastPrefetchedTrackId) return; // nothing changed
    _lastPrefetchedTrackId = current.id;
    _prefetchUpcoming();
  }

  void _prefetchUpcoming() {
    // Fire-and-forget — never await in listener
    _doPrefetch().ignore();
  }

  Future<void> _doPrefetch() async {
    try {
      if (!UnifiedAudioService.isInitialized) return;

      final upcoming = UnifiedAudioService.instance.upcomingQueue
          .take(_prefetchAhead)
          .toList();

      if (upcoming.isEmpty) return;

      final ids      = upcoming.map((t) => t.id).toList();
      final artPaths = <String, String?>{
        for (final t in upcoming) t.id: t.coverPath ?? t.coverUrl,
      };

      await ArtworkRepository().warmUp(ids, artPaths);

      Logger.info(
        'CoverPrefetchService: pre-warmed ${upcoming.length} cover(s) '
        '— ${upcoming.map((t) => '"${t.title}"').join(", ")}',
      );
    } catch (e) {
      Logger.error('CoverPrefetchService._doPrefetch: $e');
    }
  }
}

