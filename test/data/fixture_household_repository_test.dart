import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:solar_referral/data/fixture_household_repository.dart';

void main() {
  test('fixture has 30 days of consistent hourly data with negative prices', () async {
    final household = await FixtureHouseholdRepository(
      (path) => File(path).readAsString(),
    ).loadHousehold();
    final readings = household.readings;

    expect(household.id, 'hh-1001');
    expect(readings, hasLength(30 * 24));
    expect(readings.first.start, DateTime(2026, 6, 1));
    expect(readings.last.start, DateTime(2026, 6, 30, 23));
    expect(readings.where((r) => r.priceEurPerKwh < 0), isNotEmpty);
    for (final r in readings) {
      expect(r.exportKwh, lessThanOrEqualTo(r.productionKwh + 1e-9));
    }
  });
}
