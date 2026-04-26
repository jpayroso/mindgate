import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/blocked_app.dart';
import '../../domain/repositories/installed_apps_repository.dart';
import '../datasources/local/blocked_apps_local_ds.dart';
import '../datasources/platform/installed_apps_ds.dart';

class InstalledAppsRepositoryImpl implements InstalledAppsRepository {
  InstalledAppsRepositoryImpl({
    required InstalledAppsDataSource platform,
    required BlockedAppsLocalDataSource local,
  })  : _platform = platform,
        _local = local;

  final InstalledAppsDataSource _platform;
  final BlockedAppsLocalDataSource _local;

  @override
  Future<Result<List<BlockedApp>>> loadInstalledApps({
    bool includeSystem = false,
  }) async {
    try {
      final apps = await _platform.load(includeSystem: includeSystem);
      final storedMap = {
        for (final a in _local.readAll()) a.packageName: a,
      };
      // Merge platform results with local "isBlocked" state so the user's
      // previous choices persist across app restarts.
      final merged = apps.map((platformApp) {
        final local = storedMap[platformApp.packageName];
        return platformApp.copyWith(isBlocked: local?.isBlocked ?? false);
      }).toList(growable: true);

      // Preserve any locally-tracked app that isn't currently installed
      // (still useful for iOS / mock data).
      final platformPackages = merged.map((a) => a.packageName).toSet();
      for (final localApp in storedMap.values) {
        if (!platformPackages.contains(localApp.packageName)) {
          merged.add(localApp);
        }
      }

      // Persist the base catalog so the local box doesn't drift.
      await _local.upsertAll(merged);

      merged.sort((a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
      return Result.ok(merged.map((m) => m.toEntity()).toList(growable: false));
    } catch (e) {
      return Result.err(StorageFailure(e.toString(), e));
    }
  }
}
