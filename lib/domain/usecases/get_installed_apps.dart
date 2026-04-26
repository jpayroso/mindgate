import '../../core/utils/result.dart';
import '../entities/blocked_app.dart';
import '../repositories/installed_apps_repository.dart';

class GetInstalledApps {
  const GetInstalledApps(this._repo);
  final InstalledAppsRepository _repo;
  Future<Result<List<BlockedApp>>> call({bool includeSystem = false}) =>
      _repo.loadInstalledApps(includeSystem: includeSystem);
}
