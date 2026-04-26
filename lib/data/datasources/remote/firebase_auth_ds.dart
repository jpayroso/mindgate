import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/failure.dart';
import '../../../domain/entities/user_profile.dart';

/// Encapsulates FirebaseAuth + Google Sign-In behind a single surface.
///
/// The data source is defensive: if Firebase hasn't been initialized
/// (placeholder `firebase_options.dart`, no network, etc.) it falls back
/// to a **local-only** profile so the app keeps working offline. The
/// local profile id is stable for the device via the Hive `settings` box.
class FirebaseAuthDataSource {
  FirebaseAuthDataSource({
    FirebaseAuth? auth,
    GoogleSignIn? google,
    Uuid? uuid,
    String Function()? localUidSeed,
  })  : _authOrNull = _safeAuth(auth),
        _google = google ?? GoogleSignIn(),
        _uuid = uuid ?? const Uuid(),
        _localUidSeed = localUidSeed;

  final FirebaseAuth? _authOrNull;
  final GoogleSignIn _google;
  final Uuid _uuid;
  final String Function()? _localUidSeed;

  static FirebaseAuth? _safeAuth(FirebaseAuth? injected) {
    if (injected != null) return injected;
    try {
      if (Firebase.apps.isEmpty) return null;
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  bool get firebaseAvailable => _authOrNull != null;

  UserProfile? get currentProfile {
    final u = _authOrNull?.currentUser;
    if (u != null) return _profile(u);
    return null;
  }

  Stream<UserProfile?> watchUser() {
    final auth = _authOrNull;
    if (auth == null) {
      return Stream<UserProfile?>.value(_fallbackProfile());
    }
    return auth.authStateChanges().map(
          (user) => user == null ? null : _profile(user),
        );
  }

  /// If we already have a signed-in user, reuse that identity so we don't
  /// churn UIDs and lose stats. Otherwise try to sign in anonymously with
  /// a short network budget — if the network stalls we degrade gracefully
  /// to a device-local profile so the splash never hangs.
  Future<UserProfile> signInAnonymously() async {
    final auth = _authOrNull;
    if (auth == null) {
      return _fallbackProfile();
    }
    final existing = auth.currentUser;
    if (existing != null) {
      return _profile(existing);
    }
    try {
      final cred = await auth.signInAnonymously().timeout(
            const Duration(seconds: 6),
            onTimeout: () => throw TimeoutException(
              'anonymous sign-in timed out',
            ),
          );
      if (cred.user == null) throw const AuthFailure();
      return _profile(cred.user!);
    } on FirebaseAuthException catch (e) {
      debugPrint('signInAnonymously failed: ${e.code}');
      return _fallbackProfile();
    } on TimeoutException catch (e) {
      debugPrint('signInAnonymously timed out: ${e.message}');
      return _fallbackProfile();
    }
  }

  Future<UserProfile> signInWithGoogle() async {
    final auth = _authOrNull;
    if (auth == null) {
      throw const AuthFailure(
        'Firebase is not configured. Run `flutterfire configure`.',
      );
    }
    final account = await _google.signIn();
    if (account == null) {
      throw const AuthFailure('Google Sign-In cancelled.');
    }
    final gAuth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: gAuth.accessToken,
      idToken: gAuth.idToken,
    );

    UserCredential result;
    final currentUser = auth.currentUser;
    if (currentUser != null && currentUser.isAnonymous) {
      try {
        result = await currentUser.linkWithCredential(credential);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'credential-already-in-use' ||
            e.code == 'email-already-in-use') {
          result = await auth.signInWithCredential(credential);
        } else {
          rethrow;
        }
      }
    } else {
      result = await auth.signInWithCredential(credential);
    }

    if (result.user == null) throw const AuthFailure();
    return _profile(result.user!);
  }

  Future<void> signOut() async {
    await _google.signOut();
    await _authOrNull?.signOut();
  }

  UserProfile _profile(User user) => UserProfile(
        uid: user.uid,
        isAnonymous: user.isAnonymous,
        displayName: user.displayName,
        email: user.email,
        photoUrl: user.photoURL,
      );

  UserProfile _fallbackProfile() => UserProfile(
        uid: _localUidSeed?.call() ?? 'local-${_uuid.v4()}',
        isAnonymous: true,
      );
}
