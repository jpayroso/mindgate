import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mindgate/domain/entities/brain_teaser.dart';
import 'package:mindgate/domain/entities/difficulty.dart';
import 'package:mindgate/domain/teaser_engine/teaser_registry.dart';

void main() {
  group('TeaserRegistry', () {
    test('produces teasers within the required 5-10 second time window',
        () {
      final registry = TeaserRegistry(rng: Random(42));
      for (var i = 0; i < 60; i++) {
        final difficulty =
            Difficulty.values[i % Difficulty.values.length];
        final teaser = registry.next(difficulty: difficulty);
        expect(
          teaser.timeLimit.inSeconds,
          inInclusiveRange(5, 10),
          reason: 'Teaser time limit must fit within 5-10s contract',
        );
        expect(teaser.choices.length, inInclusiveRange(2, 4));
        expect(teaser.correctIndex, inInclusiveRange(0, 3));
        expect(teaser.correctIndex, lessThan(teaser.choices.length));
      }
    });

    test('does not deal the same teaser type twice in a row', () {
      final registry = TeaserRegistry(rng: Random(1));
      TeaserType? previous;
      for (var i = 0; i < 40; i++) {
        final teaser = registry.next(difficulty: Difficulty.easy);
        if (previous != null) {
          expect(
            teaser.type,
            isNot(previous),
            reason: 'Same type dealt back-to-back at iteration $i',
          );
        }
        previous = teaser.type;
      }
    });

    test('honors a preferred type even across multiple calls', () {
      final registry = TeaserRegistry(rng: Random(7));
      for (var i = 0; i < 12; i++) {
        final teaser = registry.next(
          difficulty: Difficulty.medium,
          preferredType: TeaserType.math,
        );
        expect(teaser.type, TeaserType.math);
      }
    });
  });
}
