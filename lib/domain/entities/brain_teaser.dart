import 'package:equatable/equatable.dart';

import 'difficulty.dart';

enum TeaserType {
  pattern(label: 'Pattern', tagline: 'Spot the sequence'),
  math(label: 'Quick Math', tagline: 'Crunch the numbers'),
  riddle(label: 'Logic', tagline: 'Read between the lines');

  const TeaserType({required this.label, required this.tagline});
  final String label;
  final String tagline;
}

/// A single playable brain teaser. Multiple-choice only so answer judging
/// is deterministic and instant.
class BrainTeaser extends Equatable {
  const BrainTeaser({
    required this.id,
    required this.type,
    required this.prompt,
    required this.choices,
    required this.correctIndex,
    required this.timeLimit,
    required this.difficulty,
    this.explanation,
  })  : assert(choices.length >= 2 && choices.length <= 4,
            'Teasers must have 2–4 choices'),
        assert(correctIndex >= 0, 'correctIndex must be non-negative');

  final String id;
  final TeaserType type;
  final String prompt;
  final List<String> choices;
  final int correctIndex;
  final Duration timeLimit;
  final Difficulty difficulty;
  final String? explanation;

  bool isCorrect(int? selectedIndex) => selectedIndex == correctIndex;

  String get correctAnswer => choices[correctIndex];

  @override
  List<Object?> get props => [id];
}
