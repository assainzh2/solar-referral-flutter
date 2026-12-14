import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/demo_referrals.dart';
import '../../domain/referral/referral.dart';
import '../../domain/referral/referral_code.dart';
import '../format.dart';
import '../widgets/page_scaffold.dart';
import 'share_referral.dart';

class ReferralScreen extends ConsumerWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(referralCodeProvider);
    final overview = ref.watch(referralOverviewProvider);
    final now = ref.watch(nowProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Invite friends')),
      body: AsyncView(
        value: overview,
        data: (overview) => PageBody(
          children: [
            if (code.value case final code?) _CodeCard(code: code),
            _RewardsSummary(overview: overview),
            Text('Your invites', style: Theme.of(context).textTheme.titleMedium),
            for (final invite in overview.invites)
              _InviteTile(
                invite: invite,
                status: overview.ledger.statusOf(invite.referral, now),
                rewardEur: overview.ledger.rewards
                    .where((r) => r.referredHouseholdId == invite.referral.referredHouseholdId)
                    .map((r) => r.amountEur)
                    .firstOrNull,
              ),
          ],
        ),
      ),
    );
  }
}

class _CodeCard extends ConsumerWidget {
  const _CodeCard({required this.code});

  final ReferralCode code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final link = referralLink(code);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('You and each friend who joins get €50.'),
            const SizedBox(height: 12),
            SelectableText(
              code.value,
              style: theme.textTheme.headlineMedium?.copyWith(letterSpacing: 2),
            ),
            Text(link, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () => copyToClipboard(context, link, 'Link copied'),
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy link'),
                ),
                FilledButton.icon(
                  onPressed: () => shareReferral(
                    context,
                    ref,
                    'I save money with my solar panels using Solar Home. '
                    'Join with my code ${code.value} and we both get €50: $link',
                  ),
                  icon: const Icon(Icons.share),
                  label: const Text('Share'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RewardsSummary extends StatelessWidget {
  const _RewardsSummary({required this.overview});

  final ReferralOverview overview;

  @override
  Widget build(BuildContext context) {
    final joined = overview.ledger.rewards.length;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.savings_outlined),
        title: Text('${euro(overview.ledger.totalPaidEur)} earned'),
        subtitle: Text('$joined of ${overview.invites.length} invited households joined'),
      ),
    );
  }
}

class _InviteTile extends StatelessWidget {
  const _InviteTile({required this.invite, required this.status, required this.rewardEur});

  final InvitedHousehold invite;
  final ReferralStatus status;
  final double? rewardEur;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final referral = invite.referral;
    final (label, color) = switch (status) {
      ReferralStatus.pending => ('Pending', scheme.secondaryContainer),
      ReferralStatus.converted => ('Joined', scheme.primaryContainer),
      ReferralStatus.expired => ('Expired', scheme.surfaceContainerHighest),
    };
    final detail = switch (status) {
      ReferralStatus.pending =>
        'Invited ${shortDate(referral.invitedAt)} · '
            'expires ${shortDate(referral.expiresAt)}',
      ReferralStatus.converted =>
        'Invited ${shortDate(referral.invitedAt)} · '
            'reward ${euro(rewardEur ?? 0)}',
      ReferralStatus.expired =>
        'Invited ${shortDate(referral.invitedAt)} · '
            'expired ${shortDate(referral.expiresAt)}',
    };

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        title: Text(invite.name),
        subtitle: Text(detail),
        trailing: Chip(label: Text(label), backgroundColor: color, side: BorderSide.none),
      ),
    );
  }
}
