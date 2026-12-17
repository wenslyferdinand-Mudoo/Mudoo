import '../config/feature_flags.dart';
import '../../utils/logger.dart';

/// An active track promotion.
class TrackPromotion {
  final String trackId;
  final String artistId;
  final DateTime activatedAt;
  final DateTime expiresAt;
  final double boostWeight; // 1.0 = baseline, 2.0 = double weight

  const TrackPromotion({
    required this.trackId,
    required this.artistId,
    required this.activatedAt,
    required this.expiresAt,
    required this.boostWeight,
  });

  bool get isActive => DateTime.now().isBefore(expiresAt);

  Duration get remaining => expiresAt.difference(DateTime.now());
}

/// Artist Promotion Engine — temporary ranking boost for tracks.
///
/// Increases recommendation weight for promoted tracks without
/// modifying the underlying recommendation algorithm.
///
/// DORMANT by default: guarded by [MudooVersionFlags.artistPromotion].
class PromotionEngine {
  final Map<String, TrackPromotion> _activePromotions = {};

  bool get _active => MudooVersionFlags.artistPromotion;

  // ── Promotion management ───────────────────────────────────

  /// Activate a track promotion for [durationHours].
  TrackPromotion? boostTrack({
    required String trackId,
    required String artistId,
    int durationHours = 24,
    double boostWeight = 1.5,
  }) {
    if (!_active) {
      Logger.debug('PromotionEngine: DORMANT — promotion ignored');
      return null;
    }

    final now = DateTime.now();
    final promotion = TrackPromotion(
      trackId: trackId,
      artistId: artistId,
      activatedAt: now,
      expiresAt: now.add(Duration(hours: durationHours)),
      boostWeight: boostWeight.clamp(1.0, 3.0),
    );

    _activePromotions[trackId] = promotion;

    Logger.info(
      'PromotionEngine: boosted "$trackId" by artist $artistId '
      '(weight=${boostWeight.toStringAsFixed(1)}x, '
      'duration=${durationHours}h)',
    );

    return promotion;
  }

  /// Returns the boost weight for [trackId] (1.0 if not promoted).
  double getBoostWeight(String trackId) {
    if (!_active) return 1.0;
    final promo = _activePromotions[trackId];
    if (promo == null || !promo.isActive) return 1.0;
    return promo.boostWeight;
  }

  /// Prune expired promotions.
  void pruneExpired() {
    _activePromotions.removeWhere((_, p) => !p.isActive);
  }

  /// Active promotion count.
  int get activeCount {
    pruneExpired();
    return _activePromotions.length;
  }

  List<TrackPromotion> get activePromotions {
    pruneExpired();
    return _activePromotions.values.toList();
  }
}
