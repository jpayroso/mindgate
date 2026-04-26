import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/platform/platform_capabilities.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/result.dart';
import '../../../domain/entities/blocked_app.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pill_tag.dart';

final _installedAppsProvider =
    FutureProvider.autoDispose<List<BlockedApp>>((ref) async {
  final repo = ref.watch(installedAppsRepositoryProvider);
  final result = await repo.loadInstalledApps();
  return switch (result) {
    Ok<List<BlockedApp>>(value: final list) => list,
    Err<List<BlockedApp>>() => <BlockedApp>[],
  };
});

final _blockedAppsStreamProvider =
    StreamProvider.autoDispose<List<BlockedApp>>((ref) {
  return ref.watch(blockerRepositoryProvider).watchBlockedApps();
});

final _searchQueryProvider = StateProvider.autoDispose<String>((_) => '');

class AppSelectionPage extends ConsumerWidget {
  const AppSelectionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appsAsync = ref.watch(_installedAppsProvider);
    final blockedAsync = ref.watch(_blockedAppsStreamProvider);
    final query = ref.watch(_searchQueryProvider);
    final caps = ref.watch(platformCapabilitiesProvider).valueOrNull ??
        PlatformCapabilities.simulatedFallback();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gated apps'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: PillTag(
                label: '${_blockedCount(blockedAsync)} on',
                icon: Icons.shield_rounded,
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 8),
                if (caps.mode == BlockingMode.simulated)
                  const _PracticeModeHint(),
                if (caps.mode == BlockingMode.screenTime)
                  const _ScreenTimeHint(),
                _SearchField(),
                const SizedBox(height: 12),
                Expanded(
                  child: appsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (e, _) => _ErrorState(message: e.toString()),
                    data: (allApps) {
                      final blockedSet = {
                        for (final a
                            in blockedAsync.valueOrNull ?? const <BlockedApp>[])
                          if (a.isBlocked) a.packageName,
                      };
                      final filtered = _filtered(allApps, query);
                      if (filtered.isEmpty) {
                        return const _EmptyState();
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: filtered.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final app = filtered[i];
                          final blocked =
                              blockedSet.contains(app.packageName);
                          return _AppTile(
                            app: app,
                            blocked: blocked,
                            onToggle: (v) {
                              HapticFeedback.selectionClick();
                              ref
                                  .read(blockerRepositoryProvider)
                                  .setBlocked(app.packageName, blocked: v);
                            },
                          )
                              .animate(delay: (i * 25).ms)
                              .fadeIn(duration: 160.ms)
                              .slideY(begin: 0.08, end: 0);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static int _blockedCount(AsyncValue<List<BlockedApp>> snap) =>
      snap.valueOrNull?.where((a) => a.isBlocked).length ?? 0;

  static List<BlockedApp> _filtered(List<BlockedApp> apps, String query) {
    if (query.trim().isEmpty) return apps;
    final q = query.toLowerCase();
    return apps
        .where((a) =>
            a.displayName.toLowerCase().contains(q) ||
            a.packageName.toLowerCase().contains(q))
        .toList(growable: false);
  }
}

class _SearchField extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TextField(
      onChanged: (v) =>
          ref.read(_searchQueryProvider.notifier).state = v,
      decoration: InputDecoration(
        hintText: 'Search apps',
        prefixIcon: const Icon(Icons.search_rounded,
            color: AppColors.textSecondary),
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.app,
    required this.blocked,
    required this.onToggle,
  });

  final BlockedApp app;
  final bool blocked;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: blocked
                  ? AppColors.primaryGradient
                  : LinearGradient(
                      colors: [
                        AppColors.surfaceMuted,
                        AppColors.surfaceElevated,
                      ],
                    ),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              app.displayName.isNotEmpty
                  ? app.displayName.substring(0, 1).toUpperCase()
                  : '?',
              style: TextStyle(
                color: blocked ? AppColors.textInverse : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.displayName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  app.packageName,
                  style: const TextStyle(
                    color: AppColors.textTertiary,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: blocked,
            onChanged: onToggle,
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: const [
          Icon(Icons.search_off_rounded,
              size: 48, color: AppColors.textTertiary),
          SizedBox(height: 12),
          Text(
            'No apps match your search.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PracticeModeHint extends StatelessWidget {
  const _PracticeModeHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        borderColor: AppColors.textSecondary.withValues(alpha: 0.25),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: AppColors.textSecondary,
              size: 18,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Practice mode: toggles below power your teaser flow, but your OS won\'t block apps.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScreenTimeHint extends StatelessWidget {
  const _ScreenTimeHint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(12),
        borderColor: AppColors.primary.withValues(alpha: 0.3),
        child: Row(
          children: [
            const Icon(
              Icons.phone_iphone_rounded,
              color: AppColors.primary,
              size: 18,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'MindGate uses iOS Screen Time. Your picks here tell us which apps to ask the system to pause.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              'Couldn\'t load apps.\n$message',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
