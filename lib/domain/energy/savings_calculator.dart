import 'dart:math';

import 'hourly_reading.dart';
import 'savings_results.dart';

class SavingsConfig {
  const SavingsConfig({
    this.gridSurchargeEurPerKwh = 0.16,
    this.lowPriceThresholdEurPerKwh = 0.02,
    this.batteryCapacityKwh = 10,
    this.eveningStartHour = 18,
    this.eveningEndHour = 22,
  });

  /// Grid fees and taxes added to the spot price for energy bought from the grid.
  final double gridSurchargeEurPerKwh;

  /// Export at or below this spot price counts as "for almost nothing".
  final double lowPriceThresholdEurPerKwh;

  /// Usable battery capacity: the most energy that can be shifted per day.
  final double batteryCapacityKwh;

  /// Evening window [start, end) a battery would discharge into.
  final int eveningStartHour;
  final int eveningEndHour;
}

/// Turns hourly readings into the savings figures the app shows.
///
/// Savings model, per hour:
/// - self-consumed solar avoids buying at the retail price (spot + surcharge),
/// - exported solar earns the spot price, which costs money when it is negative.
class SavingsCalculator {
  const SavingsCalculator([this.config = const SavingsConfig()]);

  final SavingsConfig config;

  double retailPrice(double spotEurPerKwh) => spotEurPerKwh + config.gridSurchargeEurPerKwh;

  double hourlySavings(HourlyReading r) =>
      r.selfConsumedKwh * retailPrice(r.priceEurPerKwh) + r.exportKwh * r.priceEurPerKwh;

  /// Savings per day for the calendar month containing [month], oldest first.
  List<DailySavings> dailySavingsInMonth(List<HourlyReading> readings, DateTime month) {
    final byDay = <DateTime, List<HourlyReading>>{};
    for (final r in readings) {
      if (r.start.year == month.year && r.start.month == month.month) {
        byDay.putIfAbsent(_dayOf(r.start), () => []).add(r);
      }
    }
    final days = byDay.keys.toList()..sort();
    return [for (final day in days) _summarise(day, byDay[day]!)];
  }

  double monthlySavings(List<HourlyReading> readings, DateTime month) =>
      dailySavingsInMonth(readings, month).fold<double>(0, (sum, d) => sum + d.savingsEur);

  /// The day with the highest savings in the month, or null if there is no data.
  DailySavings? bestDay(List<HourlyReading> readings, DateTime month) {
    final days = dailySavingsInMonth(readings, month);
    if (days.isEmpty) return null;
    return days.reduce((best, d) => d.savingsEur > best.savingsEur ? d : best);
  }

  /// What a battery of [SavingsConfig.batteryCapacityKwh] would have saved on [day]:
  /// cheap midday export, stored and used in the evening instead of buying
  /// from the grid at the average evening retail price.
  MissedSavings missedSavings(List<HourlyReading> readings, DateTime day) {
    final hours = readings.where((r) => _dayOf(r.start) == _dayOf(day));

    final lowPriceExportKwh = hours
        .where((r) => r.priceEurPerKwh <= config.lowPriceThresholdEurPerKwh)
        .fold<double>(0, (sum, r) => sum + r.exportKwh);

    final eveningPrices = [
      for (final r in hours)
        if (r.start.hour >= config.eveningStartHour && r.start.hour < config.eveningEndHour)
          retailPrice(r.priceEurPerKwh),
    ];
    final eveningPrice = eveningPrices.isEmpty
        ? 0.0
        : eveningPrices.reduce((a, b) => a + b) / eveningPrices.length;

    final shiftableKwh = min(lowPriceExportKwh, config.batteryCapacityKwh);
    return MissedSavings(
      day: _dayOf(day),
      lowPriceExportKwh: lowPriceExportKwh,
      shiftableKwh: shiftableKwh,
      eveningPriceEurPerKwh: eveningPrice,
      missedEur: shiftableKwh * eveningPrice,
    );
  }

  DailySavings _summarise(DateTime day, List<HourlyReading> hours) {
    double sum(double Function(HourlyReading) f) => hours.fold<double>(0, (s, r) => s + f(r));
    return DailySavings(
      day: day,
      productionKwh: sum((r) => r.productionKwh),
      consumptionKwh: sum((r) => r.consumptionKwh),
      exportKwh: sum((r) => r.exportKwh),
      savingsEur: sum(hourlySavings),
    );
  }

  static DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
}
