import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../experiments/event_logger.dart';
import '../../experiments/experiments.dart';
import '../widgets/experiment_tracking.dart';

/// Opens the share sheet and logs a share event for the referral experiment.
/// Where the platform has no share sheet (most desktop browsers) the text is
/// copied to the clipboard instead.
Future<void> shareReferral(BuildContext context, WidgetRef ref, String text) async {
  final assignment = ref.read(assignmentProvider(ReferralTrigger.key)).value;
  if (assignment != null) ref.trackExperiment(EventType.share, assignment);

  try {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: 'Join me on Solar Home', mailToFallbackEnabled: false),
    );
  } catch (_) {
    // Catch everything: in release web builds a browser without the Web Share
    // API surfaces as a raw JS TypeError, not an Exception.
    if (context.mounted) await copyToClipboard(context, text, 'Copied. Paste it into any chat.');
  }
}

/// Copies [text] and confirms with a snackbar. If the clipboard is blocked
/// (e.g. the browser tab has no focus), the snackbar shows the text instead.
Future<void> copyToClipboard(BuildContext context, String text, String confirmation) async {
  var message = confirmation;
  try {
    await Clipboard.setData(ClipboardData(text: text));
  } on PlatformException {
    message = text;
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: SelectableText(message)));
  }
}
