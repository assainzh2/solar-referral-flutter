import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/energy/hourly_reading.dart';
import '../../experiments/experiments.dart';
import '../format.dart';
import '../widgets/experiment_tracking.dart';
import '../widgets/page_scaffold.dart';
import 'referral_share_card.dart';
import 'savings_chart.dart';

class MonthlyReportScreen extends ConsumerWidget {
  const MonthlyReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(nowProvider);
    return Scaffold(
      appBar: AppBar(title: Text('${monthName(month)} report')),
      body: AsyncView(
        value: ref.watch(readingsProvider),
        data: (readings) => _Report(readings: readings, month: month),
      ),
    );
  }
}

class _Report extends ConsumerWidget {
  const _Report({required this.readings, required this.month});

  final List<HourlyReading> readings;
  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calculator = ref.watch(savingsCalculatorProvider);
    final days = calculator.dailySavingsInMonth(readings, month);
    final best = calculator.bestDay(readings, month);
    final total = days.fold<double>(0, (sum, d) => sum + d.savingsEur);
    final produced = days.fold<double>(0, (sum, d) => sum + d.productionKwh);
    final referralsOn =
        ref.watch(featureFlagsProvider).value?.isEnabled(referralProgramFlag) ?? false;
    final trigger = ref.watch(assignmentProvider(ReferralTrigger.key)).value;
    final theme = Theme.of(context);

    if (best == null) {
      return const Center(child: Text('No data for this month yet.'));
    }

    return PageBody(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your panels saved you', style: theme.textTheme.titleMedium),
                Text(
                  euro(total),
                  style: theme.textTheme.displaySmall?.copyWith(color: theme.colorScheme.primary),
                ),
                Text('from ${kwh(produced)} of solar power', style: theme.textTheme.bodyMedium),
                const SizedBox(height: 20),
                SavingsChart(days: days, best: best),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.star, size: 18, color: theme.colorScheme.tertiary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Best day: ${dayMonth(best.day)}, ${euro(best.savingsEur)} saved, '
                        '${kwh(best.productionKwh)} produced',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // Both variants are exposed here, where they start to differ, so the
        // comparison is fair: same audience, only the share card differs.
        if (referralsOn && trigger != null)
          LogExposureOnce(
            assignment: trigger,
            child: trigger.variant == ReferralTrigger.savingsMoment
                ? ReferralShareCard(best: best)
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}
