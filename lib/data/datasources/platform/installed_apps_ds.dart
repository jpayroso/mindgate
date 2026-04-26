import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:installed_apps/app_info.dart';
import 'package:installed_apps/installed_apps.dart';

import '../../models/blocked_app_model.dart';

class InstalledAppsDataSource {
  /// Returns every (non-system unless requested) launcher app on-device.
  /// Falls back to a curated mock list on iOS/desktop so the UI stays
  /// fully functional there.
  Future<List<BlockedAppModel>> load({bool includeSystem = false}) async {
    if (!Platform.isAndroid) return _mockList;
    try {
      final apps = await InstalledApps.getInstalledApps(
        !includeSystem,
        false, // no icons initially, for speed; icons loaded lazily via tile
      );
      final result = <BlockedAppModel>[];
      for (final AppInfo app in apps) {
        final pkg = app.packageName;
        if (pkg.isEmpty) continue;
        final name = app.name.isNotEmpty ? app.name : pkg;
        result.add(
          BlockedAppModel(
            packageName: pkg,
            displayName: name,
            isSystemApp: false,
          ),
        );
      }
      result.sort((a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
      return result;
    } catch (e, st) {
      debugPrint('InstalledApps.load error: $e\n$st');
      return _mockList;
    }
  }

  /// Fixed list of common distractor apps. Used on iOS/desktop and as a
  /// safety net if the platform query throws.
  static const List<BlockedAppModel> _mockList = [
    BlockedAppModel(
      packageName: 'com.instagram.android',
      displayName: 'Instagram',
    ),
    BlockedAppModel(
      packageName: 'com.zhiliaoapp.musically',
      displayName: 'TikTok',
    ),
    BlockedAppModel(
      packageName: 'com.google.android.youtube',
      displayName: 'YouTube',
    ),
    BlockedAppModel(
      packageName: 'com.twitter.android',
      displayName: 'X',
    ),
    BlockedAppModel(
      packageName: 'com.reddit.frontpage',
      displayName: 'Reddit',
    ),
    BlockedAppModel(
      packageName: 'com.facebook.katana',
      displayName: 'Facebook',
    ),
    BlockedAppModel(
      packageName: 'com.snapchat.android',
      displayName: 'Snapchat',
    ),
    BlockedAppModel(
      packageName: 'com.pinterest',
      displayName: 'Pinterest',
    ),
  ];
}
