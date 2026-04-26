extension DurationFormatExt on Duration {
  /// e.g. "1h 12m", "42m", "58s".
  String get compactLabel {
    if (inHours >= 1) {
      final m = inMinutes % 60;
      return m == 0 ? '${inHours}h' : '${inHours}h ${m}m';
    }
    if (inMinutes >= 1) return '${inMinutes}m';
    return '${inSeconds}s';
  }

  /// "M:SS" for countdown displays.
  String get mmss {
    final m = inMinutes.toString().padLeft(1, '0');
    final s = (inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
