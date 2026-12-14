import 'referral.dart';

/// A referred household became a customer (e.g. signed a contract).
/// Delivered by a backend, possibly more than once.
class ConversionEvent {
  const ConversionEvent({
    required this.id,
    required this.referredHouseholdId,
    required this.occurredAt,
  });

  final String id;
  final String referredHouseholdId;
  final DateTime occurredAt;
}

class Reward {
  const Reward({
    required this.referrerUserId,
    required this.referredHouseholdId,
    required this.conversionEventId,
    required this.amountEur,
    required this.paidAt,
  });

  final String referrerUserId;
  final String referredHouseholdId;
  final String conversionEventId;
  final double amountEur;
  final DateTime paidAt;
}

enum ConversionOutcome { rewarded, alreadyRewarded, expired }

/// Pays referral rewards: at most once per referred household, so applying the
/// same (or a second) conversion for a household changes nothing.
class RewardLedger {
  RewardLedger({this.rewardEur = 50});

  final double rewardEur;
  final Map<String, Reward> _rewardsByReferredHousehold = {};

  List<Reward> get rewards => List.unmodifiable(_rewardsByReferredHousehold.values);

  double get totalPaidEur => rewards.fold<double>(0, (sum, r) => sum + r.amountEur);

  ConversionOutcome applyConversion(Referral referral, ConversionEvent event) {
    if (event.referredHouseholdId != referral.referredHouseholdId) {
      throw ArgumentError.value(event.id, 'event', 'belongs to a different household');
    }
    if (_rewardsByReferredHousehold.containsKey(event.referredHouseholdId)) {
      return ConversionOutcome.alreadyRewarded;
    }
    if (referral.isExpiredAt(event.occurredAt)) {
      return ConversionOutcome.expired;
    }
    _rewardsByReferredHousehold[event.referredHouseholdId] = Reward(
      referrerUserId: referral.code.ownerUserId,
      referredHouseholdId: event.referredHouseholdId,
      conversionEventId: event.id,
      amountEur: rewardEur,
      paidAt: event.occurredAt,
    );
    return ConversionOutcome.rewarded;
  }

  ReferralStatus statusOf(Referral referral, DateTime now) {
    final reward = _rewardsByReferredHousehold[referral.referredHouseholdId];
    if (reward != null && reward.referrerUserId == referral.code.ownerUserId) {
      return ReferralStatus.converted;
    }
    return referral.isExpiredAt(now) ? ReferralStatus.expired : ReferralStatus.pending;
  }
}
