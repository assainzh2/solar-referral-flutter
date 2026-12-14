import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:solar_referral/experiments/event_logger.dart';
import 'package:solar_referral/experiments/experiments.dart';
import 'package:solar_referral/experiments/feature_flags.dart';
import 'package:solar_referral/experiments/in_memory_event_logger.dart';

void main() {
  test('flags.json configures both experiments and the referral programme', () {
    final json = jsonDecode(File('assets/config/flags.json').readAsStringSync());
    final flags = FeatureFlags.fromJson(json as Map<String, dynamic>);

    expect(flags.isEnabled(referralProgramFlag), isTrue);
    expect(flags.isEnabled('unknown_feature'), isFalse);
    expect(flags.experiments[BatteryCardCopy.key]!.variants, [
      BatteryCardCopy.control,
      BatteryCardCopy.personal,
    ]);
    expect(flags.experiments[ReferralTrigger.key]!.variants, [
      ReferralTrigger.settingsEntry,
      ReferralTrigger.savingsMoment,
    ]);
  });

  test('in-memory logger records events with a timestamp and notifies listeners', () async {
    final logger = InMemoryEventLogger(clock: () => DateTime(2026, 6, 30, 20));
    final emitted = expectLater(logger.changes.map((events) => events.length), emits(1));

    logger.log(
      type: EventType.exposure,
      userId: 'user-1',
      experimentKey: BatteryCardCopy.key,
      variant: BatteryCardCopy.personal,
    );

    await emitted;
    final event = logger.events.single;
    expect(event.type, EventType.exposure);
    expect(event.userId, 'user-1');
    expect(event.variant, BatteryCardCopy.personal);
    expect(event.timestamp, DateTime(2026, 6, 30, 20));
    await logger.dispose();
  });
}
