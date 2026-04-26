import 'package:equatable/equatable.dart';

import 'brain_teaser.dart';
import 'challenge_session.dart';

class UnlockRecord extends Equatable {
  const UnlockRecord({
    required this.id,
    required this.package,
    required this.teaserType,
    required this.outcome,
    required this.timeToSolveMs,
    required this.createdAt,
    required this.xpEarned,
    this.usedToken = false,
  });

  final String id;
  final String package;
  final TeaserType teaserType;
  final ChallengeOutcome outcome;
  final int timeToSolveMs;
  final DateTime createdAt;
  final int xpEarned;
  final bool usedToken;

  bool get isSuccess => outcome == ChallengeOutcome.correct;

  @override
  List<Object?> get props =>
      [id, package, teaserType, outcome, timeToSolveMs, createdAt, xpEarned, usedToken];
}
