import 'package:flutter_test/flutter_test.dart';
import 'package:solar_referral/experiments/experiment_service.dart';
import 'package:solar_referral/experiments/feature_flags.dart';

void main() {
  const service = ExperimentService();
  final users = [for (var i = 0; i < 10000; i++) 'user-$i'];

  Map<String, int> countVariants(List<String> variants, List<int> weights) {
    final counts = {for (final v in variants) v: 0};
    for (final user in users) {
      final variant = service.assign(user, 'test_experiment', variants, weights);
      counts[variant] = counts[variant]! + 1;
    }
    return counts;
  }

  test('assignment is deterministic', () {
    for (final user in users.take(500)) {
      final first = service.assign(user, 'battery_card_copy', ['control', 'personal'], [50, 50]);
      final again = const ExperimentService().assign(
        user,
        'battery_card_copy',
        ['control', 'personal'],
        [50, 50],
      );
      expect(again, first, reason: user);
    }
  });

  test('different experiments split users independently', () {
    final sameInBoth = users.where(
      (u) =>
          service.assign(u, 'experiment_a', ['a', 'b'], [50, 50]) ==
          service.assign(u, 'experiment_b', ['a', 'b'], [50, 50]),
    );
    // Independent 50/50 splits agree for about half of all users.
    expect(sameInBoth.length / users.length, inInclusiveRange(0.48, 0.52));
  });

  test('50/50 lands within 48–52% per variant over 10,000 users', () {
    final counts = countVariants(['control', 'treatment'], [50, 50]);
    for (final count in counts.values) {
      expect(count / users.length, inInclusiveRange(0.48, 0.52));
    }
  });

  test('90/10 weights are respected', () {
    final counts = countVariants(['control', 'treatment'], [90, 10]);
    expect(counts['control']! / users.length, inInclusiveRange(0.885, 0.915));
    expect(counts['treatment']! / users.length, inInclusiveRange(0.085, 0.115));
  });

  test('a variant with weight 0 is never assigned', () {
    expect(countVariants(['control', 'treatment'], [100, 0])['treatment'], 0);
  });

  test('rejects invalid configs', () {
    expect(() => service.assign('u', 'e', [], []), throwsArgumentError);
    expect(() => service.assign('u', 'e', ['a', 'b'], [100]), throwsArgumentError);
    expect(() => service.assign('u', 'e', ['a', 'b'], [-1, 2]), throwsArgumentError);
    expect(() => service.assign('u', 'e', ['a', 'b'], [0, 0]), throwsArgumentError);
  });

  test('a switched-off experiment shows control and is not active', () {
    const config = ExperimentConfig(
      key: 'battery_card_copy',
      enabled: false,
      variants: ['control', 'personal'],
      weights: [0, 100],
    );
    final assignment = service.assignmentFor('user-1', config);

    expect(assignment.variant, 'control');
    expect(assignment.isActive, isFalse);
  });
}
