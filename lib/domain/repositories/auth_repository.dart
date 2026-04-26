import '../../core/utils/result.dart';
import '../entities/user_profile.dart';

abstract class AuthRepository {
  Stream<UserProfile?> watchUser();
  UserProfile? get currentUser;
  Future<Result<UserProfile>> signInAnonymously();
  Future<Result<UserProfile>> signInWithGoogle();
  Future<Result<void>> signOut();
}
