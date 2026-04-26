import '../../core/utils/result.dart';
import '../repositories/blocker_repository.dart';

class UpdateBlockedApp {
  const UpdateBlockedApp(this._repo);
  final BlockerRepository _repo;
  Future<Result<void>> call(String package, {required bool blocked}) =>
      _repo.setBlocked(package, blocked: blocked);
}
