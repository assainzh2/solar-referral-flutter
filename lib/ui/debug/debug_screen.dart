import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../experiments/event_logger.dart';
import '../../experiments/experiments.dart';
import '../widgets/page_scaffold.dart';

/// Hidden screen (long-press the app title) that shows the experiment layer
/// at work: who the user is, which variants they got, and every logged event.
class DebugScreen extends ConsumerWidget {
  const DebugScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(userIdProvider);
    final events = ref.watch(loggedEventsProvider).value ?? const [];
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Experiment debug')),
      body: PageBody(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('User', style: theme.textTheme.labelLarge),
                  SelectableText(userId, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  for (final key in [BatteryCardCopy.key, ReferralTrigger.key])
                    _AssignmentRow(experimentKey: key),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonal(
                        onPressed: () => ref
                            .read(userIdProvider.notifier)
                            .switchTo('user-${Random().nextInt(9000) + 1000}'),
                        child: const Text('Switch to random user'),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.read(userIdProvider.notifier).switchTo(UserIdNotifier.demoUserId),
                        child: const Text('Back to demo user'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Text(
            'Logged events (${events.length}), newest first',
            style: theme.textTheme.titleMedium,
          ),
          if (events.isEmpty)
            const Text('No events yet. Go back and use the app.')
          else
            Card(
              margin: EdgeInsets.zero,
              child: Column(children: [for (final e in events.reversed) _EventTile(event: e)]),
            ),
        ],
      ),
    );
  }
}

class _AssignmentRow extends ConsumerWidget {
  const _AssignmentRow({required this.experimentKey});

  final String experimentKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assignment = ref.watch(assignmentProvider(experimentKey)).value;
    final variant = switch (assignment) {
      null => '…',
      final a when !a.isActive => '${a.variant} (experiment off)',
      final a => a.variant,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(experimentKey, style: const TextStyle(fontFamily: 'monospace')),
          ),
          Text(variant, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});

  final ExperimentEvent event;

  @override
  Widget build(BuildContext context) {
    final t = event.timestamp;
    String two(int n) => n.toString().padLeft(2, '0');
    return ListTile(
      dense: true,
      leading: Icon(switch (event.type) {
        EventType.exposure => Icons.visibility_outlined,
        EventType.tap => Icons.touch_app_outlined,
        EventType.share => Icons.share_outlined,
        EventType.conversion => Icons.check_circle_outline,
      }),
      title: Text('${event.type.name} · ${event.experimentKey} / ${event.variant}'),
      subtitle: Text('${event.userId} · ${two(t.hour)}:${two(t.minute)}:${two(t.second)}'),
    );
  }
}
