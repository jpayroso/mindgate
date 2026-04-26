import 'package:flutter/foundation.dart';

import '../../core/errors/failure.dart';
import '../../core/utils/result.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/remote/firebase_auth_ds.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._ds);
  final FirebaseAuthDataSource _ds;

  @override
  UserProfile? get currentUser => _ds.currentProfile;

  @override
  Stream<UserProfile?> watchUser() => _ds.watchUser();

  @override
  Future<Result<UserProfile>> signInAnonymously() async {
    try {
      final profile = await _ds.signInAnonymously();
      return Result.ok(profile);
    } catch (e, st) {
      debugPrint('signInAnonymously error: $e\n$st');
      return Result.err(AuthFailure(e.toString(), e));
    }
  }

  @override
  Future<Result<UserProfile>> signInWithGoogle() async {
    try {
      final profile = await _ds.signInWithGoogle();
      return Result.ok(profile);
    } on Failure catch (f) {
      return Result.err(f);
    } catch (e, st) {
      debugPrint('signInWithGoogle error: $e\n$st');
      return Result.err(AuthFailure(e.toString(), e));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      await _ds.signOut();
      return const Result.ok(null);
    } catch (e) {
      return Result.err(AuthFailure(e.toString(), e));
    }
  }
}
