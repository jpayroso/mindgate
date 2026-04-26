import 'package:equatable/equatable.dart';

/// Static metadata for an achievable badge. Unlock status lives on
/// [UserStats.badgeIds].
class BadgeInfo extends Equatable {
  const BadgeInfo({
    required this.id,
    required this.title,
    required this.description,
    required this.iconCode,
  });

  final String id;
  final String title;
  final String description;

  /// Icon codepoint from `Icons.*` so we can render without shipping images.
  final int iconCode;

  @override
  List<Object?> get props => [id];
}

/// Curated starter badge set. Extend freely.
class BadgeCatalog {
  const BadgeCatalog._();

  static const List<BadgeInfo> all = [
    BadgeInfo(
      id: 'first_unlock',
      title: 'First Gate',
      description: 'Complete your first challenge.',
      iconCode: 0xe88a, // Icons.flag
    ),
    BadgeInfo(
      id: 'streak_3',
      title: 'Three in a Row',
      description: 'Hit a 3-day streak.',
      iconCode: 0xe5d0, // Icons.local_fire_department
    ),
    BadgeInfo(
      id: 'streak_7',
      title: 'Week Warrior',
      description: 'Hit a 7-day streak.',
      iconCode: 0xe3c9, // Icons.emoji_events
    ),
    BadgeInfo(
      id: 'math_master',
      title: 'Math Master',
      description: 'Solve 25 quick-math teasers.',
      iconCode: 0xe04c, // Icons.calculate
    ),
    BadgeInfo(
      id: 'pattern_prodigy',
      title: 'Pattern Prodigy',
      description: 'Solve 25 pattern teasers.',
      iconCode: 0xe0c3, // Icons.insights
    ),
    BadgeInfo(
      id: 'riddle_sage',
      title: 'Riddle Sage',
      description: 'Solve 25 logic riddles.',
      iconCode: 0xe0f0, // Icons.psychology
    ),
  ];

  static BadgeInfo? byId(String id) {
    for (final b in all) {
      if (b.id == id) return b;
    }
    return null;
  }
}
