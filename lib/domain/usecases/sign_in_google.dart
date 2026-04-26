import '../../core/utils/result.dart';
import '../entities/user_profile.dart';
import '../repositories/auth_repository.dart';

class SignInWithGoogle {
  const SignInWithGoogle(this._repo);
  final AuthRepository _repo;
  Future<Result<UserProfile>> call() => _repo.signInWithGoogle();
}
