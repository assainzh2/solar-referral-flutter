import 'package:flutter_test/flutter_test.dart';
import 'package:solar_referral/domain/energy/hourly_reading.dart';
import 'package:solar_referral/domain/energy/savings_calculator.dart';

HourlyReading reading(DateTime start, double pv, double load, double export, double price) =>
    HourlyReading(
      start: start,
      productionKwh: pv,
      consumptionKwh: load,
      exportKwh: export,
      priceEurPerKwh: price,
    );

/// Hand-made data with answers worked out on paper (grid surcharge €0.16/kWh).
///
/// 1 June:
///   10:00  pv 5, load 1, export 4 @ €0.01   → 1 × 0.17 + 4 × 0.01  = 0.21
///   12:00  pv 6, load 1, export 5 @ −€0.02  → 1 × 0.14 + 5 × −0.02 = 0.04
///   14:00  pv 3, load 1, export 2 @ €0.05   → 1 × 0.21 + 2 × 0.05  = 0.31
///   19:00  no solar, load 2 @ €0.14         → 0            (retail 0.30)
///   20:00  no solar, load 2 @ €0.10         → 0            (retail 0.26)
///   day total 0.56; cheap export (≤ €0.02) = 4 + 5 = 9 kWh; evening retail avg 0.28
/// 2 June:
///   12:00  pv 2, load 1, export 1 @ €0.10   → 1 × 0.26 + 1 × 0.10  = 0.36
/// 1 July:
///   12:00  pv 10, export 10 @ €0.50         → 5.00 (outside June)
final readings = [
  reading(DateTime(2026, 6, 1, 10), 5, 1, 4, 0.01),
  reading(DateTime(2026, 6, 1, 12), 6, 1, 5, -0.02),
  reading(DateTime(2026, 6, 1, 14), 3, 1, 2, 0.05),
  reading(DateTime(2026, 6, 1, 19), 0, 2, 0, 0.14),
  reading(DateTime(2026, 6, 1, 20), 0, 2, 0, 0.10),
  reading(DateTime(2026, 6, 2, 12), 2, 1, 1, 0.10),
  reading(DateTime(2026, 7, 1, 12), 10, 0, 10, 0.50),
];

void main() {
  const calculator = SavingsCalculator();
  final june = DateTime(2026, 6);

  test('daily savings per day of the month, oldest first', () {
    final days = calculator.dailySavingsInMonth(readings, june);

    expect(days.map((d) => d.day), [DateTime(2026, 6, 1), DateTime(2026, 6, 2)]);
    expect(days[0].savingsEur, closeTo(0.56, 1e-9));
    expect(days[0].productionKwh, closeTo(14, 1e-9));
    expect(days[0].exportKwh, closeTo(11, 1e-9));
    expect(days[1].savingsEur, closeTo(0.36, 1e-9));
  });

  test('negative prices make exported energy cost money', () {
    expect(calculator.hourlySavings(readings[1]), closeTo(0.04, 1e-9));
  });

  test('monthly savings only count the given month', () {
    expect(calculator.monthlySavings(readings, june), closeTo(0.92, 1e-9));
    expect(calculator.monthlySavings(readings, DateTime(2026, 7)), closeTo(5.0, 1e-9));
  });

  test('best day is the day with the highest savings', () {
    expect(calculator.bestDay(readings, june)!.day, DateTime(2026, 6, 1));
    expect(calculator.bestDay(readings, DateTime(2026, 8)), isNull);
  });

  test('missed savings = cheap export × average evening retail price', () {
    final missed = calculator.missedSavings(readings, DateTime(2026, 6, 1));

    expect(missed.lowPriceExportKwh, closeTo(9, 1e-9));
    expect(missed.shiftableKwh, closeTo(9, 1e-9));
    expect(missed.eveningPriceEurPerKwh, closeTo(0.28, 1e-9));
    expect(missed.missedEur, closeTo(2.52, 1e-9));
  });

  test('missed savings are capped by the battery size', () {
    const small = SavingsCalculator(SavingsConfig(batteryCapacityKwh: 5));
    final missed = small.missedSavings(readings, DateTime(2026, 6, 1));

    expect(missed.lowPriceExportKwh, closeTo(9, 1e-9));
    expect(missed.shiftableKwh, closeTo(5, 1e-9));
    expect(missed.missedEur, closeTo(1.40, 1e-9));
  });

  test('no cheap export means nothing missed', () {
    final missed = calculator.missedSavings(readings, DateTime(2026, 6, 2));

    expect(missed.lowPriceExportKwh, 0);
    expect(missed.missedEur, 0);
  });
}
