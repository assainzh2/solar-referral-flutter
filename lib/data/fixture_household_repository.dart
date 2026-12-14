import 'dart:convert';

import '../domain/energy/hourly_reading.dart';
import '../domain/energy/household.dart';
import '../domain/energy/household_repository.dart';

/// Reads a text asset by path. In the app this is `rootBundle.loadString`;
/// tests pass a function that reads the file from disk.
typedef TextLoader = Future<String> Function(String path);

/// [HouseholdRepository] backed by the JSON fixture in `assets/fixtures/`.
class FixtureHouseholdRepository implements HouseholdRepository {
  FixtureHouseholdRepository(this._load, {this.path = 'assets/fixtures/household.json'});

  final TextLoader _load;
  final String path;

  @override
  Future<Household> loadHousehold() async {
    final json = jsonDecode(await _load(path)) as Map<String, dynamic>;
    final household = json['household'] as Map<String, dynamic>;
    final readings = (json['readings'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(_readingFromJson)
        .toList();

    return Household(
      id: household['id'] as String,
      ownerUserId: household['ownerUserId'] as String,
      displayName: household['displayName'] as String,
      readings: readings,
    );
  }

  static HourlyReading _readingFromJson(Map<String, dynamic> json) => HourlyReading(
    start: DateTime.parse(json['hour'] as String),
    productionKwh: (json['productionKwh'] as num).toDouble(),
    consumptionKwh: (json['consumptionKwh'] as num).toDouble(),
    exportKwh: (json['exportKwh'] as num).toDouble(),
    priceEurPerKwh: (json['priceEurPerKwh'] as num).toDouble(),
  );
}
