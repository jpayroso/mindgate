import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/brain_teaser.dart';
import '../../../domain/entities/challenge_session.dart';
import '../../../domain/entities/difficulty.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pill_tag.dart';
import '../../widgets/primary_button.dart';
import 'challenge_controller.dart';
import 'widgets/choice_grid.dart';
import 'widgets/countdown_ring.dart';
import 'widgets/teaser_feedback.dart';

class ChallengePage extends ConsumerWidget {
  const ChallengePage({super.key, this.blockedPackage});
  final String? blockedPackage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = challengeControllerProvider(blockedPackage);
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: switch (state.phase) {
                ChallengePhase.loading =>
                  const Center(child: CircularProgressIndicator()),
                ChallengePhase.inProgress => _InProgressView(
                    key: const ValueKey('progress'),
                    state: state,
                    onSelect: notifier.selectAnswer,
                    onUseToken: notifier.useTokenAndUnlock,
                    onSkipPenalty: () => _confirmSkip(context, notifier),
                    blockedPackage: blockedPackage,
                  ),
                ChallengePhase.resolved => _ResolvedView(
                    key: const ValueKey('resolved'),
                    state: state,
                    onRetry: notifier.retry,
                    onDone: () => _closeOrHome(context),
                  ),
              },
            ),
          ),
        ),
      ),
    );
  }

  void _confirmSkip(BuildContext context, ChallengeController notifier) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: AppColors.warning,
              size: 44,
            ),
            const SizedBox(height: 12),
            const Text(
              'Skip with penalty?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'You\'ll still unlock the app, but your streak resets to 0 and you lose 10 XP.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Skip anyway',
              gradient: const LinearGradient(
                colors: [AppColors.warning, AppColors.error],
              ),
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep trying'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await notifier.skipWithPenalty();
    }
  }

  void _closeOrHome(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }
}

class _InProgressView extends StatelessWidget {
  const _InProgressView({
    super.key,
    required this.state,
    required this.onSelect,
    required this.onUseToken,
    required this.onSkipPenalty,
    required this.blockedPackage,
  });

  final ChallengeState state;
  final ValueChanged<int> onSelect;
  final VoidCallback onUseToken;
  final VoidCallback onSkipPenalty;
  final String? blockedPackage;

  @override
  Widget build(BuildContext context) {
    final teaser = state.session!.teaser;
    final progress =
        state.remaining.inMilliseconds / teaser.timeLimit.inMilliseconds;
    final seconds = state.remaining.inSeconds;
    final tokens = state.tokensRemaining;

    return Column(
      children: [
        const SizedBox(height: 4),
        Row(
          children: [
            _BackButton(),
            const Spacer(),
            PillTag(
              label: teaser.type.label,
              icon: _iconFor(teaser.type),
            ),
            if (blockedPackage != null) ...[
              const SizedBox(width: 8),
              const PillTag(
                label: 'Unlocking',
                icon: Icons.lock_open_rounded,
                color: AppColors.warning,
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        CountdownRing(
          progress: progress.clamp(0, 1).toDouble(),
          secondsRemaining: seconds.clamp(0, 99),
        ),
        const SizedBox(height: 18),
        GlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    teaser.type.tagline,
                    style: const TextStyle(
                      color: AppColors.textTertiary,
                      fontSize: 11,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  _DifficultyBadge(
                    difficulty:
                        state.effectiveDifficulty ?? Difficulty.easy,
                    autoTuned: state.wasAutoTuned,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                teaser.prompt,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 250.ms),
        const SizedBox(height: 16),
        ChoiceGrid(
          choices: teaser.choices,
          selected: state.selectedIndex,
          onSelect: onSelect,
        ),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: state.canUseToken ? onUseToken : null,
                icon: const Icon(Icons.bolt_rounded,
                    color: AppColors.warning),
                label: Text(
                  tokens > 0 ? 'Use token ($tokens)' : 'No tokens',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onSkipPenalty,
                icon: const Icon(Icons.fast_forward_rounded),
                label: const Text('Skip'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  IconData _iconFor(TeaserType type) => switch (type) {
        TeaserType.pattern => Icons.insights_rounded,
        TeaserType.math => Icons.calculate_rounded,
        TeaserType.riddle => Icons.psychology_rounded,
      };
}

class _DifficultyBadge extends StatelessWidget {
  const _DifficultyBadge({
    required this.difficulty,
    required this.autoTuned,
  });
  final Difficulty difficulty;
  final bool autoTuned;

  @override
  Widget build(BuildContext context) {
    final color = switch (difficulty) {
      Difficulty.easy => AppColors.success,
      Difficulty.medium => AppColors.primary,
      Difficulty.hard => AppColors.warning,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (autoTuned)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Icon(Icons.auto_awesome_rounded, size: 11, color: color),
            ),
          Text(
            difficulty.label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.close_rounded, color: AppColors.textPrimary),
      onPressed: () {
        HapticFeedback.selectionClick();
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.home);
        }
      },
    );
  }
}

class _ResolvedView extends StatelessWidget {
  const _ResolvedView({
    super.key,
    required this.state,
    required this.onRetry,
    required this.onDone,
  });

  final ChallengeState state;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final outcome = state.session!.outcome;
    final stats = state.justUpdatedStats;
    final teaser = state.session!.teaser;
    final effectiveDifficulty = state.effectiveDifficulty ?? Difficulty.easy;

    final (title, subtitle, canDone) = switch (outcome) {
      ChallengeOutcome.correct => (
          state.usedToken ? 'Token accepted' : 'Nice one!',
          state.usedToken
              ? 'You spent a token. Enjoy your 60-second window.'
              : stats != null
                  ? '+${_xpGain(effectiveDifficulty)} XP · streak ${stats.currentStreak} days'
                  : 'Enjoy your 60-second window.',
          true,
        ),
      ChallengeOutcome.skipped => (
          'Skipped.',
          'Streak reset. You have 60 seconds in the app.',
          true,
        ),
      ChallengeOutcome.timedOut => (
          'Time\'s up.',
          'The answer was "${teaser.correctAnswer}". Try again.',
          false,
        ),
      ChallengeOutcome.incorrect => (
          'Not quite.',
          'The answer was "${teaser.correctAnswer}". Try again.',
          false,
        ),
      ChallengeOutcome.pending => ('', '', false),
    };

    final showReveal = outcome == ChallengeOutcome.incorrect ||
        outcome == ChallengeOutcome.timedOut;

    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 32),
            TeaserFeedback(
              outcome: outcome,
              title: title,
              subtitle: subtitle,
            ),
            if (showReveal) ...[
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ChoiceGrid(
                  choices: teaser.choices,
                  selected: state.session?.selectedIndex,
                  correctIndex: teaser.correctIndex,
                  onSelect: (_) {},
                  disabled: true,
                ),
              ),
              if (teaser.explanation != null) ...[
                const SizedBox(height: 16),
                Text(
                  teaser.explanation!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 32),
            if (canDone)
              PrimaryButton(
                label: 'Done',
                leadingIcon: Icons.check_rounded,
                onPressed: onDone,
              )
            else ...[
              PrimaryButton(
                label: 'Try a new teaser',
                leadingIcon: Icons.refresh_rounded,
                onPressed: onRetry,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: onDone,
                child: const Text('Back home'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  int _xpGain(Difficulty difficulty) =>
      (AppConstants.xpPerChallenge * difficulty.xpMultiplier).round();
}
