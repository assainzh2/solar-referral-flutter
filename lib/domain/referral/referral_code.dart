import 'dart:convert';

import 'package:crypto/crypto.dart';

/// A user's personal referral code, e.g. `SUN-3F9A1C`.
class ReferralCode {
  const ReferralCode({
    required this.value,
    required this.ownerUserId,
    required this.ownerHouseholdId,
  });

  /// Derives a stable code from the user id, so the same user always shares
  /// the same code without a lookup table.
  factory ReferralCode.forOwner({required String userId, required String householdId}) {
    final digest = sha256.convert(utf8.encode('referral:$userId')).toString();
    return ReferralCode(
      value: 'SUN-${digest.substring(0, 6).toUpperCase()}',
      ownerUserId: userId,
      ownerHouseholdId: householdId,
    );
  }

  final String value;
  final String ownerUserId;
  final String ownerHouseholdId;
}
