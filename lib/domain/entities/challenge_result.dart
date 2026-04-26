import 'package:equatable/equatable.dart';

import 'brain_teaser.dart';
import 'challenge_session.dart';

/// Final, persisted record of a single resolved challenge.
class ChallengeResult extends Equatable {
  const ChallengeResult({
    required this.teaserId,
    required this.type,
    required this.outcome,
    required this.timeToSolve,
    required this.xpEarned,
    required this.finishedAt,
    this.blockedPackage,
  });

  final String teaserId;
  final TeaserType type;
  final ChallengeOutcome outcome;
  final Duration timeToSolve;
  final int xpEarned;
  final DateTime finishedAt;
  final String? blockedPackage;

  bool get isSuccess => outcome == ChallengeOutcome.correct;

  @override
  List<Object?> get props =>
      [teaserId, type, outcome, timeToSolve, xpEarned, finishedAt, blockedPackage];
}
