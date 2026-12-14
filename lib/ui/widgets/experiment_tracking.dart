import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../experiments/event_logger.dart';
import '../../experiments/experiment_service.dart';

extension ExperimentTracking on WidgetRef {
  /// Logs [type] for [assignment]. Users outside an active experiment are not
  /// counted, so nothing is logged for them.
  void trackExperiment(EventType type, Assignment assignment) {
    if (!assignment.isActive) return;
    read(eventLoggerProvider).log(
      type: type,
      userId: assignment.userId,
      experimentKey: assignment.experimentKey,
      variant: assignment.variant,
    );
  }
}

/// Logs one exposure when [child] is first shown, and again only if the
/// assignment changes (e.g. a different user). Rebuilds do not log.
class LogExposureOnce extends ConsumerStatefulWidget {
  const LogExposureOnce({super.key, required this.assignment, required this.child});

  final Assignment assignment;
  final Widget child;

  @override
  ConsumerState<LogExposureOnce> createState() => _LogExposureOnceState();
}

class _LogExposureOnceState extends ConsumerState<LogExposureOnce> {
  @override
  void initState() {
    super.initState();
    ref.trackExperiment(EventType.exposure, widget.assignment);
  }

  @override
  void didUpdateWidget(LogExposureOnce oldWidget) {
    super.didUpdateWidget(oldWidget);
    final changed =
        oldWidget.assignment.userId != widget.assignment.userId ||
        oldWidget.assignment.variant != widget.assignment.variant;
    if (changed) ref.trackExperiment(EventType.exposure, widget.assignment);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
