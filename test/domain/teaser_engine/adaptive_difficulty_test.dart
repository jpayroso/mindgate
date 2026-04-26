import 'package:flutter_test/flutter_test.dart';
import 'package:mindgate/domain/entities/challenge_session.dart';
import 'package:mindgate/domain/entities/difficulty.dart';
import 'package:mindgate/domain/teaser_engine/adaptive_difficulty.dart';

void main() {
  const policy = AdaptiveDifficulty();

  List<ChallengeOutcome> correctRun(int n) =>
      List.filled(n, ChallengeOutcome.correct);
  List<ChallengeOutcome> failRun(int n) =>
      List.filled(n, ChallengeOutcome.incorrect);

  group('AdaptiveDifficulty', () {
    test('holds current difficulty when sample size is too small', () {
      final result = policy.resolve(
        current: Difficulty.easy,
        recent: correctRun(3),
      );
      expect(result, Difficulty.easy);
    });

    test('promotes after a dominant streak of successes', () {
      final result = policy.resolve(
        current: Difficulty.easy,
        recent: correctRun(8),
      );
      expect(result, Difficulty.medium);
    });

    test('demotes after a dominant streak of failures', () {
      final result = policy.resolve(
        current: Difficulty.medium,
        recent: failRun(8),
      );
      expect(result, Difficulty.easy);
    });

    test('never promotes past hard', () {
      final result = policy.resolve(
        current: Difficulty.hard,
        recent: correctRun(8),
      );
      expect(result, Difficulty.hard);
    });

    test('never demotes below easy', () {
      final result = policy.resolve(
        current: Difficulty.easy,
        recent: failRun(8),
      );
      expect(result, Difficulty.easy);
    });

    test('holds in the neutral band between thresholds', () {
      final mixed = [
        ChallengeOutcome.correct,
        ChallengeOutcome.correct,
        ChallengeOutcome.correct,
        ChallengeOutcome.incorrect,
        ChallengeOutcome.incorrect,
        ChallengeOutcome.correct,
      ];
      final result = policy.resolve(
        current: Difficulty.medium,
        recent: mixed,
      );
      expect(result, Difficulty.medium);
    });

    test('respects the enabled flag', () {
      final result = policy.resolve(
        current: Difficulty.easy,
        recent: correctRun(8),
        enabled: false,
      );
      expect(result, Difficulty.easy);
    });
  });
}
