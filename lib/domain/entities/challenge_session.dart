import 'package:equatable/equatable.dart';

import 'brain_teaser.dart';

enum ChallengeOutcome { pending, correct, incorrect, timedOut, skipped }

/// Runtime state of a single user attempt at solving a teaser. Held in a
/// Riverpod notifier; reconstructed per-attempt.
class ChallengeSession extends Equatable {
  const ChallengeSession({
    required this.teaser,
    required this.startedAt,
    this.selectedIndex,
    this.submittedAt,
    this.outcome = ChallengeOutcome.pending,
    this.attemptCount = 1,
    this.blockedPackage,
  });

  final BrainTeaser teaser;
  final DateTime startedAt;
  final int? selectedIndex;
  final DateTime? submittedAt;
  final ChallengeOutcome outcome;
  final int attemptCount;

  /// Package that triggered this session (null for "practice" sessions
  /// launched from the home screen).
  final String? blockedPackage;

  Duration? get timeToSolve => submittedAt?.difference(startedAt);

  bool get isResolved => outcome != ChallengeOutcome.pending;
  bool get isSuccess => outcome == ChallengeOutcome.correct;

  ChallengeSession copyWith({
    BrainTeaser? teaser,
    DateTime? startedAt,
    int? selectedIndex,
    DateTime? submittedAt,
    ChallengeOutcome? outcome,
    int? attemptCount,
    String? blockedPackage,
  }) {
    return ChallengeSession(
      teaser: teaser ?? this.teaser,
      startedAt: startedAt ?? this.startedAt,
      selectedIndex: selectedIndex ?? this.selectedIndex,
      submittedAt: submittedAt ?? this.submittedAt,
      outcome: outcome ?? this.outcome,
      attemptCount: attemptCount ?? this.attemptCount,
      blockedPackage: blockedPackage ?? this.blockedPackage,
    );
  }

  @override
  List<Object?> get props => [
        teaser,
        startedAt,
        selectedIndex,
        submittedAt,
        outcome,
        attemptCount,
        blockedPackage,
      ];
}
