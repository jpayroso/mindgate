import '../../domain/entities/blocked_app.dart';

class BlockedAppModel {
  const BlockedAppModel({
    required this.packageName,
    required this.displayName,
    this.isBlocked = false,
    this.isSystemApp = false,
  });

  final String packageName;
  final String displayName;
  final bool isBlocked;
  final bool isSystemApp;

  Map<String, dynamic> toJson() => {
        'packageName': packageName,
        'displayName': displayName,
        'isBlocked': isBlocked,
        'isSystemApp': isSystemApp,
      };

  factory BlockedAppModel.fromJson(Map<String, dynamic> json) =>
      BlockedAppModel(
        packageName: json['packageName'] as String? ?? '',
        displayName: json['displayName'] as String? ?? '',
        isBlocked: json['isBlocked'] as bool? ?? false,
        isSystemApp: json['isSystemApp'] as bool? ?? false,
      );

  factory BlockedAppModel.fromEntity(BlockedApp app) => BlockedAppModel(
        packageName: app.packageName,
        displayName: app.displayName,
        isBlocked: app.isBlocked,
        isSystemApp: app.isSystemApp,
      );

  BlockedApp toEntity() => BlockedApp(
        packageName: packageName,
        displayName: displayName,
        isBlocked: isBlocked,
        isSystemApp: isSystemApp,
      );

  BlockedAppModel copyWith({bool? isBlocked}) => BlockedAppModel(
        packageName: packageName,
        displayName: displayName,
        isBlocked: isBlocked ?? this.isBlocked,
        isSystemApp: isSystemApp,
      );
}
