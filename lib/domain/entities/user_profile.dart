import 'package:equatable/equatable.dart';

import 'difficulty.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.uid,
    required this.isAnonymous,
    this.displayName,
    this.email,
    this.photoUrl,
    this.difficulty = Difficulty.easy,
  });

  final String uid;
  final bool isAnonymous;
  final String? displayName;
  final String? email;
  final String? photoUrl;
  final Difficulty difficulty;

  UserProfile copyWith({
    String? uid,
    bool? isAnonymous,
    String? displayName,
    String? email,
    String? photoUrl,
    Difficulty? difficulty,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      difficulty: difficulty ?? this.difficulty,
    );
  }

  @override
  List<Object?> get props =>
      [uid, isAnonymous, displayName, email, photoUrl, difficulty];
}
