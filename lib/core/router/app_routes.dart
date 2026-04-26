/// Named routes & path helpers. Keep in sync with [AppRouter].
class AppRoutes {
  const AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String permissions = '/permissions';
  static const String home = '/home';
  static const String appSelection = '/select-apps';
  static const String stats = '/stats';
  static const String settings = '/settings';
  static const String challenge = '/challenge';

  static String challengeFor(String package) =>
      '$challenge?pkg=${Uri.encodeQueryComponent(package)}';
}
