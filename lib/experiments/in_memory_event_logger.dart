import 'dart:async';

import 'event_logger.dart';

/// Keeps events in memory and notifies listeners, so the debug screen can show
/// them live.
class InMemoryEventLogger implements EventLogger {
  InMemoryEventLogger({Clock? clock}) : _clock = clock ?? DateTime.now;

  final Clock _clock;
  final List<ExperimentEvent> _events = [];
  final StreamController<List<ExperimentEvent>> _changes = StreamController.broadcast();

  /// Oldest first.
  List<ExperimentEvent> get events => List.unmodifiable(_events);

  /// Emits the full event list after every new event.
  Stream<List<ExperimentEvent>> get changes => _changes.stream;

  @override
  void log({
    required EventType type,
    required String userId,
    required String experimentKey,
    required String variant,
  }) {
    _events.add(
      ExperimentEvent(
        type: type,
        userId: userId,
        experimentKey: experimentKey,
        variant: variant,
        timestamp: _clock(),
      ),
    );
    _changes.add(events);
  }

  Future<void> dispose() => _changes.close();
}
