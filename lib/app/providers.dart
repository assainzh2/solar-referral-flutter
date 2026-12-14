import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demo_referrals.dart';
import '../data/fixture_household_repository.dart';
import '../domain/energy/hourly_reading.dart';
import '../domain/energy/household.dart';
import '../domain/energy/household_repository.dart';
import '../domain/energy/savings_calculator.dart';
import '../domain/referral/referral_code.dart';
import '../experiments/event_logger.dart';
import '../experiments/experiment_service.dart';
import '../experiments/experiments.dart';
import '../experiments/feature_flags.dart';
import '../experiments/in_memory_event_logger.dart';

/// The fixture covers June 2026, so the app runs at a fixed "now":
/// the evening of the last day.
final demoNow = DateTime(2026, 6, 30, 20);

// --- Data ---------------------------------------------------------------

final textLoaderProvider = Provider<TextLoader>((ref) => rootBundle.loadString);

final householdRepositoryProvider = Provider<HouseholdRepository>(
  (ref) => FixtureHouseholdRepository(ref.watch(textLoaderProvider)),
);

final householdProvider = FutureProvider<Household>(
  (ref) => ref.watch(householdRepositoryProvider).loadHousehold(),
);

final nowProvider = Provider<DateTime>((ref) => demoNow);

/// Readings up to "now", so no screen shows hours that have not happened yet.
final readingsProvider = FutureProvider<List<HourlyReading>>((ref) async {
  final household = await ref.watch(householdProvider.future);
  final now = ref.watch(nowProvider);
  return household.readings.where((r) => r.start.isBefore(now)).toList();
});

final savingsCalculatorProvider = Provider<SavingsCalculator>((ref) => const SavingsCalculator());

// --- Experiments --------------------------------------------------------

final featureFlagsProvider = FutureProvider<FeatureFlags>((ref) async {
  final json = await ref.watch(textLoaderProvider)('assets/config/flags.json');
  return FeatureFlags.fromJson(jsonDecode(json) as Map<String, dynamic>);
});

/// The signed-in user. The demo starts as the household owner; the debug
/// screen can switch to any id to show other assignments.
final userIdProvider = NotifierProvider<UserIdNotifier, String>(UserIdNotifier.new);

class UserIdNotifier extends Notifier<String> {
  static const demoUserId = 'user-1005';

  @override
  String build() => demoUserId;

  void switchTo(String userId) => state = userId;
}

final experimentServiceProvider = Provider<ExperimentService>((ref) => const ExperimentService());

final assignmentProvider = FutureProvider.family<Assignment, String>((ref, experimentKey) async {
  final flags = await ref.watch(featureFlagsProvider.future);
  final userId = ref.watch(userIdProvider);
  final config = flags.experiments[experimentKey];
  if (config == null) {
    return Assignment(
      userId: userId,
      experimentKey: experimentKey,
      variant: controlVariants[experimentKey]!,
      isActive: false,
    );
  }
  return ref.watch(experimentServiceProvider).assignmentFor(userId, config);
});

final inMemoryEventLoggerProvider = Provider<InMemoryEventLogger>((ref) {
  final logger = InMemoryEventLogger();
  ref.onDispose(logger.dispose);
  return logger;
});

final eventLoggerProvider = Provider<EventLogger>((ref) => ref.watch(inMemoryEventLoggerProvider));

final loggedEventsProvider = StreamProvider<List<ExperimentEvent>>((ref) async* {
  final logger = ref.watch(inMemoryEventLoggerProvider);
  yield logger.events;
  yield* logger.changes;
});

// --- Referrals ----------------------------------------------------------

final referralCodeProvider = FutureProvider<ReferralCode>((ref) async {
  final household = await ref.watch(householdProvider.future);
  return ReferralCode.forOwner(userId: ref.watch(userIdProvider), householdId: household.id);
});

final referralOverviewProvider = FutureProvider<ReferralOverview>(
  (ref) async => demoReferrals(await ref.watch(referralCodeProvider.future)),
);

String referralLink(ReferralCode code) => 'https://solarhome.example/r/${code.value}';
