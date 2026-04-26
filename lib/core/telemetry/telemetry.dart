import 'package:flutter/foundation.dart';

import '../../domain/entities/brain_teaser.dart';
import '../../domain/entities/challenge_session.dart';
import '../../domain/entities/difficulty.dart';

/// The canonical set of events emitted by the challenge loop. Kept as a
/// sealed hierarchy so adding new events anywhere in the app forces a
/// switch update in every consumer — the Firestore/Analytics backend will
/// slot in once Phase 2 adds remote telemetry.
sealed class TelemetryEvent {
  const TelemetryEvent({required this.timestamp});
  final DateTime timestamp;
  String get name;
  Map<String, Object?> toJson();
}

class ChallengeStartedEvent extends TelemetryEvent {
  ChallengeStartedEvent({
    required this.teaserType,
    required this.difficulty,
    required this.effectiveDifficulty,
    required this.blockedPackage,
    DateTime? at,
  }) : super(timestamp: at ?? DateTime.now());

  final TeaserType teaserType;
  final Difficulty difficulty;
  final Difficulty effectiveDifficulty;
  final String? blockedPackage;

  @override
  String get name => 'challenge_started';

  @override
  Map<String, Object?> toJson() => {
        'type': teaserType.name,
        'difficulty': difficulty.name,
        'effective_difficulty': effectiveDifficulty.name,
        'auto_tuned': difficulty != effectiveDifficulty,
        'package': blockedPackage,
      };
}

class ChallengeResolvedEvent extends TelemetryEvent {
  ChallengeResolvedEvent({
    required this.outcome,
    required this.teaserType,
    required this.difficulty,
    required this.timeToSolveMs,
    required this.blockedPackage,
    DateTime? at,
  }) : super(timestamp: at ?? DateTime.now());

  final ChallengeOutcome outcome;
  final TeaserType teaserType;
  final Difficulty difficulty;
  final int timeToSolveMs;
  final String? blockedPackage;

  @override
  String get name => 'challenge_resolved';

  @override
  Map<String, Object?> toJson() => {
        'outcome': outcome.name,
        'type': teaserType.name,
        'difficulty': difficulty.name,
        'time_to_solve_ms': timeToSolveMs,
        'package': blockedPackage,
      };
}

class UnlockGrantedEvent extends TelemetryEvent {
  UnlockGrantedEvent({
    required this.blockedPackage,
    required this.usedToken,
    required this.wasSkipped,
    DateTime? at,
  }) : super(timestamp: at ?? DateTime.now());

  final String? blockedPackage;
  final bool usedToken;
  final bool wasSkipped;

  @override
  String get name => 'unlock_granted';

  @override
  Map<String, Object?> toJson() => {
        'package': blockedPackage,
        'used_token': usedToken,
        'was_skipped': wasSkipped,
      };
}

class TokenConsumedEvent extends TelemetryEvent {
  TokenConsumedEvent({required this.remaining, DateTime? at})
      : super(timestamp: at ?? DateTime.now());
  final int remaining;

  @override
  String get name => 'token_consumed';

  @override
  Map<String, Object?> toJson() => {'remaining': remaining};
}

/// Sink for [TelemetryEvent]s. Phase 1 uses [DebugTelemetry]; Phase 2 can
/// bind to a `FirebaseAnalyticsTelemetry` without touching any callers.
abstract class Telemetry {
  void log(TelemetryEvent event);

  /// The last N events seen, newest last. Used by the dev-only debug panel
  /// and by QA to eyeball the stream during manual test runs.
  List<TelemetryEvent> get recent;
}

/// Default implementation: keeps a bounded ring buffer of the last 64
/// events and mirrors them to `debugPrint` so developers can watch the
/// flow in the console during `flutter run`.
class DebugTelemetry implements Telemetry {
  DebugTelemetry({int bufferSize = 64}) : _bufferSize = bufferSize;

  final int _bufferSize;
  final List<TelemetryEvent> _buffer = <TelemetryEvent>[];

  @override
  void log(TelemetryEvent event) {
    _buffer.add(event);
    while (_buffer.length > _bufferSize) {
      _buffer.removeAt(0);
    }
    if (kDebugMode) {
      debugPrint(
        '[telemetry] ${event.name} '
        '${event.timestamp.toIso8601String()} ${event.toJson()}',
      );
    }
  }

  @override
  List<TelemetryEvent> get recent => List.unmodifiable(_buffer);
}
