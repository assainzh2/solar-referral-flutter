import 'referral_code.dart';

enum ReferralStatus { pending, converted, expired }

enum ReferralRejection { sameUser, sameHousehold }

/// Thrown when an invite breaks a referral rule.
class ReferralRejected implements Exception {
  const ReferralRejected(this.reason);

  final ReferralRejection reason;

  @override
  String toString() => 'ReferralRejected(${reason.name})';
}

/// An invite from the owner of [code] to another household.
///
/// A referral only records the invite. Whether it converted is decided by the
/// RewardLedger, so there is one source of truth for payouts.
class Referral {
  const Referral._({
    required this.code,
    required this.referredUserId,
    required this.referredHouseholdId,
    required this.invitedAt,
  });

  /// Creates a referral, rejecting self-referral by the same user or by
  /// someone in the same household.
  factory Referral.start({
    required ReferralCode code,
    required String referredUserId,
    required String referredHouseholdId,
    required DateTime invitedAt,
  }) {
    if (referredUserId == code.ownerUserId) {
      throw const ReferralRejected(ReferralRejection.sameUser);
    }
    if (referredHouseholdId == code.ownerHouseholdId) {
      throw const ReferralRejected(ReferralRejection.sameHousehold);
    }
    return Referral._(
      code: code,
      referredUserId: referredUserId,
      referredHouseholdId: referredHouseholdId,
      invitedAt: invitedAt,
    );
  }

  static const validityDays = 90;

  final ReferralCode code;
  final String referredUserId;
  final String referredHouseholdId;
  final DateTime invitedAt;

  /// Same wall-clock time [validityDays] calendar days later. Calendar
  /// arithmetic, not `add(Duration(days: 90))`, which drifts by an hour
  /// across a daylight-saving change.
  DateTime get expiresAt {
    final t = invitedAt;
    return t.isUtc
        ? DateTime.utc(t.year, t.month, t.day + validityDays, t.hour, t.minute)
        : DateTime(t.year, t.month, t.day + validityDays, t.hour, t.minute);
  }

  bool isExpiredAt(DateTime time) => !time.isBefore(expiresAt);
}
