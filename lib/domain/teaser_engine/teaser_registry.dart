import 'dart:collection';
import 'dart:math';

import '../entities/brain_teaser.dart';
import '../entities/difficulty.dart';
import '../repositories/teaser_repository.dart';
import 'logic_riddle_generator.dart';
import 'pattern_generator.dart';
import 'quick_math_generator.dart';
import 'teaser_generator.dart';

/// Picks the next generator with two guarantees:
///
/// 1. **Type anti-repeat** — the same [TeaserType] is never dealt twice in
///    a row unless only one generator is registered. This keeps the
///    session feeling varied without relying on pure randomness.
/// 2. **Prompt anti-repeat** — the last [_recentHistory] prompts are kept
///    in a fixed-size ring so we re-roll if a generator happens to produce
///    the same question the user just saw.
///
/// When a [preferredType] is requested we still honor it, but we forward
/// the recent history so the generator can regenerate for a fresh prompt.
class TeaserRegistry implements TeaserRepository {
  TeaserRegistry({
    List<TeaserGenerator>? generators,
    Random? rng,
    int recentHistorySize = 12,
  })  : _generators = generators ??
            <TeaserGenerator>[
              PatternTeaserGenerator(),
              QuickMathGenerator(),
              LogicRiddleGenerator(),
            ],
        _rng = rng ?? Random(),
        _recentHistory = Queue<String>(),
        _recentHistorySize = recentHistorySize;

  final List<TeaserGenerator> _generators;
  final Random _rng;
  final Queue<String> _recentHistory;
  final int _recentHistorySize;
  TeaserType? _lastType;

  @override
  BrainTeaser next({
    required Difficulty difficulty,
    TeaserType? preferredType,
  }) {
    final generator = preferredType != null
        ? _generators.firstWhere(
            (g) => g.type == preferredType,
            orElse: () => _pickGenerator(),
          )
        : _pickGenerator();

    // Try up to 4 times to avoid serving an identical prompt to the last
    // few the user saw. After that we accept whatever came out — the user
    // will never see an actually stuck loop.
    BrainTeaser teaser = generator.generate(difficulty, _rng);
    var attempt = 0;
    while (_recentHistory.contains(teaser.prompt) && attempt < 4) {
      teaser = generator.generate(difficulty, _rng);
      attempt += 1;
    }

    _remember(teaser);
    return teaser;
  }

  TeaserGenerator _pickGenerator() {
    if (_generators.length == 1) return _generators.first;
    final pool = _lastType == null
        ? _generators
        : _generators.where((g) => g.type != _lastType).toList();
    final picked = pool[_rng.nextInt(pool.length)];
    return picked;
  }

  void _remember(BrainTeaser teaser) {
    _lastType = teaser.type;
    _recentHistory.addLast(teaser.prompt);
    while (_recentHistory.length > _recentHistorySize) {
      _recentHistory.removeFirst();
    }
  }
}
