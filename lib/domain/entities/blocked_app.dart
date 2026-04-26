import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// A single app discovered on-device. `iconBytes` is populated from the
/// `installed_apps` plugin on Android only.
class BlockedApp extends Equatable {
  const BlockedApp({
    required this.packageName,
    required this.displayName,
    required this.isBlocked,
    this.iconBytes,
    this.isSystemApp = false,
  });

  final String packageName;
  final String displayName;
  final bool isBlocked;
  final Uint8List? iconBytes;
  final bool isSystemApp;

  BlockedApp copyWith({
    String? packageName,
    String? displayName,
    bool? isBlocked,
    Uint8List? iconBytes,
    bool? isSystemApp,
  }) {
    return BlockedApp(
      packageName: packageName ?? this.packageName,
      displayName: displayName ?? this.displayName,
      isBlocked: isBlocked ?? this.isBlocked,
      iconBytes: iconBytes ?? this.iconBytes,
      isSystemApp: isSystemApp ?? this.isSystemApp,
    );
  }

  @override
  List<Object?> get props => [packageName, isBlocked];
}
