import '../../../core/constants/app_constants.dart';
import '../../../domain/entities/challenge_session.dart';
import '../../../domain/entities/difficulty.dart';
import 'hive_boxes.dart';

class SettingsLocalDataSource {
  SettingsLocalDataSource(this._boxes);
  final HiveBoxes _boxes;

  bool get onboardingDone =>
      _boxes.settings.get(AppConstants.prefsOnboardingDone,
          defaultValue: false) as bool;

  Future<void> setOnboardingDone(bool value) =>
      _boxes.settings.put(AppConstants.prefsOnboardingDone, value);

  bool get permissionsAcked =>
      _boxes.settings.get(AppConstants.prefsPermissionsAcked,
          defaultValue: false) as bool;

  Future<void> setPermissionsAcked(bool value) =>
      _boxes.settings.put(AppConstants.prefsPermissionsAcked, value);

  Difficulty get difficulty {
    final raw = _boxes.settings.get(AppConstants.prefsDifficulty) as String?;
    return Difficulty.fromName(raw);
  }

  Future<void> setDifficulty(Difficulty d) =>
      _boxes.settings.put(AppConstants.prefsDifficulty, d.name);

  /// Whether the engine is allowed to silently promote / demote the user's
  /// current [difficulty] based on their recent performance. Default: on.
  bool get adaptiveDifficulty => _boxes.settings.get(
        AppConstants.prefsAdaptiveDifficulty,
        defaultValue: true,
      ) as bool;

  Future<void> setAdaptiveDifficulty(bool value) =>
      _boxes.settings.put(AppConstants.prefsAdaptiveDifficulty, value);

  /// Rolling list of the last [AppConstants.adaptiveWindow] resolved
  /// outcomes, oldest first. Stored as `ChallengeOutcome.name` strings so
  /// it's trivially human-readable in Hive diagnostics.
  List<ChallengeOutcome> get recentOutcomes {
    final raw = _boxes.settings.get(AppConstants.prefsRecentOutcomes);
    if (raw is! List) return const [];
    return raw
        .whereType<String>()
        .map(_parseOutcome)
        .whereType<ChallengeOutcome>()
        .toList(growable: false);
  }

  Future<void> pushOutcome(ChallengeOutcome outcome) async {
    final existing = recentOutcomes.toList();
    existing.add(outcome);
    while (existing.length > AppConstants.adaptiveWindow) {
      existing.removeAt(0);
    }
    await _boxes.settings.put(
      AppConstants.prefsRecentOutcomes,
      existing.map((e) => e.name).toList(growable: false),
    );
  }

  Future<void> clearRecentOutcomes() =>
      _boxes.settings.put(AppConstants.prefsRecentOutcomes, const <String>[]);

  static ChallengeOutcome? _parseOutcome(String name) {
    for (final value in ChallengeOutcome.values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
