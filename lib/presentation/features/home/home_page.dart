import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/blocked_app.dart';
import '../../../domain/entities/user_stats.dart';
import '../../widgets/animated_counter.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pill_tag.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_title.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(_userStatsStreamProvider);
    final stats =
        statsAsync.valueOrNull ?? const UserStats(uid: 'local-pending');

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                sliver: SliverToBoxAdapter(
                  child: _HomeHeader(stats: stats),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                sliver: SliverToBoxAdapter(child: const _ProtectionBanner()),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                sliver: SliverToBoxAdapter(child: _StreakCard(stats: stats)),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                sliver: SliverToBoxAdapter(
                  child: _LevelProgressCard(stats: stats),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                sliver: SliverToBoxAdapter(
                  child: SectionTitle(label: 'Quick stats'),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                sliver: SliverToBoxAdapter(child: _StatsGrid(stats: stats)),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      PrimaryButton(
                        label: 'Start a practice run',
                        leadingIcon: Icons.play_arrow_rounded,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          context.push(AppRoutes.challenge);
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _GhostAction(
                              icon: Icons.apps_rounded,
                              label: 'Apps',
                              onTap: () =>
                                  context.push(AppRoutes.appSelection),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _GhostAction(
                              icon: Icons.insights_rounded,
                              label: 'Stats',
                              onTap: () => context.push(AppRoutes.stats),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _GhostAction(
                              icon: Icons.tune_rounded,
                              label: 'Settings',
                              onTap: () => context.push(AppRoutes.settings),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final _userStatsStreamProvider = StreamProvider.autoDispose((ref) {
  return ref.watch(statsRepositoryProvider).watchStats();
});

class _HomeHeader extends ConsumerWidget {
  const _HomeHeader({required this.stats});
  final UserStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final greeting = user?.displayName != null && user!.displayName!.isNotEmpty
        ? 'Hey, ${user.displayName!.split(' ').first}'
        : 'Welcome back';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Stay in control.',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        PillTag(
          icon: Icons.bolt_rounded,
          label: '${stats.unlockTokens} tokens',
          color: AppColors.warning,
        ),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.stats});
  final UserStats stats;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      gradient: LinearGradient(
        colors: [
          AppColors.secondary.withValues(alpha: 0.25),
          AppColors.surfaceElevated,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: AppColors.secondary.withValues(alpha: 0.4),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: AppColors.violetGradient,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: AppColors.textPrimary,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Current streak',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AnimatedCounter(
                      value: stats.currentStreak,
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: Text(
                        'days',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Longest: ${stats.longestStreak} days',
                  style: const TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0);
  }
}

class _LevelProgressCard extends StatelessWidget {
  const _LevelProgressCard({required this.stats});
  final UserStats stats;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: AppColors.mintGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.textInverse,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Level ${stats.level}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${stats.xp} XP · ${stats.xpToNextLevel} to next',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: stats.levelProgress,
              backgroundColor: AppColors.surfaceMuted,
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});
  final UserStats stats;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _StatTile(
          icon: Icons.lock_open_rounded,
          label: 'Unlocks',
          value: stats.totalUnlocks,
          tint: AppColors.primary,
        ),
        _StatTile(
          icon: Icons.check_circle_outline_rounded,
          label: 'Challenges solved',
          value: stats.totalChallengesCompleted,
          tint: AppColors.success,
        ),
        _StatTile(
          icon: Icons.timer_outlined,
          label: 'Minutes saved',
          value: stats.estimatedMinutesSaved,
          tint: AppColors.tertiary,
        ),
        _StatTile(
          icon: Icons.shield_outlined,
          label: 'Badges',
          value: stats.badgeIds.length,
          tint: AppColors.warning,
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
  });
  final IconData icon;
  final String label;
  final int value;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: tint, size: 18),
          ),
          AnimatedCounter(
            value: value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _GhostAction extends StatelessWidget {
  const _GhostAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: AppColors.textPrimary),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Single-line status card that answers "is MindGate actually protecting me
/// right now?" at a glance. Shows three variants:
///
/// * Active (green) — real blocker running + at least one gated app.
/// * Needs setup (amber) — real blocker available but no apps selected, or
///   permissions missing.
/// * Practice (neutral) — platform is in simulated mode.
class _ProtectionBanner extends ConsumerWidget {
  const _ProtectionBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capsAsync = ref.watch(platformCapabilitiesProvider);
    final blockedAsync = ref.watch(_blockedAppsStreamProvider);
    final caps = capsAsync.valueOrNull ??
        PlatformCapabilities.simulatedFallback();
    final blockedCount = (blockedAsync.valueOrNull ?? const <BlockedApp>[])
        .where((a) => a.isBlocked)
        .length;

    final _BannerSpec spec = _resolveSpec(caps.mode, blockedCount);

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      borderColor: spec.tint.withValues(alpha: 0.35),
      onTap: () => context.push(
        spec.cta == _BannerCta.selectApps
            ? AppRoutes.appSelection
            : AppRoutes.permissions,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: spec.tint.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(spec.icon, color: spec.tint, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spec.title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  spec.subtitle,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textTertiary,
            size: 20,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 260.ms).slideY(begin: 0.06, end: 0);
  }

  _BannerSpec _resolveSpec(BlockingMode mode, int blockedCount) {
    return switch (mode) {
      BlockingMode.accessibility => blockedCount > 0
          ? const _BannerSpec(
              icon: Icons.shield_rounded,
              tint: AppColors.success,
              title: 'Guard active',
              subtitle: 'Real-time blocker is running on your gated apps.',
              cta: _BannerCta.selectApps,
            )
          : const _BannerSpec(
              icon: Icons.apps_rounded,
              tint: AppColors.warning,
              title: 'Pick at least one app',
              subtitle:
                  'Tap to choose the apps you want MindGate to guard for you.',
              cta: _BannerCta.selectApps,
            ),
      BlockingMode.screenTime => blockedCount > 0
          ? const _BannerSpec(
              icon: Icons.phone_iphone_rounded,
              tint: AppColors.success,
              title: 'Screen Time guard on',
              subtitle:
                  'Gated apps pause until you solve a teaser, via Apple Screen Time.',
              cta: _BannerCta.selectApps,
            )
          : const _BannerSpec(
              icon: Icons.phone_iphone_rounded,
              tint: AppColors.warning,
              title: 'Enable Screen Time',
              subtitle:
                  'Grant access so MindGate can pause your gated apps on iOS.',
              cta: _BannerCta.permissions,
            ),
      BlockingMode.simulated => const _BannerSpec(
          icon: Icons.science_outlined,
          tint: AppColors.textSecondary,
          title: 'Practice mode',
          subtitle:
              'Teasers, streaks, and XP work — real app blocking isn\'t available on this device.',
          cta: _BannerCta.selectApps,
        ),
    };
  }
}

enum _BannerCta { selectApps, permissions }

class _BannerSpec {
  const _BannerSpec({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.cta,
  });
  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final _BannerCta cta;
}

final _blockedAppsStreamProvider =
    StreamProvider.autoDispose<List<BlockedApp>>((ref) {
  return ref.watch(blockerRepositoryProvider).watchBlockedApps();
});
