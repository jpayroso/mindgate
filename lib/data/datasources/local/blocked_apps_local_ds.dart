import 'dart:async';
import 'dart:convert';

import '../../models/blocked_app_model.dart';
import 'hive_boxes.dart';

class BlockedAppsLocalDataSource {
  BlockedAppsLocalDataSource(this._boxes);
  final HiveBoxes _boxes;

  List<BlockedAppModel> readAll() {
    return _boxes.blockedApps.values
        .map((raw) => BlockedAppModel.fromJson(
              jsonDecode(raw) as Map<String, dynamic>,
            ))
        .toList(growable: false);
  }

  Future<void> upsert(BlockedAppModel model) async {
    await _boxes.blockedApps
        .put(model.packageName, jsonEncode(model.toJson()));
  }

  Future<void> upsertAll(Iterable<BlockedAppModel> models) async {
    await _boxes.blockedApps.putAll({
      for (final m in models) m.packageName: jsonEncode(m.toJson()),
    });
  }

  Future<void> remove(String packageName) =>
      _boxes.blockedApps.delete(packageName);

  /// Only packages with `isBlocked == true`.
  List<String> blockedPackages() => readAll()
      .where((a) => a.isBlocked)
      .map((a) => a.packageName)
      .toList(growable: false);

  Stream<List<BlockedAppModel>> watch() {
    late final StreamController<List<BlockedAppModel>> controller;
    controller = StreamController<List<BlockedAppModel>>.broadcast(
      onListen: () => controller.add(readAll()),
    );
    final sub = _boxes.blockedApps.watch().listen((_) {
      controller.add(readAll());
    });
    controller.onCancel = sub.cancel;
    return controller.stream;
  }
}
