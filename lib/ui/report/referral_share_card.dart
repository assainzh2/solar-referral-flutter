import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../domain/energy/savings_results.dart';
import '../format.dart';
import '../referral/share_referral.dart';

/// The "savings moment": turns the best day of the month into something worth
/// sharing, with the user's referral link attached.
class ReferralShareCard extends ConsumerWidget {
  const ReferralShareCard({super.key, required this.best});

  final DailySavings best;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(referralCodeProvider).value;
    final theme = Theme.of(context);
    final headline = 'On ${dayMonth(best.day)} your panels saved you ${euro(best.savingsEur)}.';

    return Card(
      color: theme.colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(headline, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Know someone with a sunny roof? You both get €50 when they join.'),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: code == null
                  ? null
                  : () => shareReferral(
                      context,
                      ref,
                      '$headline Join Solar Home with my code ${code.value} '
                      'and we both get €50: ${referralLink(code)}',
                    ),
              icon: const Icon(Icons.share),
              label: const Text('Share my sunny day'),
            ),
          ],
        ),
      ),
    );
  }
}
