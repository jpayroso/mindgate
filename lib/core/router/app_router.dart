import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/features/app_selection/app_selection_page.dart';
import '../../presentation/features/challenge/challenge_page.dart';
import '../../presentation/features/home/home_page.dart';
import '../../presentation/features/onboarding/onboarding_page.dart';
import '../../presentation/features/permissions/permissions_page.dart';
import '../../presentation/features/settings/settings_page.dart';
import '../../presentation/features/splash/splash_page.dart';
import '../../presentation/features/stats/stats_page.dart';
import '../constants/app_constants.dart';
import 'app_routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.permissions,
        builder: (context, state) => const PermissionsPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.appSelection,
        builder: (context, state) => const AppSelectionPage(),
      ),
      GoRoute(
        path: AppRoutes.stats,
        builder: (context, state) => const StatsPage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.challenge,
        builder: (context, state) {
          final pkg =
              state.uri.queryParameters[AppConstants.challengePackageParam];
          return ChallengePage(blockedPackage: pkg);
        },
      ),
    ],
  );
});
