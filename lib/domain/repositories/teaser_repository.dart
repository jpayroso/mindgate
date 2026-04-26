import '../entities/brain_teaser.dart';
import '../entities/difficulty.dart';

abstract class TeaserRepository {
  BrainTeaser next({required Difficulty difficulty, TeaserType? preferredType});
}
