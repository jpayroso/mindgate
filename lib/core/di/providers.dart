import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/local/blocked_apps_local_ds.dart';
import '../../data/datasources/local/hive_boxes.dart';
import '../../data/datasources/local/settings_local_ds.dart';
import '../../data/datasources/local/stats_local_ds.dart';
import '../../data/datasources/local/unlocks_local_ds.dart';
import '../../data/datasources/platform/installed_apps_ds.dart';
import '../../data/datasources/remote/firebase_auth_ds.dart';
import '../../data/datasources/remote/firestore_stats_ds.dart';
import '../../data/repositories_impl/auth_repository_impl.dart';
import '../../data/repositories_impl/blocker_repository_impl.dart';
import '../../data/repositories_impl/installed_apps_repository_impl.dart';
import '../../data/repositories_impl/stats_repository_impl.dart';
import '../../domain/entities/difficulty.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/blocker_repository.dart';
import '../../domain/repositories/installed_apps_repository.dart';
import '../../domain/repositories/stats_repository.dart';
import '../../domain/repositories/teaser_repository.dart';
import '../../domain/teaser_engine/adaptive_difficulty.dart';
import '../../domain/teaser_engine/teaser_registry.dart';
import '../platform/blocker_channel.dart';
import '../platform/deep_link_channel.dart';
import '../platform/platform_capabilities.dart';
import '../platform/platform_capabilities_probe.dart';
import '../platform/screen_time_channel.dart';
import '../telemetry/telemetry.dart';

// ---- bootstrap overrides (set in main.dart) ----

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope',
  );
});

final hiveBoxesProvider = Provider<HiveBoxes>((ref) {
  throw UnimplementedError(
    'hiveBoxesProvider must be overridden in ProviderScope',
  );
});

// ---- platform ----

final blockerChannelProvider = Provider<BlockerChannel>((ref) {
  return BlockerChannel();
});

final screenTimeChannelProvider = Provider<ScreenTimeChannel>((ref) {
  return ScreenTimeChannel();
});

final platformCapabilitiesProbeProvider =
    Provider<PlatformCapabilitiesProbe>((ref) {
  return PlatformCapabilitiesProbe(
    blocker: ref.watch(blockerChannelProvider),
    screenTime: ref.watch(screenTimeChannelProvider),
  );
});

/// Resolves once at app start. UI should treat this as the source of
/// truth for onboarding copy, permissions routing, and whether to attempt
/// a native system-level shield.
final platformCapabilitiesProvider =
    FutureProvider<PlatformCapabilities>((ref) async {
  final probe = ref.watch(platformCapabilitiesProbeProvider);
  return probe.resolve();
});

final blockedAppEventProvider = StreamProvider((ref) {
  final channel = ref.watch(blockerChannelProvider);
  return channel.blockedAppEvents;
});

final deepLinkChannelProvider = Provider<DeepLinkChannel>((ref) {
  final channel = DeepLinkChannel();
  ref.onDispose(channel.dispose);
  return channel;
});

final deepLinkStreamProvider = StreamProvider<DeepLinkIntent>((ref) {
  return ref.watch(deepLinkChannelProvider).intents;
});

// ---- local data sources ----

final settingsLocalProvider = Provider<SettingsLocalDataSource>((ref) {
  return SettingsLocalDataSource(ref.watch(hiveBoxesProvider));
});

final statsLocalProvider = Provider<StatsLocalDataSource>((ref) {
  return StatsLocalDataSource(ref.watch(hiveBoxesProvider));
});

final unlocksLocalProvider = Provider<UnlocksLocalDataSource>((ref) {
  return UnlocksLocalDataSource(ref.watch(hiveBoxesProvider));
});

final blockedAppsLocalProvider = Provider<BlockedAppsLocalDataSource>((ref) {
  return BlockedAppsLocalDataSource(ref.watch(hiveBoxesProvider));
});

// ---- remote / platform data sources ----

final firebaseAuthDsProvider = Provider<FirebaseAuthDataSource>((ref) {
  return FirebaseAuthDataSource();
});

final firestoreStatsDsProvider = Provider<FirestoreStatsDataSource>((ref) {
  return FirestoreStatsDataSource();
});

final installedAppsDsProvider = Provider<InstalledAppsDataSource>((ref) {
  return InstalledAppsDataSource();
});

// ---- repositories ----

final teaserRepositoryProvider = Provider<TeaserRepository>((ref) {
  return TeaserRegistry();
});

final adaptiveDifficultyProvider = Provider<AdaptiveDifficulty>((ref) {
  return const AdaptiveDifficulty();
});

/// Phase-1 telemetry sink. Bound to [DebugTelemetry] which keeps the last
/// N events in memory and mirrors them to the debug console. Swap this
/// override in tests or in Phase 2 for a Firebase Analytics implementation.
final telemetryProvider = Provider<Telemetry>((ref) {
  return DebugTelemetry();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(firebaseAuthDsProvider));
});

final authStateProvider = StreamProvider<UserProfile?>((ref) {
  return ref.watch(authRepositoryProvider).watchUser();
});

final blockerRepositoryProvider = Provider<BlockerRepository>((ref) {
  return BlockerRepositoryImpl(
    channel: ref.watch(blockerChannelProvider),
    local: ref.watch(blockedAppsLocalProvider),
  );
});

final installedAppsRepositoryProvider =
    Provider<InstalledAppsRepository>((ref) {
  return InstalledAppsRepositoryImpl(
    platform: ref.watch(installedAppsDsProvider),
    local: ref.watch(blockedAppsLocalProvider),
  );
});

/// Reactive projection of the user's chosen difficulty. Backed by
/// [SettingsLocalDataSource] but exposed as a simple notifier so the rest
/// of the app can drive UI and challenge generation off a single source.
class DifficultyController extends StateNotifier<Difficulty> {
  DifficultyController(this._local) : super(_local.difficulty);
  final SettingsLocalDataSource _local;

  Future<void> set(Difficulty value) async {
    await _local.setDifficulty(value);
    state = value;
  }
}

final difficultyControllerProvider =
    StateNotifierProvider<DifficultyController, Difficulty>((ref) {
  return DifficultyController(ref.watch(settingsLocalProvider));
});

/// Stats repo is scoped per-user because its `uid` is baked in.
final statsRepositoryProvider = Provider<StatsRepository>((ref) {
  final auth = ref.watch(authStateProvider);
  final uid = auth.valueOrNull?.uid ?? 'local-pending';
  return StatsRepositoryImpl(
    local: ref.watch(statsLocalProvider),
    unlocksLocal: ref.watch(unlocksLocalProvider),
    remote: ref.watch(firestoreStatsDsProvider),
    uid: uid,
  );
});
