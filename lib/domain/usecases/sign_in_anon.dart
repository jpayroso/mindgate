import '../../core/utils/result.dart';
import '../entities/user_profile.dart';
import '../repositories/auth_repository.dart';

class SignInAnonymously {
  const SignInAnonymously(this._repo);
  final AuthRepository _repo;
  Future<Result<UserProfile>> call() => _repo.signInAnonymously();
}
