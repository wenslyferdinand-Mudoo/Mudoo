import '../config/feature_flags.dart';
import 'freemium_manager.dart';
import '../../utils/logger.dart';

/// Contextual ad placement decision.
class AdDecision {
  final bool shouldPlay;
  final String? adType; // 'audio' | 'banner' | null
  final String? reason; // Why blocked or why served

  const AdDecision.serve({required String type})
    : shouldPlay = true,
      adType = type,
      reason = null;

  const AdDecision.block(this.reason) : shouldPlay = false, adType = null;
}

/// Contextual listening context for ad targeting.
class ListeningContext {
  final String genre;
  final String mood; // 'energetic' | 'calm' | 'focus' | 'unknown'
  final int hourOfDay; // 0–23
  final bool isActiveListening; // mid-song
  final bool isOffline;
  final bool isPlaylistFinished;

  const ListeningContext({
    this.genre = '',
    this.mood = 'unknown',
    required this.hourOfDay,
    this.isActiveListening = false,
    this.isOffline = false,
    this.isPlaylistFinished = false,
  });
}

/// Ad Intelligence — non-intrusive contextual audio advertising.
///
/// NEVER plays ads:
///   - during active listening peak
///   - during offline playback
///   - for premium/creator-subscriber users
///
/// DORMANT by default: guarded by [MudooVersionFlags.audioAdvertising].
class AdIntelligence {
  final FreemiumManager _freemium;

  AdIntelligence({required FreemiumManager freemium}) : _freemium = freemium;

  bool get _active => MudooVersionFlags.audioAdvertising;

  // ── Ad decision engine ─────────────────────────────────────

  /// Evaluate whether to serve an ad given the current context.
  AdDecision evaluate(ListeningContext context) {
    if (!_active) {
      return const AdDecision.block('Audio advertising is DORMANT (V3 flag)');
    }

    // Tier check — no ads for premium users
    if (!_freemium.shouldShowAd()) {
      return const AdDecision.block('Premium tier — ads disabled');
    }

    // Never during offline playback
    if (context.isOffline) {
      return const AdDecision.block('Offline mode — ads blocked');
    }

    // Never mid-song
    if (context.isActiveListening) {
      return const AdDecision.block('Active listening peak — not now');
    }

    // Serve after playlist finishes
    if (context.isPlaylistFinished) {
      final adType = _selectAdType(context);
      Logger.info(
        'AdIntelligence: serving $adType ad '
        '(genre=${context.genre}, mood=${context.mood})',
      );
      return AdDecision.serve(type: adType);
    }

    return const AdDecision.block('No trigger condition met');
  }

  // ── Ad type selection ──────────────────────────────────────

  String _selectAdType(ListeningContext context) {
    // Audio-first platform — contextual audio ads
    return 'audio';
  }

  // ── Matching logic ─────────────────────────────────────────

  /// Score how relevant an ad is to the current context (0.0–1.0).
  double contextualScore({
    required String adGenre,
    required ListeningContext context,
  }) {
    double score = 0.5; // baseline
    if (adGenre == context.genre) score += 0.3;
    if (context.mood == 'energetic' && adGenre == 'pop') score += 0.1;
    if (context.hourOfDay >= 6 && context.hourOfDay <= 9) score += 0.1;
    return score.clamp(0.0, 1.0);
  }
}
