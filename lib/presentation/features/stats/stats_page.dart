import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_ext.dart';
import '../../../domain/entities/badge.dart';
import '../../../domain/entities/brain_teaser.dart';
import '../../../domain/entities/challenge_session.dart';
import '../../../domain/entities/unlock_record.dart';
import '../../../domain/entities/user_stats.dart';
import '../../widgets/animated_counter.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pill_tag.dart';
import '../../widgets/section_title.dart';

final _statsStreamProvider = StreamProvider.autoDispose((ref) {
  return ref.watch(statsRepositoryProvider).watchStats();
});

final _unlocksStreamProvider =
    StreamProvider.autoDispose<List<UnlockRecord>>((ref) {
  return ref.watch(statsRepositoryProvider).watchRecentUnlocks(limit: 60);
});

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(_statsStreamProvider);
    final unlocksAsync = ref.watch(_unlocksStreamProvider);

    final stats = statsAsync.valueOrNull ??
        const UserStats(uid: 'local-pending');
    final unlocks = unlocksAsync.valueOrNull ?? const <UnlockRecord>[];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: AppColors.textPrimary, size: 20),
                  onPressed: () => context.pop(),
                ),
                title: const Text(
                  'Your progress',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                centerTitle: false,
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate.fixed([
                    _HeroRow(stats: stats)
                        .animate()
                        .fadeIn(duration: 260.ms)
                        .slideY(begin: 0.08, end: 0),
                    const SizedBox(height: 16),
                    _TimeSavedCard(stats: stats)
                        .animate()
                        .fadeIn(delay: 60.ms, duration: 260.ms)
                        .slideY(begin: 0.08, end: 0),
                    const SizedBox(height: 16),
                    const SectionTitle(label: 'Last 14 days'),
                    const SizedBox(height: 8),
                    _StreakCalendar(unlocks: unlocks)
                        .animate()
                        .fadeIn(delay: 120.ms, duration: 260.ms),
                    const SizedBox(height: 20),
                    const SectionTitle(label: 'Teaser breakdown'),
                    const SizedBox(height: 8),
                    _TeaserBreakdown(unlocks: unlocks),
                    const SizedBox(height: 20),
                    const SectionTitle(label: 'Recent unlocks'),
                    const SizedBox(height: 8),
                    _RecentUnlocks(unlocks: unlocks),
                    const SizedBox(height: 20),
                    const SectionTitle(label: 'Badges'),
                    const SizedBox(height: 8),
                    _BadgeGrid(stats: stats),
                    const SizedBox(height: 24),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------- hero row ----------

class _HeroRow extends StatelessWidget {
  const _HeroRow({required this.stats});
  final UserStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _StreakHero(stats: stats)),
        const SizedBox(width: 12),
        Expanded(child: _LevelHero(stats: stats)),
      ],
    );
  }
}

class _StreakHero extends StatelessWidget {
  const _StreakHero({required this.stats});
  final UserStats stats;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      gradient: LinearGradient(
        colors: [
          AppColors.secondary.withValues(alpha: 0.32),
          AppColors.surfaceElevated,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: AppColors.secondary.withValues(alpha: 0.45),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: AppColors.violetGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.textPrimary,
                  size: 20,
                ),
              ),
              const Spacer(),
              PillTag(
                label: '${stats.longestStreak} best',
                dense: true,
                color: AppColors.secondary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'STREAK',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedCounter(
                value: stats.currentStreak,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 4),
              const Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: Text(
                  'd',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LevelHero extends StatelessWidget {
  const _LevelHero({required this.stats});
  final UserStats stats;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      gradient: LinearGradient(
        colors: [
          AppColors.primary.withValues(alpha: 0.22),
          AppColors.surfaceElevated,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: AppColors.primary.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: AppColors.mintGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.textInverse,
                  size: 20,
                ),
              ),
              const Spacer(),
              PillTag(
                label: '${stats.xp} XP',
                dense: true,
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'LEVEL',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          AnimatedCounter(
            value: stats.level,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 6,
              value: stats.levelProgress,
              backgroundColor: AppColors.surfaceMuted,
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${stats.xpToNextLevel} XP to next',
            style: const TextStyle(
              color: AppColors.textTertiary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- time saved ring ----------

class _TimeSavedCard extends StatelessWidget {
  const _TimeSavedCard({required this.stats});
  final UserStats stats;

  static const int _weeklyGoal = 120; // minutes/week goal

  @override
  Widget build(BuildContext context) {
    final pct = (stats.estimatedMinutesSaved % _weeklyGoal) / _weeklyGoal;
    return GlassCard(
      child: Row(
        children: [
          SizedBox(
            width: 96,
            height: 96,
            child: _ProgressRing(
              progress: pct.clamp(0.0, 1.0),
              strokeWidth: 10,
              gradient: AppColors.primaryGradient,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedCounter(
                    value: stats.estimatedMinutesSaved,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.0,
                    ),
                  ),
                  const Text(
                    'min',
                    style: TextStyle(
                      color: AppColors.textTertiary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Time saved',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Estimated minutes you would have spent scrolling instead of focusing.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _StatInline(
                      value: stats.totalUnlocks,
                      label: 'unlocks',
                      color: AppColors.tertiary,
                    ),
                    const SizedBox(width: 18),
                    _StatInline(
                      value: stats.totalChallengesCompleted,
                      label: 'solved',
                      color: AppColors.success,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatInline extends StatelessWidget {
  const _StatInline({
    required this.value,
    required this.label,
    required this.color,
  });
  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$value ',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({
    required this.progress,
    required this.child,
    this.strokeWidth = 8,
    this.gradient,
  });

  final double progress;
  final Widget child;
  final double strokeWidth;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress),
      duration: const Duration(milliseconds: 720),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return CustomPaint(
          painter: _RingPainter(
            progress: value,
            strokeWidth: strokeWidth,
            gradient: gradient ?? AppColors.primaryGradient,
            track: AppColors.surfaceMuted,
          ),
          child: Center(child: child),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.gradient,
    required this.track,
  });

  final double progress;
  final double strokeWidth;
  final Gradient gradient;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = math.min(size.width, size.height) / 2 - strokeWidth / 2;

    final trackPaint = Paint()
      ..color = track
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final progressPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const startAngle = -math.pi / 2;
    final sweep = progress.clamp(0.0, 1.0) * 2 * math.pi;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweep,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.track != track;
  }
}

// ---------- streak calendar ----------

class _StreakCalendar extends StatelessWidget {
  const _StreakCalendar({required this.unlocks});
  final List<UnlockRecord> unlocks;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().dateOnly;
    final days = List<DateTime>.generate(
      14,
      (i) => today.subtract(Duration(days: 13 - i)),
    );

    final successByDay = <DateTime, int>{};
    for (final u in unlocks) {
      if (u.outcome != ChallengeOutcome.correct) continue;
      final d = u.createdAt.dateOnly;
      successByDay[d] = (successByDay[d] ?? 0) + 1;
    }
    final maxCount = successByDay.values.fold<int>(0, math.max);

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${days.first.shortLabel} — ${days.last.shortLabel}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendDot(color: AppColors.divider),
                  const SizedBox(width: 10),
                  _LegendDot(
                    color: AppColors.primary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 10),
                  _LegendDot(color: AppColors.primary),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const columns = 7;
              const spacing = 6.0;
              final totalSpacing = spacing * (columns - 1);
              final tile = (constraints.maxWidth - totalSpacing) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final d in days)
                    SizedBox(
                      width: tile,
                      child: _DayCell(
                        date: d,
                        count: successByDay[d] ?? 0,
                        maxCount: maxCount,
                        isToday: d.isSameDay(today),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.count,
    required this.maxCount,
    required this.isToday,
  });
  final DateTime date;
  final int count;
  final int maxCount;
  final bool isToday;

  Color _fill() {
    if (count == 0) return AppColors.surfaceMuted;
    if (maxCount <= 0) return AppColors.primary;
    final intensity = (count / maxCount).clamp(0.2, 1.0);
    return Color.lerp(
      AppColors.primary.withValues(alpha: 0.25),
      AppColors.primary,
      intensity,
    )!;
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: _fill(),
          borderRadius: BorderRadius.circular(10),
          border: isToday
              ? Border.all(color: AppColors.textPrimary, width: 1.2)
              : Border.all(color: Colors.transparent),
        ),
        child: Center(
          child: Text(
            '${date.day}',
            style: TextStyle(
              color: count > 0
                  ? AppColors.textInverse
                  : AppColors.textTertiary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------- teaser breakdown ----------

class _TeaserBreakdown extends StatelessWidget {
  const _TeaserBreakdown({required this.unlocks});
  final List<UnlockRecord> unlocks;

  @override
  Widget build(BuildContext context) {
    final byType = <TeaserType, int>{
      for (final t in TeaserType.values) t: 0,
    };
    for (final u in unlocks) {
      if (u.outcome != ChallengeOutcome.correct) continue;
      byType[u.teaserType] = (byType[u.teaserType] ?? 0) + 1;
    }
    final total = byType.values.fold<int>(0, (a, b) => a + b);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          for (final entry in byType.entries) ...[
            _BreakdownRow(
              type: entry.key,
              count: entry.value,
              total: total,
            ),
            if (entry.key != byType.keys.last) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.type,
    required this.count,
    required this.total,
  });

  final TeaserType type;
  final int count;
  final int total;

  Color get _color {
    switch (type) {
      case TeaserType.math:
        return AppColors.tertiary;
      case TeaserType.pattern:
        return AppColors.primary;
      case TeaserType.riddle:
        return AppColors.secondary;
    }
  }

  IconData get _icon {
    switch (type) {
      case TeaserType.math:
        return Icons.calculate_outlined;
      case TeaserType.pattern:
        return Icons.insights_rounded;
      case TeaserType.riddle:
        return Icons.psychology_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : (count / total).clamp(0.0, 1.0);
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(_icon, size: 18, color: _color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    type.label,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$count',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: pct),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return LinearProgressIndicator(
                      minHeight: 6,
                      value: value,
                      backgroundColor: AppColors.surfaceMuted,
                      valueColor: AlwaysStoppedAnimation(_color),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------- recent unlocks ----------

class _RecentUnlocks extends StatelessWidget {
  const _RecentUnlocks({required this.unlocks});
  final List<UnlockRecord> unlocks;

  @override
  Widget build(BuildContext context) {
    if (unlocks.isEmpty) {
      return GlassCard(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.hourglass_empty_rounded,
                color: AppColors.textTertiary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'No unlock history yet. Start a practice run to log your first challenge.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final top = unlocks.take(8).toList();
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (int i = 0; i < top.length; i++) ...[
            _UnlockRow(record: top[i]),
            if (i != top.length - 1)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.divider,
                indent: 16,
                endIndent: 16,
              ),
          ],
        ],
      ),
    );
  }
}

class _UnlockRow extends StatelessWidget {
  const _UnlockRow({required this.record});
  final UnlockRecord record;

  Color get _tint {
    switch (record.outcome) {
      case ChallengeOutcome.correct:
        return AppColors.success;
      case ChallengeOutcome.incorrect:
      case ChallengeOutcome.timedOut:
        return AppColors.error;
      case ChallengeOutcome.skipped:
        return AppColors.warning;
      case ChallengeOutcome.pending:
        return AppColors.textSecondary;
    }
  }

  IconData get _icon {
    switch (record.outcome) {
      case ChallengeOutcome.correct:
        return Icons.check_rounded;
      case ChallengeOutcome.incorrect:
        return Icons.close_rounded;
      case ChallengeOutcome.timedOut:
        return Icons.timer_off_rounded;
      case ChallengeOutcome.skipped:
        return Icons.fast_forward_rounded;
      case ChallengeOutcome.pending:
        return Icons.hourglass_top_rounded;
    }
  }

  String get _outcomeLabel {
    switch (record.outcome) {
      case ChallengeOutcome.correct:
        return record.usedToken ? 'Used token' : 'Solved';
      case ChallengeOutcome.incorrect:
        return 'Wrong';
      case ChallengeOutcome.timedOut:
        return 'Timed out';
      case ChallengeOutcome.skipped:
        return 'Skipped';
      case ChallengeOutcome.pending:
        return 'In progress';
    }
  }

  @override
  Widget build(BuildContext context) {
    final seconds = (record.timeToSolveMs / 1000).toStringAsFixed(1);
    final pkg = record.package.isEmpty ? 'Practice' : record.package;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _tint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_icon, color: _tint, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pkg,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${record.teaserType.label} · ${seconds}s · $_outcomeLabel',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            record.xpEarned >= 0 ? '+${record.xpEarned} XP' : '${record.xpEarned} XP',
            style: TextStyle(
              color: record.xpEarned >= 0
                  ? AppColors.primary
                  : AppColors.error,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- badges ----------

class _BadgeGrid extends StatelessWidget {
  const _BadgeGrid({required this.stats});
  final UserStats stats;

  @override
  Widget build(BuildContext context) {
    final earned = stats.badgeIds.toSet();
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.92,
      children: [
        for (final badge in BadgeCatalog.all)
          _BadgeTile(
            badge: badge,
            unlocked: earned.contains(badge.id),
          ),
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.unlocked});
  final BadgeInfo badge;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final tint = unlocked ? AppColors.primary : AppColors.textTertiary;
    return GlassCard(
      padding: const EdgeInsets.all(12),
      borderColor: unlocked
          ? AppColors.primary.withValues(alpha: 0.4)
          : AppColors.divider,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: unlocked
                  ? AppColors.mintGradient
                  : LinearGradient(
                      colors: [
                        AppColors.surfaceMuted,
                        AppColors.surface,
                      ],
                    ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              IconData(badge.iconCode, fontFamily: 'MaterialIcons'),
              color: unlocked ? AppColors.textInverse : tint,
              size: 22,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            badge.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color:
                  unlocked ? AppColors.textPrimary : AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            badge.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textTertiary,
              fontSize: 9,
              height: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
