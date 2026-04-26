import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/difficulty.dart';
import '../../../domain/entities/user_profile.dart';
import '../../../domain/entities/user_stats.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pill_tag.dart';
import '../../widgets/section_title.dart';

final _statsProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(statsRepositoryProvider).watchStats(),
);

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final difficulty = ref.watch(difficultyControllerProvider);
    final statsAsync = ref.watch(_statsProvider);
    final stats =
        statsAsync.valueOrNull ?? const UserStats(uid: 'local-pending');
    final user = ref.watch(authStateProvider).valueOrNull;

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
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: AppColors.textPrimary,
                    size: 20,
                  ),
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go(AppRoutes.home),
                ),
                title: const Text(
                  'Settings',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                centerTitle: false,
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                sliver: SliverList(
                  delegate: SliverChildListDelegate.fixed([
                    _AccountCard(user: user)
                        .animate()
                        .fadeIn(duration: 260.ms)
                        .slideY(begin: 0.1, end: 0),
                    const SizedBox(height: 20),
                    const SectionTitle(label: 'Difficulty'),
                    const SizedBox(height: 8),
                    _DifficultyPicker(current: difficulty),
                    const SizedBox(height: 10),
                    const _AdaptiveDifficultyToggle(),
                    const SizedBox(height: 20),
                    const SectionTitle(label: 'Tokens'),
                    const SizedBox(height: 8),
                    _TokensCard(stats: stats),
                    const SizedBox(height: 20),
                    const SectionTitle(label: 'System'),
                    const SizedBox(height: 8),
                    const _SystemCard(),
                    const SizedBox(height: 20),
                    const SectionTitle(label: 'About'),
                    const SizedBox(height: 8),
                    const _AboutCard(),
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

// ---------- account ----------

class _AccountCard extends ConsumerWidget {
  const _AccountCard({required this.user});
  final UserProfile? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGoogle = user?.isAnonymous == false;
    final displayName = user?.displayName ?? 'Guest';
    final email = user?.email ?? 'signed in anonymously';

    return GlassCard(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.textInverse,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PillTag(
                label: isGoogle ? 'Google' : 'Anonymous',
                color: isGoogle ? AppColors.primary : AppColors.secondary,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isGoogle
                  ? null
                  : () async {
                      HapticFeedback.selectionClick();
                      final messenger = ScaffoldMessenger.of(context);
                      final repo = ref.read(authRepositoryProvider);
                      final result = await repo.signInWithGoogle();
                      if (result.isOk) {
                        messenger.showSnackBar(const SnackBar(
                          content: Text('Signed in with Google.'),
                        ));
                      } else {
                        messenger.showSnackBar(SnackBar(
                          content: Text(
                            'Google sign-in unavailable: ${result.failureOrNull?.message ?? 'unknown error'}',
                          ),
                        ));
                      }
                    },
              icon: const Icon(Icons.login_rounded, size: 18),
              label: Text(
                isGoogle ? 'Google account linked' : 'Upgrade to Google',
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                side: BorderSide(color: AppColors.divider),
                foregroundColor: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- difficulty ----------

class _DifficultyPicker extends ConsumerWidget {
  const _DifficultyPicker({required this.current});
  final Difficulty current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        for (final d in Difficulty.values) ...[
          Expanded(
            child: _DifficultyTile(
              difficulty: d,
              selected: d == current,
              onTap: () {
                HapticFeedback.selectionClick();
                ref.read(difficultyControllerProvider.notifier).set(d);
              },
            ),
          ),
          if (d != Difficulty.values.last) const SizedBox(width: 10),
        ],
      ],
    );
  }
}

class _AdaptiveDifficultyToggle extends ConsumerStatefulWidget {
  const _AdaptiveDifficultyToggle();

  @override
  ConsumerState<_AdaptiveDifficultyToggle> createState() =>
      _AdaptiveDifficultyToggleState();
}

class _AdaptiveDifficultyToggleState
    extends ConsumerState<_AdaptiveDifficultyToggle> {
  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsLocalProvider);
    final enabled = settings.adaptiveDifficulty;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Auto-tune difficulty',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Let MindGate nudge the challenge up or down based on your recent streak.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: enabled,
            onChanged: (v) async {
              HapticFeedback.selectionClick();
              await settings.setAdaptiveDifficulty(v);
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
    );
  }
}

class _DifficultyTile extends StatelessWidget {
  const _DifficultyTile({
    required this.difficulty,
    required this.selected,
    required this.onTap,
  });

  final Difficulty difficulty;
  final bool selected;
  final VoidCallback onTap;

  Color get _tint {
    switch (difficulty) {
      case Difficulty.easy:
        return AppColors.success;
      case Difficulty.medium:
        return AppColors.warning;
      case Difficulty.hard:
        return AppColors.error;
    }
  }

  IconData get _icon {
    switch (difficulty) {
      case Difficulty.easy:
        return Icons.sentiment_satisfied_rounded;
      case Difficulty.medium:
        return Icons.local_fire_department_rounded;
      case Difficulty.hard:
        return Icons.whatshot_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      borderColor: selected
          ? _tint.withValues(alpha: 0.5)
          : AppColors.divider,
      gradient: selected
          ? LinearGradient(
              colors: [
                _tint.withValues(alpha: 0.22),
                AppColors.surface,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
          : null,
      child: Column(
        children: [
          Icon(_icon, size: 22, color: selected ? _tint : AppColors.textSecondary),
          const SizedBox(height: 8),
          Text(
            difficulty.label,
            style: TextStyle(
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${difficulty.timeLimitSeconds}s · ${difficulty.xpMultiplier}x XP',
            style: const TextStyle(
              color: AppColors.textTertiary,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- tokens ----------

class _TokensCard extends ConsumerWidget {
  const _TokensCard({required this.stats});
  final UserStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.bolt_rounded,
              color: AppColors.warning,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${stats.unlockTokens} unlock tokens',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'You earn ${AppConstants.dailyTokenRefill} per day. Use them to skip a teaser without breaking your streak.',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'Claim daily tokens',
            onPressed: () async {
              HapticFeedback.selectionClick();
              final repo = ref.read(statsRepositoryProvider);
              final messenger = ScaffoldMessenger.of(context);
              final result = await repo.grantDailyTokens();
              messenger.showSnackBar(SnackBar(
                content: Text(
                  result.isOk ? 'Tokens refreshed.' : 'Already claimed today.',
                ),
              ));
            },
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

// ---------- system ----------

class _SystemCard extends ConsumerWidget {
  const _SystemCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _RowTile(
            icon: Icons.shield_outlined,
            label: 'Manage blocked apps',
            onTap: () => context.push(AppRoutes.appSelection),
          ),
          const _Divider(),
          _RowTile(
            icon: Icons.tune_rounded,
            label: 'Re-check permissions',
            onTap: () => context.push(AppRoutes.permissions),
          ),
          const _Divider(),
          _RowTile(
            icon: Icons.stop_circle_outlined,
            label: 'Stop blocker service',
            destructive: true,
            onTap: () async {
              HapticFeedback.selectionClick();
              final messenger = ScaffoldMessenger.of(context);
              final result =
                  await ref.read(blockerRepositoryProvider).stopService();
              messenger.showSnackBar(SnackBar(
                content: Text(
                  result.isOk
                      ? 'Blocker service stopped.'
                      : 'Could not stop service.',
                ),
              ));
            },
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MindGate',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Think before you scroll. Built with Flutter, Riverpod, Firebase, and a tiny bit of Kotlin.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              PillTag(
                label: 'v0.1.0',
                color: AppColors.textSecondary,
                dense: true,
              ),
              const SizedBox(width: 6),
              PillTag(
                label: 'MVP',
                color: AppColors.primary,
                dense: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? AppColors.error : AppColors.textPrimary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      color: AppColors.divider,
      indent: 16,
      endIndent: 16,
    );
  }
}
