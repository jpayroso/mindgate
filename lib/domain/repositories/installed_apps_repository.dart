import '../../core/utils/result.dart';
import '../entities/blocked_app.dart';

abstract class InstalledAppsRepository {
  /// Fetches the installed-app list. On iOS/desktop returns a curated
  /// mock list so the UI still has something to render.
  Future<Result<List<BlockedApp>>> loadInstalledApps({bool includeSystem = false});
}
