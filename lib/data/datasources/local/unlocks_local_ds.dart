import 'dart:async';
import 'dart:convert';

import '../../models/unlock_record_model.dart';
import 'hive_boxes.dart';

class UnlocksLocalDataSource {
  UnlocksLocalDataSource(this._boxes);
  final HiveBoxes _boxes;

  List<UnlockRecordModel> readRecent({int limit = 50}) {
    final records = _boxes.unlocks.values
        .map((raw) => UnlockRecordModel.fromJson(
              jsonDecode(raw) as Map<String, dynamic>,
            ))
        .toList()
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    if (records.length <= limit) return records;
    return records.sublist(0, limit);
  }

  Future<void> append(UnlockRecordModel record) async {
    await _boxes.unlocks.put(record.id, jsonEncode(record.toJson()));
  }

  Stream<List<UnlockRecordModel>> watchRecent({int limit = 50}) {
    late final StreamController<List<UnlockRecordModel>> controller;
    controller = StreamController<List<UnlockRecordModel>>.broadcast(
      onListen: () => controller.add(readRecent(limit: limit)),
    );
    final sub = _boxes.unlocks.watch().listen((_) {
      controller.add(readRecent(limit: limit));
    });
    controller.onCancel = sub.cancel;
    return controller.stream;
  }
}
