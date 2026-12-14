import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/energy/hourly_reading.dart';
import '../../experiments/event_logger.dart';
import '../../experiments/experiments.dart';
import '../debug/debug_screen.dart';
import '../format.dart';
import '../referral/referral_screen.dart';
import '../report/monthly_report_screen.dart';
import '../widgets/experiment_tracking.dart';
import '../widgets/page_scaffold.dart';
import 'battery_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final referralsOn =
        ref.watch(featureFlagsProvider).value?.isEnabled(referralProgramFlag) ?? false;

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: () => _open(context, const DebugScreen()),
          child: const Text('Solar Home'),
        ),
        actions: [
          PopupMenuButton<VoidCallback>(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu),
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: () => _open(context, const MonthlyReportScreen()),
                child: const ListTile(
                  leading: Icon(Icons.bar_chart),
                  title: Text('Monthly report'),
                ),
              ),
              if (referralsOn)
                PopupMenuItem(
                  value: () => _openReferralsFromMenu(context, ref),
                  child: const ListTile(
                    leading: Icon(Icons.card_giftcard),
                    title: Text('Invite friends'),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: AsyncView(value: ref.watch(readingsProvider), data: (readings) => _Body(readings)),
    );
  }

  void _openReferralsFromMenu(BuildContext context, WidgetRef ref) {
    final assignment = ref.read(assignmentProvider(ReferralTrigger.key)).value;
    if (assignment != null) ref.trackExperiment(EventType.tap, assignment);
    _open(context, const ReferralScreen());
  }
}

void _open(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

class _Body extends ConsumerWidget {
  const _Body(this.readings);

  final List<HourlyReading> readings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);
    final calculator = ref.watch(savingsCalculatorProvider);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final assignment = ref.watch(assignmentProvider(BatteryCardCopy.key)).value;

    return PageBody(
      children: [
        _TodayCard(readings: readings, now: now),
        _MonthCard(savingsEur: calculator.monthlySavings(readings, now), month: now),
        if (assignment != null)
          BatteryCard(
            assignment: assignment,
            missed: calculator.missedSavings(readings, yesterday),
          ),
        Text(
          'Demo data for one household, June 2026.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.readings, required this.now});

  final List<HourlyReading> readings;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final today = readings.where(
      (r) => r.start.year == now.year && r.start.month == now.month && r.start.day == now.day,
    );
    double sum(double Function(HourlyReading) f) => today.fold<double>(0, (s, r) => s + f(r));
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Today, ${dayMonth(now)}', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            Row(
              children: [
                _Stat(
                  icon: Icons.wb_sunny_outlined,
                  label: 'Produced',
                  value: kwh(sum((r) => r.productionKwh)),
                ),
                _Stat(
                  icon: Icons.home_outlined,
                  label: 'Used',
                  value: kwh(sum((r) => r.consumptionKwh)),
                ),
                _Stat(
                  icon: Icons.upload_outlined,
                  label: 'To grid',
                  value: kwh(sum((r) => r.exportKwh)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(height: 4),
          Text(value, style: theme.textTheme.titleMedium),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.savingsEur, required this.month});

  final double savingsEur;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text('Saved in ${monthName(month)}'),
        subtitle: Text(
          euro(savingsEur),
          style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.primary),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _open(context, const MonthlyReportScreen()),
      ),
    );
  }
}
