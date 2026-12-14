import 'package:flutter_test/flutter_test.dart';
import 'package:solar_referral/domain/referral/referral.dart';
import 'package:solar_referral/domain/referral/referral_code.dart';
import 'package:solar_referral/domain/referral/reward_ledger.dart';

void main() {
  final code = ReferralCode.forOwner(userId: 'user-1', householdId: 'hh-1');
  final invitedAt = DateTime(2026, 1, 1);

  Referral invite({String userId = 'user-2', String householdId = 'hh-2', ReferralCode? by}) =>
      Referral.start(
        code: by ?? code,
        referredUserId: userId,
        referredHouseholdId: householdId,
        invitedAt: invitedAt,
      );

  ConversionEvent conversion({String id = 'evt-1', String householdId = 'hh-2', DateTime? at}) =>
      ConversionEvent(
        id: id,
        referredHouseholdId: householdId,
        occurredAt: at ?? DateTime(2026, 2, 1),
      );

  group('ReferralCode', () {
    test('is stable per user and readable', () {
      final again = ReferralCode.forOwner(userId: 'user-1', householdId: 'hh-1');
      expect(code.value, again.value);
      expect(code.value, matches(RegExp(r'^SUN-[0-9A-F]{6}$')));
      expect(ReferralCode.forOwner(userId: 'user-9', householdId: 'hh-9').value, isNot(code.value));
    });
  });

  group('self-referral', () {
    test('is rejected for the same user', () {
      expect(
        () => invite(userId: 'user-1'),
        throwsA(
          isA<ReferralRejected>().having((e) => e.reason, 'reason', ReferralRejection.sameUser),
        ),
      );
    });

    test('is rejected for another user in the same household', () {
      expect(
        () => invite(userId: 'user-partner', householdId: 'hh-1'),
        throwsA(
          isA<ReferralRejected>().having(
            (e) => e.reason,
            'reason',
            ReferralRejection.sameHousehold,
          ),
        ),
      );
    });
  });

  group('rewards', () {
    test('applying the same conversion twice pays once', () {
      final ledger = RewardLedger();
      final referral = invite();

      expect(ledger.applyConversion(referral, conversion()), ConversionOutcome.rewarded);
      expect(ledger.applyConversion(referral, conversion()), ConversionOutcome.alreadyRewarded);
      expect(ledger.rewards, hasLength(1));
      expect(ledger.totalPaidEur, 50);
    });

    test('a second conversion for the same household pays nothing', () {
      final ledger = RewardLedger()..applyConversion(invite(), conversion());
      final outcome = ledger.applyConversion(invite(), conversion(id: 'evt-2'));

      expect(outcome, ConversionOutcome.alreadyRewarded);
      expect(ledger.totalPaidEur, 50);
    });

    test('when two people invited the same household, only the paid one shows converted', () {
      final otherCode = ReferralCode.forOwner(userId: 'user-3', householdId: 'hh-3');
      final first = invite();
      final second = invite(by: otherCode);
      final ledger = RewardLedger()..applyConversion(first, conversion());

      expect(ledger.applyConversion(second, conversion()), ConversionOutcome.alreadyRewarded);
      expect(ledger.statusOf(first, DateTime(2026, 2, 2)), ReferralStatus.converted);
      expect(ledger.statusOf(second, DateTime(2026, 2, 2)), ReferralStatus.pending);
    });

    test('a conversion for another household is a caller error', () {
      expect(
        () => RewardLedger().applyConversion(invite(), conversion(householdId: 'hh-other')),
        throwsArgumentError,
      );
    });
  });

  group('expiry', () {
    test('a referral expires 90 calendar days after the invite', () {
      // Spans the March daylight-saving change in Europe: adding 90 × 24 h
      // would land at 01:00 on 1 April, a calendar day count does not.
      expect(invite().expiresAt, DateTime(2026, 4, 1));
    });

    test('conversion on day 89 pays, on day 90 it is too late', () {
      final ledger = RewardLedger();

      expect(
        ledger.applyConversion(
          invite(householdId: 'hh-a'),
          conversion(householdId: 'hh-a', at: DateTime(2026, 3, 31, 23, 59)),
        ),
        ConversionOutcome.rewarded,
      );
      expect(
        ledger.applyConversion(
          invite(householdId: 'hh-b'),
          conversion(householdId: 'hh-b', at: DateTime(2026, 4, 1)),
        ),
        ConversionOutcome.expired,
      );
      expect(ledger.rewards, hasLength(1));
    });

    test('status moves from pending to expired', () {
      final ledger = RewardLedger();
      final referral = invite();

      expect(ledger.statusOf(referral, DateTime(2026, 3, 31)), ReferralStatus.pending);
      expect(ledger.statusOf(referral, DateTime(2026, 4, 1)), ReferralStatus.expired);
    });
  });
}
