import 'dart:math';

import 'package:uuid/uuid.dart';

import '../entities/brain_teaser.dart';
import '../entities/difficulty.dart';
import 'teaser_generator.dart';

/// Produces "find the next number" sequence teasers.
///
/// Easy   → arithmetic step (a+d, a+2d, ...).
/// Medium → geometric step (a, ar, ar², ...).
/// Hard   → mixed rules: alternating step, fibonacci, squares.
class PatternTeaserGenerator implements TeaserGenerator {
  PatternTeaserGenerator({Uuid? uuid}) : _uuid = uuid ?? const Uuid();
  final Uuid _uuid;

  @override
  TeaserType get type => TeaserType.pattern;

  @override
  BrainTeaser generate(Difficulty difficulty, Random rng) {
    return switch (difficulty) {
      Difficulty.easy => _arithmetic(rng, difficulty),
      Difficulty.medium => _geometric(rng, difficulty),
      Difficulty.hard => _mixed(rng, difficulty),
    };
  }

  BrainTeaser _arithmetic(Random rng, Difficulty d) {
    final start = rng.nextInt(9) + 1;
    final step = rng.nextInt(5) + 2;
    final seq = List.generate(4, (i) => start + step * i);
    final answer = seq.last + step;
    return _teaser(d, seq, answer, rng);
  }

  BrainTeaser _geometric(Random rng, Difficulty d) {
    final start = rng.nextInt(3) + 2; // 2..4
    final factor = rng.nextInt(2) + 2; // 2..3
    final seq = List.generate(4, (i) => start * _pow(factor, i));
    final answer = seq.last * factor;
    return _teaser(d, seq, answer, rng);
  }

  BrainTeaser _mixed(Random rng, Difficulty d) {
    final kind = rng.nextInt(3);
    switch (kind) {
      case 0: // Fibonacci-style: a, b, a+b, a+2b, ...
        final a = rng.nextInt(4) + 1;
        final b = rng.nextInt(5) + 2;
        final seq = <int>[a, b];
        while (seq.length < 4) {
          seq.add(seq[seq.length - 1] + seq[seq.length - 2]);
        }
        return _teaser(d, seq, seq[2] + seq[3], rng);
      case 1: // Squares: 1,4,9,16 → 25
        final offset = rng.nextInt(3) + 1;
        final seq = List.generate(4, (i) => (i + offset) * (i + offset));
        final next = (offset + 4) * (offset + 4);
        return _teaser(d, seq, next, rng);
      default: // Alternating +step / +bigstep: a, a+s, a+s+b, a+2s+b
        final a = rng.nextInt(5) + 1;
        final s = rng.nextInt(3) + 2;
        final b = rng.nextInt(4) + 3;
        final seq = <int>[a, a + s, a + s + b, a + 2 * s + b];
        final answer = seq.last + b;
        return _teaser(d, seq, answer, rng);
    }
  }

  BrainTeaser _teaser(Difficulty d, List<int> seq, int answer, Random rng) {
    final prompt = '${seq.join(', ')}, ?';
    final choices = _choicesAround(answer, rng);
    final correctIndex = choices.indexOf(answer);
    return BrainTeaser(
      id: _uuid.v4(),
      type: TeaserType.pattern,
      prompt: prompt,
      choices: choices.map((n) => n.toString()).toList(growable: false),
      correctIndex: correctIndex,
      timeLimit: d.timeLimit,
      difficulty: d,
    );
  }

  /// Build four non-negative, non-duplicate distractors around the
  /// correct answer. Range scales with the answer so tiny sequences
  /// don't produce four indistinguishable options and giant ones still
  /// give plausible decoys.
  List<int> _choicesAround(int answer, Random rng) {
    final set = <int>{answer};
    final spread = (answer.abs() ~/ 6).clamp(2, 20);
    var guard = 0;
    while (set.length < 4 && guard < 40) {
      final delta =
          (rng.nextInt(spread) + 1) * (rng.nextBool() ? -1 : 1);
      final candidate = answer + delta;
      if (candidate >= 0) set.add(candidate);
      guard += 1;
    }
    var filler = answer + 1;
    while (set.length < 4) {
      if (filler >= 0) set.add(filler);
      filler += 1;
    }
    final list = set.toList()..shuffle(rng);
    return list;
  }

  int _pow(int base, int exp) {
    var result = 1;
    for (var i = 0; i < exp; i++) {
      result *= base;
    }
    return result;
  }
}
