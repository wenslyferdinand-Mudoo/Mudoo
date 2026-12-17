import '../config/feature_flags.dart';
import '../../utils/logger.dart';

/// Mudoo user subscription tier.
enum UserTier {
  /// Free tier — ads enabled, limited features.
  free,

  /// Premium tier — no ads, offline downloads, advanced AI.
  premium,

  /// Creator subscriber — exclusive content from followed creators.
  creatorSubscriber,
}

/// Feature access matrix per tier.
class TierAccess {
  final bool adsEnabled;
  final bool offlineDownload;
  final bool advancedAi;
  final bool exclusiveContent;

  const TierAccess({
    required this.adsEnabled,
    required this.offlineDownload,
    required this.advancedAi,
    required this.exclusiveContent,
  });

  static const free = TierAccess(
    adsEnabled: true,
    offlineDownload: false,
    advancedAi: false,
    exclusiveContent: false,
  );

  static const premium = TierAccess(
    adsEnabled: false,
    offlineDownload: true,
    advancedAi: true,
    exclusiveContent: false,
  );

  static const creatorSubscriber = TierAccess(
    adsEnabled: false,
    offlineDownload: true,
    advancedAi: true,
    exclusiveContent: true,
  );
}

/// Freemium Manager — manages user tier and applies feature gating.
///
/// DORMANT by default: guarded by [MudooVersionFlags.monetizationEngine].
class FreemiumManager {
  UserTier _tier = UserTier.free;

  FreemiumManager();

  // ── Guard ──────────────────────────────────────────────────

  bool get _active => MudooVersionFlags.monetizationEngine;

  // ── Tier management ────────────────────────────────────────

  UserTier get currentTier => _tier;

  TierAccess get access {
    switch (_tier) {
      case UserTier.premium:
        return TierAccess.premium;
      case UserTier.creatorSubscriber:
        return TierAccess.creatorSubscriber;
      case UserTier.free:
        return TierAccess.free;
    }
  }

  /// Upgrade or downgrade the user tier.
  void setTier(UserTier tier) {
    if (!_active) {
      Logger.debug('FreemiumManager: DORMANT — tier change ignored');
      return;
    }
    final previous = _tier;
    _tier = tier;
    Logger.info(
      'FreemiumManager: tier ${previous.name} → ${tier.name}',
    );
  }

  // ── Feature gating ─────────────────────────────────────────

  /// Returns true if audio ads should play for this user.
  bool shouldShowAd() {
    if (!_active) return false;
    return access.adsEnabled;
  }

  /// Returns true if offline download is available.
  bool canDownloadOffline() {
    if (!_active) return false;
    return access.offlineDownload;
  }

  /// Returns true if advanced AI features are unlocked.
  bool hasAdvancedAi() {
    if (!_active) return false;
    return access.advancedAi;
  }

  /// Returns true if exclusive creator content is accessible.
  bool hasExclusiveContent() {
    if (!_active) return false;
    return access.exclusiveContent;
  }

  // ── Audio play gate ────────────────────────────────────────

  /// Apply feature rules on audio play event.
  void onAudioPlay(String trackId) {
    if (!_active) return;
    Logger.debug(
      'FreemiumManager: onAudioPlay($trackId) — '
      'tier=${_tier.name}, ads=${access.adsEnabled}',
    );
  }
}
