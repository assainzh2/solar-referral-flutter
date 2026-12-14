/// What solar saved a household on one day.
class DailySavings {
  const DailySavings({
    required this.day,
    required this.productionKwh,
    required this.consumptionKwh,
    required this.exportKwh,
    required this.savingsEur,
  });

  final DateTime day;
  final double productionKwh;
  final double consumptionKwh;
  final double exportKwh;
  final double savingsEur;
}

/// What a battery would have added on one day, from the household's own data.
class MissedSavings {
  const MissedSavings({
    required this.day,
    required this.lowPriceExportKwh,
    required this.shiftableKwh,
    required this.eveningPriceEurPerKwh,
    required this.missedEur,
  });

  final DateTime day;

  /// Energy exported while the spot price was at or below the threshold.
  final double lowPriceExportKwh;

  /// The part of [lowPriceExportKwh] a battery could have stored (capped by its size).
  final double shiftableKwh;

  /// Average retail price over the evening hours the stored energy would cover.
  final double eveningPriceEurPerKwh;

  final double missedEur;
}
