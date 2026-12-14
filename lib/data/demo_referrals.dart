import '../domain/referral/referral.dart';
import '../domain/referral/referral_code.dart';
import '../domain/referral/reward_ledger.dart';

class InvitedHousehold {
  const InvitedHousehold({required this.name, required this.referral});

  final String name;
  final Referral referral;
}

/// A user's invites and the ledger that decides which of them paid out.
class ReferralOverview {
  const ReferralOverview({required this.invites, required this.ledger});

  final List<InvitedHousehold> invites;
  final RewardLedger ledger;
}

/// Demo invites for [code], run through the real domain rules: one
/// conversion event arrives twice and pays once, and one invite has expired.
ReferralOverview demoReferrals(ReferralCode code) {
  InvitedHousehold invite(String name, String id, DateTime invitedAt) => InvitedHousehold(
    name: name,
    referral: Referral.start(
      code: code,
      referredUserId: 'user-$id',
      referredHouseholdId: 'hh-$id',
      invitedAt: invitedAt,
    ),
  );

  final invites = [
    invite('Lena’s household', '2001', DateTime(2026, 3, 2)),
    invite('The Okafor family', '2002', DateTime(2026, 5, 10)),
    invite('Jonas & Mia', '2003', DateTime(2026, 6, 20)),
    invite('Mr. Petrov', '2004', DateTime(2026, 2, 1)),
  ];

  final ledger = RewardLedger();
  void convert(InvitedHousehold invite, String eventId, DateTime at) => ledger.applyConversion(
    invite.referral,
    ConversionEvent(
      id: eventId,
      referredHouseholdId: invite.referral.referredHouseholdId,
      occurredAt: at,
    ),
  );
  convert(invites[0], 'evt-1', DateTime(2026, 4, 1));
  convert(invites[0], 'evt-1', DateTime(2026, 4, 1)); // duplicate delivery: no second reward
  convert(invites[1], 'evt-2', DateTime(2026, 6, 2));

  return ReferralOverview(invites: invites, ledger: ledger);
}
