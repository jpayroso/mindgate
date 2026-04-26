import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class CountdownRing extends StatelessWidget {
  const CountdownRing({
    super.key,
    required this.progress,
    required this.secondsRemaining,
    this.size = 120,
  });

  /// 1.0 = full, 0.0 = empty.
  final double progress;
  final int secondsRemaining;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = secondsRemaining <= 3
        ? AppColors.error
        : secondsRemaining <= 5
            ? AppColors.warning
            : AppColors.primary;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              strokeWidth: 8,
              value: 1,
              valueColor: AlwaysStoppedAnimation(
                AppColors.surfaceMuted,
              ),
            ),
          ),
          SizedBox(
            width: size,
            height: size,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: progress, end: progress),
              duration: const Duration(milliseconds: 180),
              builder: (context, value, _) => CircularProgressIndicator(
                strokeWidth: 8,
                value: value,
                valueColor: AlwaysStoppedAnimation(color),
                strokeCap: StrokeCap.round,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$secondsRemaining',
                style: TextStyle(
                  fontSize: size * 0.35,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'seconds',
                style: TextStyle(
                  fontSize: size * 0.085,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
