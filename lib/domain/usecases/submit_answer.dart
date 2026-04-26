import '../entities/challenge_session.dart';

class SubmitAnswer {
  const SubmitAnswer();

  ChallengeSession call(
    ChallengeSession session, {
    required int? selectedIndex,
    bool timedOut = false,
  }) {
    final now = DateTime.now();
    if (timedOut) {
      return session.copyWith(
        submittedAt: now,
        outcome: ChallengeOutcome.timedOut,
      );
    }
    final correct = session.teaser.isCorrect(selectedIndex);
    return session.copyWith(
      selectedIndex: selectedIndex,
      submittedAt: now,
      outcome:
          correct ? ChallengeOutcome.correct : ChallengeOutcome.incorrect,
    );
  }

  /// Mark a session as skipped (via token or penalty).
  ChallengeSession skip(ChallengeSession session) {
    return session.copyWith(
      submittedAt: DateTime.now(),
      outcome: ChallengeOutcome.skipped,
    );
  }
}
