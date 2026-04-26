import '../entities/brain_teaser.dart';
import '../entities/challenge_session.dart';
import '../entities/difficulty.dart';
import '../repositories/teaser_repository.dart';

class StartChallenge {
  const StartChallenge(this._teasers);
  final TeaserRepository _teasers;

  ChallengeSession call({
    required Difficulty difficulty,
    String? blockedPackage,
    TeaserType? preferredType,
  }) {
    final teaser = _teasers.next(
      difficulty: difficulty,
      preferredType: preferredType,
    );
    return ChallengeSession(
      teaser: teaser,
      startedAt: DateTime.now(),
      blockedPackage: blockedPackage,
    );
  }
}
