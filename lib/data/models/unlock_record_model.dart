import '../../domain/entities/brain_teaser.dart';
import '../../domain/entities/challenge_session.dart';
import '../../domain/entities/unlock_record.dart';

class UnlockRecordModel {
  const UnlockRecordModel({
    required this.id,
    required this.package,
    required this.teaserType,
    required this.outcome,
    required this.timeToSolveMs,
    required this.createdAtMs,
    required this.xpEarned,
    this.usedToken = false,
  });

  final String id;
  final String package;
  final String teaserType;
  final String outcome;
  final int timeToSolveMs;
  final int createdAtMs;
  final int xpEarned;
  final bool usedToken;

  Map<String, dynamic> toJson() => {
        'id': id,
        'package': package,
        'teaserType': teaserType,
        'outcome': outcome,
        'timeToSolveMs': timeToSolveMs,
        'createdAtMs': createdAtMs,
        'xpEarned': xpEarned,
        'usedToken': usedToken,
      };

  factory UnlockRecordModel.fromJson(Map<String, dynamic> json) =>
      UnlockRecordModel(
        id: json['id'] as String? ?? '',
        package: json['package'] as String? ?? '',
        teaserType: json['teaserType'] as String? ?? TeaserType.pattern.name,
        outcome:
            json['outcome'] as String? ?? ChallengeOutcome.correct.name,
        timeToSolveMs: (json['timeToSolveMs'] as num?)?.toInt() ?? 0,
        createdAtMs: (json['createdAtMs'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
        xpEarned: (json['xpEarned'] as num?)?.toInt() ?? 0,
        usedToken: json['usedToken'] as bool? ?? false,
      );

  factory UnlockRecordModel.fromEntity(UnlockRecord record) =>
      UnlockRecordModel(
        id: record.id,
        package: record.package,
        teaserType: record.teaserType.name,
        outcome: record.outcome.name,
        timeToSolveMs: record.timeToSolveMs,
        createdAtMs: record.createdAt.millisecondsSinceEpoch,
        xpEarned: record.xpEarned,
        usedToken: record.usedToken,
      );

  UnlockRecord toEntity() => UnlockRecord(
        id: id,
        package: package,
        teaserType: TeaserType.values.firstWhere(
          (t) => t.name == teaserType,
          orElse: () => TeaserType.pattern,
        ),
        outcome: ChallengeOutcome.values.firstWhere(
          (o) => o.name == outcome,
          orElse: () => ChallengeOutcome.correct,
        ),
        timeToSolveMs: timeToSolveMs,
        createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMs),
        xpEarned: xpEarned,
        usedToken: usedToken,
      );
}
