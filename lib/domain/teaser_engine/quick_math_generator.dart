import 'dart:math';

import 'package:uuid/uuid.dart';

import '../entities/brain_teaser.dart';
import '../entities/difficulty.dart';
import 'teaser_generator.dart';

/// Fast arithmetic teasers. Difficulty controls operand ranges and the
/// variety of operators used.
class QuickMathGenerator implements TeaserGenerator {
  QuickMathGenerator({Uuid? uuid}) : _uuid = uuid ?? const Uuid();
  final Uuid _uuid;

  @override
  TeaserType get type => TeaserType.math;

  @override
  BrainTeaser generate(Difficulty difficulty, Random rng) {
    final (a, b, op, answer) = _expression(difficulty, rng);
    final prompt = '$a $op $b = ?';
    final choices = _choicesAround(answer, rng);
    final correctIndex = choices.indexOf(answer);
    return BrainTeaser(
      id: _uuid.v4(),
      type: TeaserType.math,
      prompt: prompt,
      choices: choices.map((n) => n.toString()).toList(growable: false),
      correctIndex: correctIndex,
      timeLimit: difficulty.timeLimit,
      difficulty: difficulty,
    );
  }

  (int a, int b, String op, int answer) _expression(
    Difficulty difficulty,
    Random rng,
  ) {
    switch (difficulty) {
      case Difficulty.easy:
        final add = rng.nextBool();
        final a = rng.nextInt(9) + 1;
        final b = rng.nextInt(9) + 1;
        if (add) return (a, b, '+', a + b);
        final big = a > b ? a : b;
        final small = a > b ? b : a;
        return (big, small, '-', big - small);
      case Difficulty.medium:
        final r = rng.nextInt(3);
        if (r == 0) {
          final a = rng.nextInt(40) + 10;
          final b = rng.nextInt(40) + 10;
          return (a, b, '+', a + b);
        } else if (r == 1) {
          final a = rng.nextInt(40) + 20;
          final b = rng.nextInt(a - 5) + 5;
          return (a, b, '-', a - b);
        } else {
          final a = rng.nextInt(8) + 2;
          final b = rng.nextInt(8) + 2;
          return (a, b, '×', a * b);
        }
      case Difficulty.hard:
        final r = rng.nextInt(4);
        if (r == 0) {
          final b = rng.nextInt(10) + 2;
          final q = rng.nextInt(10) + 2;
          final a = b * q;
          return (a, b, '÷', q);
        } else if (r == 1) {
          // a × b where a, b in 6..14
          final a = rng.nextInt(9) + 6;
          final b = rng.nextInt(9) + 6;
          return (a, b, '×', a * b);
        } else if (r == 2) {
          final a = rng.nextInt(80) + 20;
          final b = rng.nextInt(80) + 20;
          return (a, b, '+', a + b);
        } else {
          final a = rng.nextInt(80) + 40;
          final b = rng.nextInt(a - 10) + 10;
          return (a, b, '-', a - b);
        }
    }
  }

  /// Build four non-negative, non-duplicate distractors close enough to
  /// the right answer that users have to actually think, but far enough
  /// that there's one obvious right pick in the visual grid.
  List<int> _choicesAround(int answer, Random rng) {
    final set = <int>{answer};
    var guard = 0;
    while (set.length < 4 && guard < 40) {
      final spread = (answer.abs() ~/ 6).clamp(2, 25);
      final delta =
          (rng.nextInt(spread) + 1) * (rng.nextBool() ? -1 : 1);
      final candidate = answer + delta;
      if (candidate >= 0) set.add(candidate);
      guard += 1;
    }
    // Fallback filler so we never return fewer than 4 choices on a degenerate
    // run (e.g. answer = 0 with narrow spread).
    var filler = answer + 1;
    while (set.length < 4) {
      if (filler >= 0) set.add(filler);
      filler += 1;
    }
    final list = set.toList()..shuffle(rng);
    return list;
  }
}
