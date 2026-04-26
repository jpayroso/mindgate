import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/repositories/blocker_repository.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/primary_button.dart';

class PermissionsPage extends ConsumerStatefulWidget {
  const PermissionsPage({super.key});

  @override
  ConsumerState<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends ConsumerState<PermissionsPage>
    with WidgetsBindingObserver {
  BlockerPermissions _perms = BlockerPermissions.empty;
  bool _loading = true;
  bool _screenTimeAuthorized = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _poll = Timer.periodic(const Duration(seconds: 2), (_) => _refresh());
  }

  @override
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final repo = ref.read(blockerRepositoryProvider);
    final p = await repo.currentPermissions();
    final st = await ref.read(screenTimeChannelProvider).isAuthorized();
    if (!mounted) return;
    setState(() {
      _perms = p;
      _screenTimeAuthorized = st;
      _loading = false;
    });
  }

  Future<void> _continue(PlatformCapabilities caps) async {
    HapticFeedback.selectionClick();
    final repo = ref.read(blockerRepositoryProvider);
    ref.read(settingsLocalProvider).setPermissionsAcked(true);
    if (caps.mode == BlockingMode.accessibility && _perms.allGranted) {
      await repo.startService();
    }
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final capsAsync = ref.watch(platformCapabilitiesProvider);
    final caps = capsAsync.valueOrNull ??
        PlatformCapabilities.simulatedFallback();
    final repo = ref.read(blockerRepositoryProvider);
    final screenTime = ref.read(screenTimeChannelProvider);

    final ready = switch (caps.mode) {
      BlockingMode.accessibility => _perms.allGranted,
      BlockingMode.screenTime => _screenTimeAuthorized,
      BlockingMode.simulated => true,
    };

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColors.textPrimary,
                        size: 20,
                      ),
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.home),
                    ),
                    const Spacer(),
                    _ModeBadge(mode: caps.mode, ready: ready),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Power up the guard',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                )
                    .animate()
                    .fadeIn(duration: 300.ms)
                    .slideY(begin: 0.1, end: 0),
                const SizedBox(height: 6),
                Text(
                  _headerCopy(caps.mode),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                )
                    .animate()
                    .fadeIn(delay: 80.ms, duration: 300.ms)
                    .slideY(begin: 0.1, end: 0),
                const SizedBox(height: 20),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                          children: [
                            if (caps.mode == BlockingMode.accessibility) ...[
                              _PermissionTile(
                                index: 0,
                                icon: Icons.accessibility_new_rounded,
                                title: 'Accessibility service',
                                description:
                                    'Detects when a gated app opens. We never read screen contents.',
                                granted: _perms.accessibility,
                                actionLabel: 'Open settings',
                                onAction: () =>
                                    repo.openAccessibilitySettings(),
                              ),
                              _PermissionTile(
                                index: 1,
                                icon: Icons.layers_outlined,
                                title: 'Draw over other apps',
                                description:
                                    'So MindGate can replace the gated app with the challenge instantly.',
                                granted: _perms.overlay,
                                actionLabel: 'Grant overlay',
                                onAction: () =>
                                    repo.requestOverlayPermission(),
                              ),
                              _PermissionTile(
                                index: 2,
                                icon: Icons.query_stats_rounded,
                                title: 'Usage access',
                                description:
                                    'Gives us a reliable foreground-app signal across OEM quirks.',
                                granted: _perms.usageStats,
                                actionLabel: 'Grant usage access',
                                onAction: () =>
                                    repo.openUsageStatsSettings(),
                              ),
                              _PermissionTile(
                                index: 3,
                                icon: Icons.notifications_active_outlined,
                                title: 'Notifications',
                                description:
                                    'A silent persistent notification keeps the guard alive in the background.',
                                granted: _perms.notifications,
                                actionLabel: 'Allow notifications',
                                onAction: () async {
                                  await repo.requestNotificationsPermission();
                                  if (mounted) _refresh();
                                },
                              ),
                            ] else if (caps.mode ==
                                BlockingMode.screenTime) ...[
                              _PermissionTile(
                                index: 0,
                                icon: Icons.shield_outlined,
                                title: 'Screen Time access',
                                description:
                                    'MindGate will ask iOS to pause selected apps until you solve a teaser.',
                                granted: _screenTimeAuthorized,
                                actionLabel: 'Enable Screen Time',
                                onAction: () async {
                                  final ok = await screenTime
                                      .requestAuthorization();
                                  if (!ok) {
                                    _showScreenTimeHint();
                                  }
                                  if (mounted) _refresh();
                                },
                              ),
                              const _ScreenTimeFootnote(),
                            ] else ...[
                              const _SimulatedExplainer(),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: _ctaLabel(caps.mode, ready),
                  leadingIcon: Icons.arrow_forward_rounded,
                  onPressed: () => _continue(caps),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showScreenTimeHint() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Screen Time denied. You can still practice teasers and track streaks — '
          'actual app blocking will stay paused until authorized.',
        ),
      ),
    );
  }

  String _headerCopy(BlockingMode mode) => switch (mode) {
        BlockingMode.accessibility =>
          'MindGate needs four Android permissions to detect gated apps, bounce you off instantly, and keep the guard alive.',
        BlockingMode.screenTime =>
          'iOS gates app-pausing behind Screen Time. Tap below to authorize — we only request the minimum access needed.',
        BlockingMode.simulated =>
          'Your device can\'t block apps system-wide, but every challenge, streak, and stat still works. Great for practice and demos.',
      };

  String _ctaLabel(BlockingMode mode, bool ready) {
    if (mode == BlockingMode.simulated) return 'Continue in practice mode';
    return ready ? 'Continue' : 'Continue without blocker';
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.index,
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.actionLabel,
    required this.onAction,
  });

  final int index;
  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final tint = granted ? AppColors.success : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderColor: granted
            ? AppColors.success.withValues(alpha: 0.35)
            : AppColors.divider,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: tint, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _Status(granted: granted),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: granted ? null : onAction,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        backgroundColor: AppColors.surfaceMuted,
                        foregroundColor: AppColors.textPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(
                        granted
                            ? Icons.check_rounded
                            : Icons.open_in_new_rounded,
                        size: 16,
                      ),
                      label: Text(
                        granted ? 'Granted' : actionLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ).animate().fadeIn(delay: (100 * index).ms, duration: 260.ms).slideY(
            begin: 0.08,
            end: 0,
          ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.granted});
  final bool granted;

  @override
  Widget build(BuildContext context) {
    final color = granted ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        granted ? 'OK' : 'NEEDED',
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _ModeBadge extends StatelessWidget {
  const _ModeBadge({required this.mode, required this.ready});
  final BlockingMode mode;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final (color, label, icon) = switch (mode) {
      BlockingMode.accessibility => ready
          ? (AppColors.success, 'ALL SET', Icons.check_circle_rounded)
          : (AppColors.primary, 'ANDROID', Icons.android_rounded),
      BlockingMode.screenTime => ready
          ? (AppColors.success, 'AUTHORIZED', Icons.check_circle_rounded)
          : (AppColors.tertiary, 'iOS · SCREEN TIME', Icons.shield_outlined),
      BlockingMode.simulated => (
          AppColors.warning,
          'PRACTICE MODE',
          Icons.info_outline_rounded,
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScreenTimeFootnote extends StatelessWidget {
  const _ScreenTimeFootnote();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderColor: AppColors.divider,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded,
              color: AppColors.textSecondary, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.5,
                ),
                children: const [
                  TextSpan(
                    text: 'About iOS blocking: ',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text:
                        'MindGate uses Apple\'s Family Controls. System-level pausing requires a Family Controls entitlement on the signed build. Without it, the app gracefully runs in practice mode.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SimulatedExplainer extends StatelessWidget {
  const _SimulatedExplainer();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderColor: AppColors.warning.withValues(alpha: 0.35),
      gradient: LinearGradient(
        colors: [
          AppColors.warning.withValues(alpha: 0.12),
          AppColors.surfaceElevated,
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.psychology_rounded,
                    color: AppColors.warning, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Practice mode only',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'You\'re running on a platform where MindGate can\'t pause other apps for you. The teaser loop, tokens, streak tracking, and stats still work — perfect for getting the reps in.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
