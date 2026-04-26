import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final authRepo = ref.read(authRepositoryProvider);
    final settings = ref.read(settingsLocalProvider);
    final blocker = ref.read(blockerRepositoryProvider);

    // Resolve what the platform can do in parallel with anonymous sign-in.
    // The capabilities are cached for the rest of the session and drive
    // onboarding / permissions copy.
    final capsFuture = ref.read(platformCapabilitiesProvider.future);

    // Anonymous sign-in gets us a stable uid. Runs quickly offline because
    // the data source falls back to a device-local profile.
    if (authRepo.currentUser == null) {
      await authRepo.signInAnonymously();
    }

    // Ensure the splash is visible for at least a beat so the screen
    // doesn't flash for users with fast boots.
    final caps = await capsFuture;
    await Future<void>.delayed(const Duration(milliseconds: 320));

    if (!mounted) return;

    if (!settings.onboardingDone) {
      context.go(AppRoutes.onboarding);
      return;
    }

    // Only force the permissions gate when the platform *can* achieve
    // real blocking. Practice/simulated mode doesn't need this hop.
    if (caps.mode == BlockingMode.accessibility) {
      final perms = await blocker.currentPermissions();
      if (!perms.allGranted) {
        if (!mounted) return;
        context.go(AppRoutes.permissions);
        return;
      }
    } else if (caps.mode == BlockingMode.screenTime) {
      final authorized =
          await ref.read(screenTimeChannelProvider).isAuthorized();
      if (!authorized) {
        if (!mounted) return;
        context.go(AppRoutes.permissions);
        return;
      }
    }

    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.35),
                      blurRadius: 48,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  size: 44,
                  color: AppColors.textInverse,
                ),
              ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
              const SizedBox(height: 28),
              const Text(
                'MindGate',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: AppColors.textPrimary,
                ),
              ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
              const SizedBox(height: 6),
              const Text(
                'Think before you scroll',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ).animate().fadeIn(delay: 400.ms, duration: 400.ms),
            ],
          ),
        ),
      ),
    );
  }
}
