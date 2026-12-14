import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solar_referral/app/providers.dart';
import 'package:solar_referral/experiments/event_logger.dart';
import 'package:solar_referral/experiments/experiments.dart';
import 'package:solar_referral/experiments/feature_flags.dart';
import 'package:solar_referral/experiments/in_memory_event_logger.dart';
import 'package:solar_referral/ui/report/monthly_report_screen.dart';
import 'package:solar_referral/ui/report/referral_share_card.dart';

/// Flags that put every user into [variant] of referral_trigger: the weights
/// do the forcing, so the real assignment code runs.
FeatureFlags flagsForcing(String variant) => FeatureFlags(
  features: const {referralProgramFlag: true},
  experiments: {
    ReferralTrigger.key: ExperimentConfig(
      key: ReferralTrigger.key,
      enabled: true,
      variants: const [ReferralTrigger.settingsEntry, ReferralTrigger.savingsMoment],
      weights: variant == ReferralTrigger.savingsMoment ? const [0, 100] : const [100, 0],
    ),
  },
);

void main() {
  final fixture = File('assets/fixtures/household.json').readAsStringSync();
  late InMemoryEventLogger logger;

  setUp(() => logger = InMemoryEventLogger());

  Future<void> pumpReport(WidgetTester tester, String variant) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          textLoaderProvider.overrideWithValue((_) async => fixture),
          featureFlagsProvider.overrideWith((ref) async => flagsForcing(variant)),
          inMemoryEventLoggerProvider.overrideWithValue(logger),
        ],
        child: const MaterialApp(home: MonthlyReportScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('savings_moment shows the share card with the best day', (tester) async {
    await pumpReport(tester, ReferralTrigger.savingsMoment);

    expect(find.byType(ReferralShareCard), findsOneWidget);
    expect(find.text('On 16 June your panels saved you €4.01.'), findsOneWidget);
    expect(find.text('Share my sunny day'), findsOneWidget);
  });

  testWidgets('settings_entry shows no share card', (tester) async {
    await pumpReport(tester, ReferralTrigger.settingsEntry);

    expect(find.text('Your panels saved you'), findsOneWidget);
    expect(find.byType(ReferralShareCard), findsNothing);
  });

  for (final variant in [ReferralTrigger.settingsEntry, ReferralTrigger.savingsMoment]) {
    testWidgets('$variant logs one exposure on the report', (tester) async {
      await pumpReport(tester, variant);

      final exposures = logger.events.where((e) => e.type == EventType.exposure);
      expect(exposures.map((e) => e.variant), [variant]);
    });
  }
}
