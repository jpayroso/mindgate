import 'package:hive_ce_flutter/hive_flutter.dart';

import '../../../core/constants/app_constants.dart';

/// Central manager so providers don't need to juggle [Box] lifecycle.
class HiveBoxes {
  HiveBoxes._();

  static HiveBoxes? _instance;

  late final Box<String> stats;
  late final Box<String> blockedApps;
  late final Box<String> unlocks;
  late final Box<dynamic> settings;
  late final Box<int> tokens;

  static Future<HiveBoxes> open() async {
    if (_instance != null) return _instance!;
    final it = HiveBoxes._();
    it.stats = await Hive.openBox<String>(AppConstants.boxStats);
    it.blockedApps = await Hive.openBox<String>(AppConstants.boxBlockedApps);
    it.unlocks = await Hive.openBox<String>(AppConstants.boxUnlocks);
    it.settings = await Hive.openBox<dynamic>(AppConstants.boxSettings);
    it.tokens = await Hive.openBox<int>(AppConstants.boxTokens);
    _instance = it;
    return it;
  }

  Future<void> clearAll() async {
    await Future.wait([
      stats.clear(),
      blockedApps.clear(),
      unlocks.clear(),
      settings.clear(),
      tokens.clear(),
    ]);
  }
}
