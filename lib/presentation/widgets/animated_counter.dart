import 'package:flutter/material.dart';

/// Smoothly tweens between integer values — used for stat big-numbers.
class AnimatedCounter extends StatelessWidget {
  const AnimatedCounter({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 520),
    this.suffix,
  });

  final int value;
  final TextStyle? style;
  final Duration duration;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, current, _) {
        final text = '${current.round()}${suffix ?? ''}';
        return Text(text, style: style);
      },
    );
  }
}
