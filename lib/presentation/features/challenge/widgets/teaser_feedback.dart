import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../domain/entities/challenge_session.dart';

class TeaserFeedback extends StatelessWidget {
  const TeaserFeedback({
    super.key,
    required this.outcome,
    required this.title,
    required this.subtitle,
  });

  final ChallengeOutcome outcome;
  final String title;
  final String subtitle;

  Color get _tint => switch (outcome) {
        ChallengeOutcome.correct => AppColors.success,
        ChallengeOutcome.skipped => AppColors.warning,
        _ => AppColors.error,
      };

  IconData get _icon => switch (outcome) {
        ChallengeOutcome.correct => Icons.check_rounded,
        ChallengeOutcome.skipped => Icons.fast_forward_rounded,
        ChallengeOutcome.timedOut => Icons.timer_off_rounded,
        _ => Icons.close_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: _tint.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(
              color: _tint.withValues(alpha: 0.6),
              width: 2,
            ),
          ),
          child: Icon(_icon, color: _tint, size: 48),
        ).animate().scale(
              begin: const Offset(0.6, 0.6),
              curve: Curves.easeOutBack,
              duration: 380.ms,
            ),
        const SizedBox(height: 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ).animate().fadeIn(delay: 120.ms, duration: 220.ms),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.5,
            ),
          ).animate().fadeIn(delay: 180.ms, duration: 220.ms),
        ),
      ],
    );
  }
}
