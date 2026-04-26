import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/telemetry/telemetry.dart';
import '../../../domain/entities/challenge_session.dart';
import '../../../domain/entities/difficulty.dart';
import '../../../domain/entities/user_stats.dart';
import '../../../domain/usecases/consume_token.dart';
import '../../../domain/usecases/record_unlock.dart';
import '../../../domain/usecases/start_challenge.dart';
import '../../../domain/usecases/submit_answer.dart';

enum ChallengePhase { loading, inProgress, resolved }

class ChallengeState extends Equatable {
  const ChallengeState({
    required this.phase,
    required this.remaining,
    this.session,
    this.selectedIndex,
    this.usedToken = false,
    this.canUseToken = false,
    this.tokensRemaining = 0,
    this.difficulty,
    this.effectiveDifficulty,
    this.justUpdatedStats,
  });

  final ChallengePhase phase;
  final Duration remaining;
  final ChallengeSession? session;
  final int? selectedIndex;
  final bool usedToken;
  final bool canUseToken;
  final int tokensRemaining;
  final Difficulty? difficulty;
  final Difficulty? effectiveDifficulty;
  final UserStats? justUpdatedStats;

  factory ChallengeState.loading() => const ChallengeState(
        phase: ChallengePhase.loading,
        remaining: Duration.zero,
      );

  /// `true` when the engine silently picked a different difficulty than
  /// the user-configured one. The UI uses this to show a subtle hint that
  /// MindGate is auto-tuning the challenge.
  bool get wasAutoTuned =>
      difficulty != null &&
      effectiveDifficulty != null &&
      difficulty != effectiveDifficulty;

  ChallengeState copyWith({
    ChallengePhase? phase,
    Duration? remaining,
    ChallengeSession? session,
    int? selectedIndex,
    bool? usedToken,
    bool? canUseToken,
    int? tokensRemaining,
    Difficulty? difficulty,
    Difficulty? effectiveDifficulty,
    UserStats? justUpdatedStats,
  }) =>
      ChallengeState(
        phase: phase ?? this.phase,
        remaining: remaining ?? this.remaining,
        session: session ?? this.session,
        selectedIndex: selectedIndex ?? this.selectedIndex,
        usedToken: usedToken ?? this.usedToken,
        canUseToken: canUseToken ?? this.canUseToken,
        tokensRemaining: tokensRemaining ?? this.tokensRemaining,
        difficulty: difficulty ?? this.difficulty,
        effectiveDifficulty: effectiveDifficulty ?? this.effectiveDifficulty,
        justUpdatedStats: justUpdatedStats ?? this.justUpdatedStats,
      );

  @override
  List<Object?> get props => [
        phase,
        remaining,
        session,
        selectedIndex,
        usedToken,
        canUseToken,
        tokensRemaining,
        difficulty,
        effectiveDifficulty,
        justUpdatedStats,
      ];
}

class ChallengeController extends StateNotifier<ChallengeState> {
  ChallengeController({
    required Ref ref,
    required this.blockedPackage,
  })  : _ref = ref,
        super(ChallengeState.loading()) {
    _bootstrap();
  }

  final Ref _ref;
  final String? blockedPackage;

  Timer? _tick;
  Timer? _autoSubmit;
  DateTime? _deadline;

  /// How long the UI lingers on a selected-but-unsubmitted answer before
  /// auto-resolving it. Keeps the 5-10s budget tight without stealing the
  /// user's "are you sure?" moment.
  static const Duration _autoSubmitDelay = Duration(milliseconds: 260);

  Future<void> _bootstrap() async {
    final settings = _ref.read(settingsLocalProvider);
    final stats = await _ref.read(statsRepositoryProvider).currentStats();
    final userDifficulty = settings.difficulty;
    final effectiveDifficulty =
        _ref.read(adaptiveDifficultyProvider).resolve(
              current: userDifficulty,
              recent: settings.recentOutcomes,
              enabled: settings.adaptiveDifficulty,
            );

    final session = StartChallenge(_ref.read(teaserRepositoryProvider)).call(
      difficulty: effectiveDifficulty,
      blockedPackage: blockedPackage,
    );

    _deadline = DateTime.now().add(session.teaser.timeLimit);
    state = ChallengeState(
      phase: ChallengePhase.inProgress,
      remaining: session.teaser.timeLimit,
      session: session,
      canUseToken: stats.unlockTokens > 0,
      tokensRemaining: stats.unlockTokens,
      difficulty: userDifficulty,
      effectiveDifficulty: effectiveDifficulty,
    );

    _ref.read(telemetryProvider).log(
          ChallengeStartedEvent(
            teaserType: session.teaser.type,
            difficulty: userDifficulty,
            effectiveDifficulty: effectiveDifficulty,
            blockedPackage: blockedPackage,
          ),
        );

    _startTimer();
  }

  void _startTimer() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 120), (_) {
      final deadline = _deadline;
      if (deadline == null) return;
      final remaining = deadline.difference(DateTime.now());
      if (remaining.isNegative || remaining == Duration.zero) {
        _timeOut();
      } else {
        state = state.copyWith(remaining: remaining);
      }
    });
  }

  void selectAnswer(int index) {
    if (state.phase != ChallengePhase.inProgress) return;
    HapticFeedback.selectionClick();
    state = state.copyWith(selectedIndex: index);
    // Auto-submit so the loop stays one tap. The delay gives the chip its
    // pulse animation, the haptic, and — crucially — a short window to
    // self-correct a mistap by tapping a different chip before it fires.
    _autoSubmit?.cancel();
    _autoSubmit = Timer(_autoSubmitDelay, () {
      if (state.phase == ChallengePhase.inProgress &&
          state.selectedIndex == index) {
        submit();
      }
    });
  }

  Future<void> submit() async {
    final session = state.session;
    if (session == null || state.phase != ChallengePhase.inProgress) return;
    if (state.selectedIndex == null) return;

    _tick?.cancel();
    _autoSubmit?.cancel();
    final resolved = const SubmitAnswer().call(
      session,
      selectedIndex: state.selectedIndex,
    );

    await _recordAndFinish(resolved);
  }

  Future<void> _timeOut() async {
    final session = state.session;
    _tick?.cancel();
    _autoSubmit?.cancel();
    if (session == null) return;
    final resolved = const SubmitAnswer().call(
      session,
      selectedIndex: null,
      timedOut: true,
    );
    await _recordAndFinish(resolved);
  }

  Future<void> useTokenAndUnlock() async {
    final session = state.session;
    if (session == null) return;
    final stats = _ref.read(statsRepositoryProvider);
    final tokenResult = await ConsumeUnlockToken(stats).call();
    if (tokenResult.isErr) return;

    _tick?.cancel();
    _autoSubmit?.cancel();
    final resolved = session.copyWith(
      submittedAt: DateTime.now(),
      outcome: ChallengeOutcome.correct,
    );
    final remaining =
        tokenResult.valueOrNull?.unlockTokens ?? state.tokensRemaining;
    _ref.read(telemetryProvider).log(
          TokenConsumedEvent(remaining: remaining),
        );
    await _recordAndFinish(resolved, usedToken: true);
  }

  Future<void> skipWithPenalty() async {
    final session = state.session;
    if (session == null) return;
    _tick?.cancel();
    _autoSubmit?.cancel();
    final resolved = const SubmitAnswer().skip(session);
    await _recordAndFinish(resolved);
  }

  Future<void> _recordAndFinish(
    ChallengeSession resolved, {
    bool usedToken = false,
  }) async {
    final settings = _ref.read(settingsLocalProvider);
    final record = RecordUnlock(
      stats: _ref.read(statsRepositoryProvider),
      blocker: _ref.read(blockerRepositoryProvider),
    );
    final result = await record(
      resolved,
      difficulty: state.effectiveDifficulty ?? settings.difficulty,
      usedToken: usedToken,
    );

    if (!usedToken &&
        (resolved.outcome == ChallengeOutcome.correct ||
            resolved.outcome == ChallengeOutcome.incorrect ||
            resolved.outcome == ChallengeOutcome.timedOut)) {
      await settings.pushOutcome(resolved.outcome);
    }

    final telemetry = _ref.read(telemetryProvider);
    final timeToSolveMs =
        resolved.timeToSolve?.inMilliseconds ??
            resolved.teaser.timeLimit.inMilliseconds;
    telemetry.log(
      ChallengeResolvedEvent(
        outcome: resolved.outcome,
        teaserType: resolved.teaser.type,
        difficulty: resolved.teaser.difficulty,
        timeToSolveMs: timeToSolveMs,
        blockedPackage: blockedPackage,
      ),
    );
    if (resolved.outcome == ChallengeOutcome.correct) {
      telemetry.log(
        UnlockGrantedEvent(
          blockedPackage: blockedPackage,
          usedToken: usedToken,
          wasSkipped: false,
        ),
      );
    } else if (resolved.outcome == ChallengeOutcome.skipped) {
      telemetry.log(
        UnlockGrantedEvent(
          blockedPackage: blockedPackage,
          usedToken: false,
          wasSkipped: true,
        ),
      );
    }

    switch (resolved.outcome) {
      case ChallengeOutcome.correct:
        HapticFeedback.mediumImpact();
        break;
      case ChallengeOutcome.incorrect:
      case ChallengeOutcome.timedOut:
        HapticFeedback.heavyImpact();
        break;
      case ChallengeOutcome.skipped:
        HapticFeedback.lightImpact();
        break;
      case ChallengeOutcome.pending:
        break;
    }

    state = state.copyWith(
      phase: ChallengePhase.resolved,
      session: resolved,
      remaining: Duration.zero,
      usedToken: usedToken,
      justUpdatedStats: result.valueOrNull,
    );
  }

  Future<void> retry() async {
    _tick?.cancel();
    _autoSubmit?.cancel();
    state = ChallengeState.loading();
    await _bootstrap();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _autoSubmit?.cancel();
    super.dispose();
  }
}

/// Parameterized provider; tear-down happens when the page is popped.
final challengeControllerProvider = StateNotifierProvider.autoDispose
    .family<ChallengeController, ChallengeState, String?>((ref, pkg) {
  return ChallengeController(ref: ref, blockedPackage: pkg);
});
