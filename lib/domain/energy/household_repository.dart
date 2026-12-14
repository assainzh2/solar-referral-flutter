import 'household.dart';

/// Source of a household's energy data.
///
/// The app ships a fixture-backed implementation. A client for a real
/// backend-for-frontend implements the same contract, and nothing above the
/// data layer changes.
abstract interface class HouseholdRepository {
  Future<Household> loadHousehold();
}
