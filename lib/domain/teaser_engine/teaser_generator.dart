import 'dart:math';

import '../entities/brain_teaser.dart';
import '../entities/difficulty.dart';

abstract class TeaserGenerator {
  TeaserType get type;
  BrainTeaser generate(Difficulty difficulty, Random rng);
}
