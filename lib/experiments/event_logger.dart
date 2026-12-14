enum EventType { exposure, tap, share, conversion }

/// One analytics event, shaped like a row in the `events` table
/// (see analysis/conversion_by_variant.sql).
class ExperimentEvent {
  const ExperimentEvent({
    required this.type,
    required this.userId,
    required this.experimentKey,
    required this.variant,
    required this.timestamp,
  });

  final EventType type;
  final String userId;
  final String experimentKey;
  final String variant;
  final DateTime timestamp;
}

typedef Clock = DateTime Function();

/// Where experiment events go. In production this would batch events to an
/// analytics pipeline; the app uses [InMemoryEventLogger].
abstract interface class EventLogger {
  void log({
    required EventType type,
    required String userId,
    required String experimentKey,
    required String variant,
  });
}
