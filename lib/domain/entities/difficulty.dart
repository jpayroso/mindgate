enum Difficulty {
  easy(label: 'Easy', timeLimitSeconds: 10, xpMultiplier: 1.0),
  medium(label: 'Medium', timeLimitSeconds: 8, xpMultiplier: 1.5),
  hard(label: 'Hard', timeLimitSeconds: 6, xpMultiplier: 2.2);

  const Difficulty({
    required this.label,
    required this.timeLimitSeconds,
    required this.xpMultiplier,
  });

  final String label;
  final int timeLimitSeconds;
  final double xpMultiplier;

  Duration get timeLimit => Duration(seconds: timeLimitSeconds);

  static Difficulty fromName(String? name) {
    return Difficulty.values.firstWhere(
      (d) => d.name == name,
      orElse: () => Difficulty.easy,
    );
  }
}
