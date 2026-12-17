import '../config/feature_flags.dart';
import '../../utils/logger.dart';

/// Revenue split constants.
class RevenueSplit {
  static const double creatorShare = 0.85; // 85%
  static const double mudooShare = 0.15;   // 15%
}

/// A creator subscription record.
class CreatorSubscription {
  final String creatorId;
  final String subscriberId;
  final DateTime subscribedAt;
  final double monthlyAmount;
  final bool active;

  const CreatorSubscription({
    required this.creatorId,
    required this.subscriberId,
    required this.subscribedAt,
    required this.monthlyAmount,
    this.active = true,
  });

  /// Creator's earnings for this subscription.
  double get creatorEarnings => monthlyAmount * RevenueSplit.creatorShare;

  /// Mudoo's platform fee for this subscription.
  double get platformFee => monthlyAmount * RevenueSplit.mudooShare;
}

/// Revenue calculation result.
class RevenueCalculation {
  final double totalRevenue;
  final double creatorEarnings;
  final double platformFee;
  final int subscriberCount;

  const RevenueCalculation({
    required this.totalRevenue,
    required this.creatorEarnings,
    required this.platformFee,
    required this.subscriberCount,
  });
}

/// Creator Subscription Manager — 85/15 revenue split economy.
///
/// DORMANT by default: guarded by [MudooVersionFlags.creatorEconomy].
class CreatorSubscriptionManager {
  final Map<String, List<CreatorSubscription>> _subscriptions = {};

  bool get _active => MudooVersionFlags.creatorEconomy;

  // ── Subscription management ────────────────────────────────

  /// Subscribe a user to a creator.
  Future<CreatorSubscription?> subscribeToCreator({
    required String creatorId,
    required String subscriberId,
    required double monthlyAmount,
  }) async {
    if (!_active) {
      Logger.debug('CreatorSubscriptionManager: DORMANT — subscription ignored');
      return null;
    }

    final subscription = CreatorSubscription(
      creatorId: creatorId,
      subscriberId: subscriberId,
      subscribedAt: DateTime.now(),
      monthlyAmount: monthlyAmount,
    );

    _subscriptions.putIfAbsent(creatorId, () => []).add(subscription);

    Logger.info(
      'CreatorSubscriptionManager: '
      '$subscriberId → creator $creatorId '
      '(\$${monthlyAmount.toStringAsFixed(2)}/mo | '
      'creator=\$${subscription.creatorEarnings.toStringAsFixed(2)}, '
      'platform=\$${subscription.platformFee.toStringAsFixed(2)})',
    );

    return subscription;
  }

  /// Check if a user has access to a creator's exclusive content.
  bool hasExclusiveAccess({
    required String creatorId,
    required String userId,
  }) {
    if (!_active) return false;
    final subs = _subscriptions[creatorId] ?? [];
    return subs.any((s) => s.subscriberId == userId && s.active);
  }

  // ── Revenue calculation ────────────────────────────────────

  /// Calculate total revenue for a creator across all active subscriptions.
  RevenueCalculation calculateRevenue(String creatorId) {
    final subs = (_subscriptions[creatorId] ?? [])
        .where((s) => s.active)
        .toList();

    final total = subs.fold(0.0, (sum, s) => sum + s.monthlyAmount);

    return RevenueCalculation(
      totalRevenue: total,
      creatorEarnings: total * RevenueSplit.creatorShare,
      platformFee: total * RevenueSplit.mudooShare,
      subscriberCount: subs.length,
    );
  }

  int subscriberCount(String creatorId) =>
      (_subscriptions[creatorId] ?? []).where((s) => s.active).length;
}
