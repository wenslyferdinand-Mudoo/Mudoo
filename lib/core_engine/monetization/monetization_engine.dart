import '../config/feature_flags.dart';
import '../resources/resource_manager.dart';
import 'freemium_manager.dart';
import 'analytics_offline_queue.dart';
import 'sync_manager.dart';
import 'ad_intelligence.dart';
import 'creator_subscription.dart';
import 'promotion_engine.dart';
import 'privacy_guard.dart';
import '../../utils/logger.dart';

/// Full monetization engine status snapshot.
class MonetizationStatus {
  final bool engineActive;
  final UserTier userTier;
  final int pendingAnalyticsEvents;
  final int activePromotions;
  final String nextSuggestedModule;
  final DateTime snapshotAt;

  MonetizationStatus({
    required this.engineActive,
    required this.userTier,
    required this.pendingAnalyticsEvents,
    required this.activePromotions,
    required this.nextSuggestedModule,
  }) : snapshotAt = DateTime.now();
}

/// Monetization Engine — top-level orchestrator for all revenue modules.
///
/// Coordinates: Freemium · Analytics · Ads · Creator Economy · Sync · Privacy
///
/// DORMANT by default. Every sub-module is individually guarded by its flag.
/// Activating [MudooVersionFlags.monetizationEngine] enables the entire V3 layer.
///
/// Activation: change ONE line:
///   static const bool monetizationEngine = true;
class MonetizationEngine {
  final FreemiumManager freemium;
  final AnalyticsOfflineQueue analyticsQueue;
  final SyncManager syncManager;
  final AdIntelligence adIntelligence;
  final CreatorSubscriptionManager creatorManager;
  final PromotionEngine promotionEngine;
  final PrivacyGuard privacyGuard;

  bool _initialized = false;

  MonetizationEngine._({
    required this.freemium,
    required this.analyticsQueue,
    required this.syncManager,
    required this.adIntelligence,
    required this.creatorManager,
    required this.promotionEngine,
    required this.privacyGuard,
  });

  /// Factory constructor with default wiring.
  factory MonetizationEngine.create({
    required String projectPath,
    required ResourceManager resources,
  }) {
    final privacy = PrivacyGuard();
    final freemium = FreemiumManager();
    final queue = AnalyticsOfflineQueue(
      projectPath: projectPath,
      privacy: privacy,
    );
    final sync = SyncManager(
      queue: queue,
      resources: resources,
      privacy: privacy,
    );
    final ads = AdIntelligence(freemium: freemium);
    final creators = CreatorSubscriptionManager();
    final promos = PromotionEngine();

    return MonetizationEngine._(
      freemium: freemium,
      analyticsQueue: queue,
      syncManager: sync,
      adIntelligence: ads,
      creatorManager: creators,
      promotionEngine: promos,
      privacyGuard: privacy,
    );
  }

  // ── Initialization ─────────────────────────────────────────

  Future<void> initialize({required bool userConsentGranted}) async {
    if (_initialized) return;

    Logger.info('MonetizationEngine: initializing...');
    Logger.info(
      'MonetizationEngine: flags — '
      'monetization=${MudooVersionFlags.monetizationEngine}, '
      'analytics=${MudooVersionFlags.offlineAnalyticsQueue}, '
      'ads=${MudooVersionFlags.audioAdvertising}, '
      'creators=${MudooVersionFlags.creatorEconomy}',
    );

    await privacyGuard.initialize(userConsentGranted: userConsentGranted);
    await analyticsQueue.loadFromDisk();

    _initialized = true;
    Logger.info('MonetizationEngine: initialized ✓');
  }

  // ── Event handlers ─────────────────────────────────────────

  /// Called when a user starts playing audio.
  Future<void> onAudioPlay(String audioId) async {
    freemium.onAudioPlay(audioId);
    await analyticsQueue.trackPlay(audioId);
  }

  /// Called when a user skips a track.
  Future<void> onAudioSkip(String audioId, int durationSeconds) async {
    await analyticsQueue.trackSkip(audioId, durationSeconds);
  }

  /// Called when a session ends.
  Future<void> onSessionEnd(int totalSeconds) async {
    await analyticsQueue.trackSession(totalSeconds);
  }

  /// Called when network becomes available — try deferred sync.
  Future<void> onNetworkAvailable() async {
    final result = await syncManager.trySyncIfReady(networkAvailable: true);
    if (result.succeeded) {
      Logger.info(
        'MonetizationEngine: sync completed — '
        '${result.eventsSynced} event(s) uploaded',
      );
    }
  }

  /// Called at app idle — prune expired promotions, try sync.
  Future<void> onAppIdle() async {
    promotionEngine.pruneExpired();
    await syncManager.trySyncIfReady(networkAvailable: false);
  }

  /// Evaluate ad decision after playlist finishes.
  AdDecision evaluateAd({required ListeningContext context}) {
    return adIntelligence.evaluate(context);
  }

  // ── Status ─────────────────────────────────────────────────

  MonetizationStatus get status => MonetizationStatus(
        engineActive: MudooVersionFlags.monetizationEngine,
        userTier: freemium.currentTier,
        pendingAnalyticsEvents: analyticsQueue.pendingCount,
        activePromotions: promotionEngine.activeCount,
        nextSuggestedModule: _nextSuggestedModule,
      );

  String get _nextSuggestedModule {
    if (!MudooVersionFlags.creatorEconomy) {
      return 'Creator Economy (V3) — 85/15 revenue split';
    }
    if (!MudooVersionFlags.marketplace) {
      return 'Marketplace Engine (V4) — creator content store';
    }
    if (!MudooVersionFlags.revenueIntelligenceAI) {
      return 'Revenue Intelligence AI (V4) — advanced monetization analytics';
    }
    return 'Platform API (V4) — public developer access';
  }
}
