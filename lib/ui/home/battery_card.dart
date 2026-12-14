import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/energy/savings_results.dart';
import '../../experiments/event_logger.dart';
import '../../experiments/experiment_service.dart';
import '../../experiments/experiments.dart';
import '../format.dart';
import '../widgets/experiment_tracking.dart';

class BatteryCopy {
  const BatteryCopy({required this.title, required this.body});

  final String title;
  final String body;
}

/// Below this, "a battery would have saved you €0.12" undersells the product,
/// so the personal variant falls back to the generic copy on dull days.
/// Analysis stays intention-to-treat: the user still counts as "personal".
const minPersonalSavingsEur = 0.5;

BatteryCopy batteryCopy(String variant, MissedSavings missed) {
  if (variant == BatteryCardCopy.personal && missed.missedEur >= minPersonalSavingsEur) {
    return BatteryCopy(
      title: 'Yesterday you exported ${kwh(missed.lowPriceExportKwh)} for almost nothing.',
      body: 'A battery would have saved you ${euro(missed.missedEur)}.',
    );
  }
  return const BatteryCopy(
    title: 'Add a battery and save more',
    body: 'Store your midday solar power and use it in the evening.',
  );
}

class BatteryCard extends ConsumerWidget {
  const BatteryCard({super.key, required this.assignment, required this.missed});

  final Assignment assignment;
  final MissedSavings missed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final copy = batteryCopy(assignment.variant, missed);
    final theme = Theme.of(context);
    return LogExposureOnce(
      assignment: assignment,
      child: Card(
        color: theme.colorScheme.secondaryContainer,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _onTap(context, ref),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.battery_charging_full, size: 32, color: theme.colorScheme.secondary),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(copy.title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(copy.body, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 8),
                      Text(
                        'Get a free quote',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _onTap(BuildContext context, WidgetRef ref) async {
    ref.trackExperiment(EventType.tap, assignment);
    final requested = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _QuoteSheet(),
    );
    if (requested != true || !context.mounted) return;
    ref.trackExperiment(EventType.conversion, assignment);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Thanks! An installer will contact you (demo).')));
  }
}

class _QuoteSheet extends StatelessWidget {
  const _QuoteSheet();

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Free battery quote', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'We size the battery from your own production and evening use. '
            'No commitment.',
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Request quote'),
          ),
        ],
      ),
    ),
  );
}
