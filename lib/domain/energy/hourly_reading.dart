/// One hour of metered energy data for a household without a battery.
class HourlyReading {
  const HourlyReading({
    required this.start,
    required this.productionKwh,
    required this.consumptionKwh,
    required this.exportKwh,
    required this.priceEurPerKwh,
  });

  /// Local start time of the hour.
  final DateTime start;
  final double productionKwh;
  final double consumptionKwh;
  final double exportKwh;

  /// Day-ahead spot price for this hour. Can be negative.
  final double priceEurPerKwh;

  /// Solar energy used directly in the home instead of being exported.
  double get selfConsumedKwh => productionKwh - exportKwh;
}
