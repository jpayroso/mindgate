import 'dart:math';

import 'package:uuid/uuid.dart';

import '../entities/brain_teaser.dart';
import '../entities/difficulty.dart';
import 'teaser_generator.dart';

class _RiddleTemplate {
  const _RiddleTemplate({
    required this.difficulty,
    required this.prompt,
    required this.choices,
    required this.correctIndex,
    this.explanation,
  });
  final Difficulty difficulty;
  final String prompt;
  final List<String> choices;
  final int correctIndex;
  final String? explanation;
}

/// Curated bank of short, intuitive logic riddles.
///
/// Design rules for each entry:
/// * Readable in <2 seconds.
/// * Single unambiguous answer.
/// * No trick wording that feels unfair.
/// * Each difficulty tier has at least 18 items so repeats stay rare.
class LogicRiddleGenerator implements TeaserGenerator {
  LogicRiddleGenerator({Uuid? uuid}) : _uuid = uuid ?? const Uuid();
  final Uuid _uuid;

  @override
  TeaserType get type => TeaserType.riddle;

  @override
  BrainTeaser generate(Difficulty difficulty, Random rng) {
    final pool = _bank.where((r) => r.difficulty == difficulty).toList();
    final template = pool[rng.nextInt(pool.length)];

    final indexed = List.generate(
      template.choices.length,
      (i) => (i, template.choices[i]),
    )..shuffle(rng);

    final shuffledChoices = indexed.map((e) => e.$2).toList();
    final newCorrect =
        indexed.indexWhere((e) => e.$1 == template.correctIndex);

    return BrainTeaser(
      id: _uuid.v4(),
      type: TeaserType.riddle,
      prompt: template.prompt,
      choices: shuffledChoices,
      correctIndex: newCorrect,
      timeLimit: difficulty.timeLimit,
      difficulty: difficulty,
      explanation: template.explanation,
    );
  }

  static final List<_RiddleTemplate> _bank = [
    // ----------------------------- easy -----------------------------
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Which comes next: Monday, Wednesday, Friday, …?',
      choices: ['Saturday', 'Sunday', 'Tuesday', 'Thursday'],
      correctIndex: 1,
      explanation: 'Every other day: Mon, Wed, Fri, Sun.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Odd one out:',
      choices: ['Apple', 'Banana', 'Carrot', 'Mango'],
      correctIndex: 2,
      explanation: 'Carrot is a vegetable; the rest are fruits.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Which shape has 3 sides?',
      choices: ['Square', 'Triangle', 'Hexagon', 'Circle'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'If it is 3 PM now, what time will it be in 5 hours?',
      choices: ['7 PM', '8 PM', '6 PM', '9 PM'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Which word rhymes with "light"?',
      choices: ['Lake', 'Night', 'Soup', 'Plate'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Biggest animal?',
      choices: ['Blue whale', 'Elephant', 'Dog', 'Shark'],
      correctIndex: 0,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'What number comes after 17?',
      choices: ['19', '20', '16', '18'],
      correctIndex: 3,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'How many legs does a spider have?',
      choices: ['6', '8', '10', '4'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Which is heaviest?',
      choices: [
        '1 kg feathers',
        '1 kg iron',
        'They weigh the same',
        '1 kg water',
      ],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'The opposite of "up" is…',
      choices: ['Left', 'Down', 'Above', 'Right'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Which month has exactly 28 days?',
      choices: ['February only', 'All of them', 'March', 'December'],
      correctIndex: 1,
      explanation: 'Every month has at least 28 days.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Which of these is a primary color?',
      choices: ['Green', 'Orange', 'Blue', 'Purple'],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'A quarter has how many wheels?',
      choices: ['0', '2', '4', '1'],
      correctIndex: 0,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Which planet is closest to the Sun?',
      choices: ['Venus', 'Earth', 'Mars', 'Mercury'],
      correctIndex: 3,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'How many sides does a hexagon have?',
      choices: ['5', '6', '7', '8'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Which of these is an even number?',
      choices: ['3', '7', '10', '15'],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'What colour do you get mixing blue + yellow?',
      choices: ['Green', 'Purple', 'Orange', 'Brown'],
      correctIndex: 0,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Which one is a mammal?',
      choices: ['Shark', 'Dolphin', 'Tuna', 'Octopus'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'How many minutes in an hour?',
      choices: ['30', '45', '60', '90'],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.easy,
      prompt: 'Which of these is NOT a day of the week?',
      choices: ['Tuesday', 'Saturday', 'Januday', 'Thursday'],
      correctIndex: 2,
    ),

    // ---------------------------- medium ----------------------------
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'Anna is taller than Ben. Ben is taller than Cal. Who is shortest?',
      choices: ['Anna', 'Ben', 'Cal', 'Cannot tell'],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'If today is Thursday, what day was it 3 days ago?',
      choices: ['Monday', 'Sunday', 'Tuesday', 'Wednesday'],
      correctIndex: 0,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'You have 3 apples and take 2. How many do you have?',
      choices: ['1', '2', '3', '5'],
      correctIndex: 1,
      explanation: 'You took 2, so you have 2 of them.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'Which of these is a prime number?',
      choices: ['9', '15', '11', '21'],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'Which word doesn\'t fit?',
      choices: ['River', 'Lake', 'Ocean', 'Desert'],
      correctIndex: 3,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'Half of 50% is…',
      choices: ['25%', '10%', '50%', '75%'],
      correctIndex: 0,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'Two coins total 30¢. One is not a nickel. What are they?',
      choices: ['Two nickels', 'Quarter + nickel', 'Dime + dime', 'Two dimes'],
      correctIndex: 1,
      explanation: '"One is not a nickel" — the other one is.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'A box has red & blue balls, 2:3. Which color is more?',
      choices: ['Red', 'Blue', 'Same', 'Cannot tell'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'The 3rd letter of "MINDGATE"?',
      choices: ['N', 'D', 'G', 'I'],
      correctIndex: 0,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'If the word "robot" were spelled backwards, it would start with…',
      choices: ['t', 'r', 'o', 'b'],
      correctIndex: 0,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'Which fraction is largest?',
      choices: ['1/2', '1/3', '1/4', '1/6'],
      correctIndex: 0,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'A is east of B. C is west of B. Who\'s furthest east?',
      choices: ['A', 'B', 'C', 'Cannot tell'],
      correctIndex: 0,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'Which is the largest continent by land area?',
      choices: ['Africa', 'Asia', 'Europe', 'North America'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'You walk 1 mile south, 1 east, 1 north. You\'re…',
      choices: [
        'Back where you started',
        '1 mile from start',
        '2 miles from start',
        '3 miles from start',
      ],
      correctIndex: 1,
      explanation: 'Only true at the North Pole. Generally you\'re 1 mile east.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: '30% of 60 is…',
      choices: ['12', '18', '21', '24'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'Which is the odd word out?',
      choices: ['Saw', 'Hammer', 'Screwdriver', 'Apple'],
      correctIndex: 3,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'Sum of angles in a triangle?',
      choices: ['90°', '120°', '180°', '360°'],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'Which one is heavier: 1 kg of bricks or 1000 g of cotton?',
      choices: ['Bricks', 'Cotton', 'Same', 'Cannot tell'],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: '8 birds on a wire. 2 fly away. How many are on the wire?',
      choices: ['10', '8', '6', '2'],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.medium,
      prompt: 'If all Bloops are Razzles and all Razzles are Lazzles, all Bloops are…',
      choices: ['Bloops only', 'Razzles and Lazzles', 'Only Lazzles', 'Cannot tell'],
      correctIndex: 1,
    ),

    // ----------------------------- hard -----------------------------
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'A = 2B. B = 2C. If A+B+C = 28, B = ?',
      choices: ['4', '8', '12', '16'],
      correctIndex: 1,
      explanation: 'A=16, B=8, C=4 → sum 28.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'Mary has 4 daughters. Each has one brother. How many kids total?',
      choices: ['4', '5', '8', '9'],
      correctIndex: 1,
      explanation: 'The brother is shared among all sisters.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'Next in 2, 6, 12, 20, ?',
      choices: ['28', '30', '32', '40'],
      correctIndex: 1,
      explanation: 'Differences grow by 2: +4, +6, +8, +10.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'All flops are flams. Some flips are flops. So some flips are…',
      choices: ['flims', 'flams', 'neither', 'cannot tell'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'I speak without a mouth and hear without ears. What am I?',
      choices: ['Wind', 'Echo', 'Shadow', 'Dream'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'Which is largest?',
      choices: ['1/2 + 1/3', '2/3 + 1/4', '7/8', '1'],
      correctIndex: 3,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: '3 people shake hands once with each other. How many handshakes?',
      choices: ['2', '3', '4', '6'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'The more you take, the more you leave behind. What are they?',
      choices: ['Breaths', 'Words', 'Footsteps', 'Memories'],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'Fibonacci: 1, 1, 2, 3, 5, ?, 13',
      choices: ['7', '8', '9', '10'],
      correctIndex: 1,
      explanation: '5 + 3 = 8.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'A farmer has 17 sheep, all but 9 run away. How many left?',
      choices: ['8', '9', '17', '0'],
      correctIndex: 1,
      explanation: '"All but 9" = 9 remain.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'What\'s next: 1, 4, 9, 16, 25, ?',
      choices: ['32', '35', '36', '49'],
      correctIndex: 2,
      explanation: 'Squares: 6² = 36.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'You see one in Jan, two in Feb, three in March. What?',
      choices: ['Rain', 'Leaves', 'Letters in the month', 'Snowflakes'],
      correctIndex: 2,
      explanation: '"January" has 1 "a", "February" has 2 "a"s, "March" has 3.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'Doubling daily: day 1 = 1 cent. How much on day 10?',
      choices: ['\$1.00', '\$5.12', '\$10.24', '\$51.20'],
      correctIndex: 1,
      explanation: '2^9 cents = 512¢ = \$5.12.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'Average of 4, 8, 12, 16 is…',
      choices: ['8', '10', '12', '14'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'A bat + ball = \$1.10. Bat costs \$1 more than ball. Ball costs…',
      choices: ['\$0.05', '\$0.10', '\$0.15', '\$0.25'],
      correctIndex: 0,
      explanation: 'Ball 5¢, bat \$1.05.',
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'In 5 minutes, 5 machines make 5 widgets. 100 machines make 100 widgets in…',
      choices: ['1 minute', '5 minutes', '20 minutes', '100 minutes'],
      correctIndex: 1,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'Lily pad doubles daily, covers lake in 48 days. Half in…',
      choices: ['24 days', '36 days', '47 days', '12 days'],
      correctIndex: 2,
    ),
    _RiddleTemplate(
      difficulty: Difficulty.hard,
      prompt: 'Which is closest to 1?',
      choices: ['0.9', '1.2', '0.85', '1.05'],
      correctIndex: 3,
    ),
  ];
}
