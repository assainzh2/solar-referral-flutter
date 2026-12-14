import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solar_referral/app/providers.dart';
import 'package:solar_referral/domain/energy/savings_results.dart';
import 'package:solar_referral/experiments/event_logger.dart';
import 'package:solar_referral/experiments/experiment_service.dart';
import 'package:solar_referral/experiments/experiments.dart';
import 'package:solar_referral/experiments/in_memory_event_logger.dart';
import 'package:solar_referral/ui/home/battery_card.dart';

final missed = MissedSavings(
  day: DateTime(2026, 6, 29),
  lowPriceExportKwh: 9.2,
  shiftableKwh: 9.2,
  eveningPriceEurPerKwh: 0.2609,
  missedEur: 2.40,
);

Assignment assignment(String variant, {bool active = true}) => Assignment(
  userId: 'user-1',
  experimentKey: BatteryCardCopy.key,
  variant: variant,
  isActive: active,
);

void main() {
  late InMemoryEventLogger logger;

  setUp(() => logger = InMemoryEventLogger());

  Future<void> pumpCard(WidgetTester tester, Assignment assignment, {MissedSavings? data}) =>
      tester.pumpWidget(
        ProviderScope(
          overrides: [inMemoryEventLoggerProvider.overrideWithValue(logger)],
          child: MaterialApp(
            home: Scaffold(
              body: BatteryCard(assignment: assignment, missed: data ?? missed),
            ),
          ),
        ),
      );

  List<ExperimentEvent> eventsOf(EventType type) =>
      logger.events.where((e) => e.type == type).toList();

  testWidgets('control shows the generic copy', (tester) async {
    await pumpCard(tester, assignment(BatteryCardCopy.control));

    expect(find.text('Add a battery and save more'), findsOneWidget);
    expect(find.textContaining('exported'), findsNothing);
  });

  testWidgets('personal shows the household’s own numbers', (tester) async {
    await pumpCard(tester, assignment(BatteryCardCopy.personal));

    expect(find.text('Yesterday you exported 9.2 kWh for almost nothing.'), findsOneWidget);
    expect(find.text('A battery would have saved you €2.40.'), findsOneWidget);
  });

  testWidgets('personal falls back to generic copy when there is little to gain', (tester) async {
    final dullDay = MissedSavings(
      day: DateTime(2026, 6, 29),
      lowPriceExportKwh: 0.4,
      shiftableKwh: 0.4,
      eveningPriceEurPerKwh: 0.3,
      missedEur: 0.12,
    );
    await pumpCard(tester, assignment(BatteryCardCopy.personal), data: dullDay);

    expect(find.text('Add a battery and save more'), findsOneWidget);
  });

  testWidgets('logs exactly one exposure, also across rebuilds', (tester) async {
    final shown = assignment(BatteryCardCopy.personal);
    await pumpCard(tester, shown);
    await pumpCard(tester, shown);
    await tester.pump();

    final exposures = eventsOf(EventType.exposure);
    expect(exposures, hasLength(1));
    expect(exposures.single.experimentKey, BatteryCardCopy.key);
    expect(exposures.single.variant, BatteryCardCopy.personal);
    expect(exposures.single.userId, 'user-1');
  });

  testWidgets('tapping logs a tap; requesting a quote logs a conversion', (tester) async {
    await pumpCard(tester, assignment(BatteryCardCopy.control));

    await tester.tap(find.byType(BatteryCard));
    await tester.pumpAndSettle();
    expect(eventsOf(EventType.tap), hasLength(1));
    expect(eventsOf(EventType.conversion), isEmpty);

    await tester.tap(find.text('Request quote'));
    await tester.pumpAndSettle();
    expect(eventsOf(EventType.conversion), hasLength(1));
    expect(eventsOf(EventType.conversion).single.variant, BatteryCardCopy.control);
  });

  testWidgets('users outside an active experiment are not logged', (tester) async {
    await pumpCard(tester, assignment(BatteryCardCopy.control, active: false));
    await tester.tap(find.byType(BatteryCard));
    await tester.pumpAndSettle();

    expect(logger.events, isEmpty);
  });
}
