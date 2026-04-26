import 'dart:async';
import 'dart:convert';

import '../../models/user_stats_model.dart';
import 'hive_boxes.dart';

class StatsLocalDataSource {
  StatsLocalDataSource(this._boxes);
  final HiveBoxes _boxes;

  static const _statsKey = 'current';

  UserStatsModel? read() {
    final raw = _boxes.stats.get(_statsKey);
    if (raw == null) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return UserStatsModel.fromJson(map);
  }

  Future<void> write(UserStatsModel model) async {
    await _boxes.stats.put(_statsKey, jsonEncode(model.toJson()));
  }

  Stream<UserStatsModel?> watch() {
    late final StreamController<UserStatsModel?> controller;
    controller = StreamController<UserStatsModel?>.broadcast(
      onListen: () => controller.add(read()),
    );

    final sub = _boxes.stats.watch(key: _statsKey).listen((_) {
      controller.add(read());
    });
    controller.onCancel = sub.cancel;
    return controller.stream;
  }

  Future<void> clear() => _boxes.stats.delete(_statsKey);
}
