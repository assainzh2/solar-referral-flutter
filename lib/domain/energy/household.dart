import 'hourly_reading.dart';

class Household {
  const Household({
    required this.id,
    required this.ownerUserId,
    required this.displayName,
    required this.readings,
  });

  final String id;
  final String ownerUserId;
  final String displayName;

  /// Hourly readings in chronological order.
  final List<HourlyReading> readings;
}
