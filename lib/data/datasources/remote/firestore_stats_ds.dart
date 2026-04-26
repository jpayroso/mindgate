import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../models/unlock_record_model.dart';
import '../../models/user_stats_model.dart';

/// Firestore projection of [UserStats]. Defensive against Firebase not
/// being configured yet — all methods degrade to no-ops and empty streams.
class FirestoreStatsDataSource {
  FirestoreStatsDataSource({FirebaseFirestore? firestore})
      : _firestoreOrNull = _safeFirestore(firestore);

  final FirebaseFirestore? _firestoreOrNull;

  static FirebaseFirestore? _safeFirestore(FirebaseFirestore? injected) {
    if (injected != null) return injected;
    try {
      if (Firebase.apps.isEmpty) return null;
      return FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  bool get available => _firestoreOrNull != null;

  DocumentReference<Map<String, dynamic>>? _userDoc(String uid) =>
      _firestoreOrNull?.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>>? _unlocks(String uid) =>
      _userDoc(uid)?.collection('unlocks');

  Stream<UserStatsModel?> watch(String uid) {
    final doc = _userDoc(uid);
    if (doc == null) {
      return Stream<UserStatsModel?>.value(null);
    }
    return doc.snapshots().map((snap) {
      if (!snap.exists) return null;
      final data = snap.data();
      if (data == null) return null;
      return UserStatsModel.fromJson({...data, 'uid': uid});
    }).handleError((Object e, StackTrace st) {
      debugPrint('FirestoreStats.watch error: $e');
    });
  }

  Future<UserStatsModel?> read(String uid) async {
    final doc = _userDoc(uid);
    if (doc == null) return null;
    try {
      final snap = await doc.get();
      if (!snap.exists) return null;
      return UserStatsModel.fromJson({...?snap.data(), 'uid': uid});
    } catch (e) {
      debugPrint('FirestoreStats.read error: $e');
      return null;
    }
  }

  Future<void> upsert(UserStatsModel stats) async {
    final doc = _userDoc(stats.uid);
    if (doc == null) return;
    try {
      await doc.set(stats.toJson(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('FirestoreStats.upsert error: $e');
    }
  }

  Future<void> appendUnlock(String uid, UnlockRecordModel record) async {
    final col = _unlocks(uid);
    if (col == null) return;
    try {
      await col.doc(record.id).set(record.toJson());
    } catch (e) {
      debugPrint('FirestoreStats.appendUnlock error: $e');
    }
  }
}
