import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/di/providers.dart';
import 'core/platform/deep_link_channel.dart';
import 'core/router/app_router.dart';
import 'core/router/app_routes.dart';
import 'core/theme/app_theme.dart';

class MindGateApp extends ConsumerStatefulWidget {
  const MindGateApp({super.key});

  @override
  ConsumerState<MindGateApp> createState() => _MindGateAppState();
}

class _MindGateAppState extends ConsumerState<MindGateApp> {
  /// The native blocker can fire back-to-back events for the same package
  /// (e.g. accessibility + usage-stats both detect Instagram opening).
  /// Without dedup the Flutter side would route to /challenge twice in a
  /// single frame which is expensive and creates a subtle flash. We debounce
  /// by (package, timestamp_bucket) within [_dedupeWindow].
  static const _dedupeWindow = Duration(milliseconds: 800);
  String? _lastPackage;
  DateTime? _lastRoutedAt;

  bool _shouldRoute(String package) {
    final now = DateTime.now();
    if (_lastPackage == package &&
        _lastRoutedAt != null &&
        now.difference(_lastRoutedAt!) < _dedupeWindow) {
      return false;
    }
    _lastPackage = package;
    _lastRoutedAt = now;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    // Native blocker deep-link: when the foreground service launches us with
    // a blocked package, route to /challenge?pkg= regardless of where the
    // user currently is in the app.
    ref.listen<AsyncValue<DeepLinkIntent>>(deepLinkStreamProvider,
        (previous, next) {
      next.whenData((intent) {
        if (intent.kind == DeepLinkKind.openChallenge &&
            intent.package != null &&
            _shouldRoute(intent.package!)) {
          router.go(AppRoutes.challengeFor(intent.package!));
        }
      });
    });

    // Same for blocker events streamed directly from the native
    // EventChannel — this covers the case where the MainActivity was
    // already in the foreground.
    ref.listen(blockedAppEventProvider, (previous, next) {
      next.whenData((event) {
        if (event.package.isNotEmpty && _shouldRoute(event.package)) {
          router.go(AppRoutes.challengeFor(event.package));
        }
      });
    });

    return MaterialApp.router(
      title: 'MindGate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      routerConfig: router,
    );
  }
}
