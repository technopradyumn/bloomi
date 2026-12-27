import 'dart:async';
import 'dart:math' as math;

import 'package:bloomi/features/exercise/domain/entities/exercise_entities.dart';
import 'package:bloomi/features/exercise/domain/repositories/exercise_session_store.dart';
import 'package:bloomi/features/exercise/domain/services/calorie_estimator.dart';
import 'package:bloomi/features/exercise/domain/services/session_clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'workout_session_event.dart';
part 'workout_session_state.dart';

/// Pure Dart guided-exercise state machine driven by an injectable monotonic
/// [SessionClock]. Never imports `flutter_scene`.
class WorkoutSessionBloc
    extends Bloc<WorkoutSessionEvent, WorkoutSessionState> {
  WorkoutSessionBloc({
    SessionClock? clock,
    this._sessionStore,
    this._workoutLogger,
    this.tickInterval = const Duration(milliseconds: 50),
    this.autoStartTicker = true,
  })  : _clock = clock ?? MonotonicSessionClock(),
        super(const WorkoutSessionState()) {
    on<WorkoutSessionStarted>(_onStarted);
    on<WorkoutSessionResumedFromSnapshot>(_onResumedFromSnapshot);
    on<WorkoutSessionTicked>(_onTicked);
    on<WorkoutSessionPauseToggled>(_onPauseToggled);
    on<WorkoutSessionPaused>(_onPaused);
    on<WorkoutSessionResumed>(_onResumed);
    on<WorkoutSessionBackgrounded>(_onBackgrounded);
    on<WorkoutSessionNextPressed>(_onNextPressed);
    on<WorkoutSessionPreviousPressed>(_onPreviousPressed);
    on<WorkoutSessionRestarted>(_onRestarted);
    on<WorkoutSessionRestSkipped>(_onRestSkipped);
    on<WorkoutSessionRestExtended>(_onRestExtended);
    on<WorkoutSessionRestDurationChanged>(_onRestDurationChanged);
    on<WorkoutSessionWeightUpdated>(_onWeightUpdated);
    on<WorkoutSessionSoundToggled>(_onSoundToggled);
    on<WorkoutSessionEnded>(_onEnded);
    on<WorkoutSessionClosed>(_onClosed);
  }

  static const int getReadyDurationSeconds = 5;
  static const int minRestDurationSeconds = 10;
  static const int maxRestDurationSeconds = 90;
  static const int minActiveSecondsToLogEarly = 60;
  static const String guidedWorkoutSource = 'guided_exercise';

  final SessionClock _clock;
  final ExerciseSessionStore? _sessionStore;
  final GuidedWorkoutLogger? _workoutLogger;
  final Duration tickInterval;
  final bool autoStartTicker;

  Timer? _ticker;
  Duration? _lastTickAt;
  bool _logInFlight = false;

  void _startTicker() {
    if (!autoStartTicker) return;
    _ticker?.cancel();
    _ticker = Timer.periodic(tickInterval, (_) {
      if (!isClosed) add(const WorkoutSessionTicked());
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  int _clampRest(int seconds) =>
      seconds.clamp(minRestDurationSeconds, maxRestDurationSeconds);

  Future<void> _persistSnapshot(WorkoutSessionState s) async {
    final store = _sessionStore;
    if (store == null) return;
    if (s.phase == WorkoutSessionPhase.idle ||
        s.phase == WorkoutSessionPhase.completed) {
      await store.clearSnapshot();
      return;
    }
    await store.saveSnapshot(s.toSnapshot(_clock.epochMs));
  }

  Future<bool> _logWorkoutIfEligible(
    WorkoutSessionState s, {
    required bool isCompleted,
  }) async {
    if (s.hasLoggedWorkout || _logInFlight) return s.hasLoggedWorkout;
    final logger = _workoutLogger;
    if (logger == null) return false;

    final eligible = isCompleted
        ? s.totalActiveSeconds > 0
        : s.totalActiveSeconds >= minActiveSecondsToLogEarly;
    if (!eligible) return false;

    _logInFlight = true;
    try {
      final durationMinutes = math.max(1, (s.totalActiveSeconds / 60.0).round());
      final calories = s.estimatedCalories;
      await logger(
        type: s.workoutTitle,
        durationMinutes: durationMinutes,
        calories: calories,
        recordedAt: DateTime.fromMillisecondsSinceEpoch(_clock.epochMs),
        source: guidedWorkoutSource,
      );
      return true;
    } finally {
      _logInFlight = false;
    }
  }

  Future<void> _onStarted(
    WorkoutSessionStarted event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    if (event.exercises.isEmpty) return;

    final clampedRest = _clampRest(event.restDurationSeconds);
    _lastTickAt = _clock.now;

    final nextState = WorkoutSessionState(
      sessionId:
          event.sessionId ?? 'gs_${_clock.epochMs}_${event.exercises.length}',
      workoutTitle: event.workoutTitle,
      exercises: List<Exercise>.unmodifiable(event.exercises),
      currentIndex: 0,
      phase: WorkoutSessionPhase.getReady,
      isPaused: false,
      phaseElapsedSeconds: 0.0,
      phaseDurationSeconds: getReadyDurationSeconds.toDouble(),
      totalActiveSeconds: 0.0,
      weightedMetActiveSum: 0.0,
      restDurationSeconds: clampedRest,
      completedCount: 0,
      weightKg: event.weightKg,
      soundEnabled: state.soundEnabled,
      hasLoggedWorkout: false,
    );

    emit(nextState);
    await _persistSnapshot(nextState);
    _startTicker();
  }

  Future<void> _onResumedFromSnapshot(
    WorkoutSessionResumedFromSnapshot event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    final snap = event.snapshot;
    final exercises = snap.exerciseIds
        .map((id) => event.catalogById[id])
        .whereType<Exercise>()
        .toList();
    if (exercises.isEmpty) return;

    final safeIdx = snap.currentIndex.clamp(0, exercises.length - 1);
    final nextState = WorkoutSessionState(
      sessionId: snap.sessionId,
      workoutTitle: snap.workoutTitle,
      exercises: List<Exercise>.unmodifiable(exercises),
      currentIndex: safeIdx,
      phase: snap.phase,
      isPaused: true, // Always offer resume in paused state
      phaseElapsedSeconds: snap.phaseElapsedSeconds,
      phaseDurationSeconds: snap.phaseDurationSeconds,
      totalActiveSeconds: snap.totalActiveSeconds,
      weightedMetActiveSum: snap.weightedMetActiveSum,
      restDurationSeconds: _clampRest(snap.restDurationSeconds),
      completedCount: snap.completedCount,
      weightKg: event.weightKg,
      soundEnabled: state.soundEnabled,
      hasLoggedWorkout: snap.hasLoggedWorkout,
    );

    _lastTickAt = null;
    _stopTicker();
    emit(nextState);
  }

  Future<void> _onTicked(
    WorkoutSessionTicked event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    if (!state.isRunning) {
      _lastTickAt = _clock.now;
      return;
    }

    final now = _clock.now;
    final prev = _lastTickAt ?? now;
    _lastTickAt = now;

    final deltaSec = (now - prev).inMicroseconds / 1e6;
    if (deltaSec <= 0) return;

    var phase = state.phase;
    var index = state.currentIndex;
    var phaseElapsed = state.phaseElapsedSeconds + deltaSec;
    var phaseDuration = state.phaseDurationSeconds;
    var totalActive = state.totalActiveSeconds;
    var metSum = state.weightedMetActiveSum;
    var completedCount = state.completedCount;
    var hasLogged = state.hasLoggedWorkout;
    int? lastBeep = state.lastBeepSecond;

    var remainingBudget = deltaSec;
    var safetyCounter = 0;

    // Account for active time and transition cleanly across phases even if the
    // clock jumps forward past multiple phases.
    while (remainingBudget >= 0 && safetyCounter < 16) {
      safetyCounter++;
      final stepStartElapsed =
          phaseElapsed - remainingBudget; // elapsed before this jump
      final timeToPhaseEnd = phaseDuration - stepStartElapsed;

      if (phase == WorkoutSessionPhase.exercising) {
        final activeSlice =
            timeToPhaseEnd > 0 ? math.min(remainingBudget, timeToPhaseEnd) : 0.0;
        if (activeSlice > 0) {
          totalActive += activeSlice;
          final ex = state.exercises[index];
          metSum += ex.met * activeSlice;
        }
      }

      if (phaseElapsed < phaseDuration) {
        // Still inside current phase
        if (phase == WorkoutSessionPhase.resting && state.soundEnabled) {
          final remWhole = (phaseDuration - phaseElapsed).ceil();
          if (remWhole >= 1 && remWhole <= 3) {
            lastBeep = remWhole;
          }
        }
        break;
      }

      final overflow = phaseElapsed - phaseDuration;
      if (phase == WorkoutSessionPhase.getReady) {
        phase = WorkoutSessionPhase.exercising;
        phaseDuration = state.exercises[index].targetDurationSeconds;
        phaseElapsed = overflow;
        remainingBudget = overflow;
        lastBeep = null;
      } else if (phase == WorkoutSessionPhase.exercising) {
        completedCount = math.max(completedCount, index + 1);
        final isLast = index >= state.exercises.length - 1;
        if (isLast) {
          phase = WorkoutSessionPhase.completed;
          phaseElapsed = phaseDuration;
          lastBeep = null;
          _stopTicker();
          break;
        }
        phase = WorkoutSessionPhase.resting;
        phaseDuration = state.restDurationSeconds.toDouble();
        phaseElapsed = overflow;
        remainingBudget = overflow;
        lastBeep = null;
      } else if (phase == WorkoutSessionPhase.resting) {
        index += 1;
        phase = WorkoutSessionPhase.exercising;
        phaseDuration = state.exercises[index].targetDurationSeconds;
        phaseElapsed = overflow;
        remainingBudget = overflow;
        lastBeep = null;
      } else {
        break;
      }
    }

    var nextState = state.copyWith(
      currentIndex: index,
      phase: phase,
      phaseElapsedSeconds: phaseElapsed,
      phaseDurationSeconds: phaseDuration,
      totalActiveSeconds: totalActive,
      weightedMetActiveSum: metSum,
      completedCount: completedCount,
      lastBeepSecond: lastBeep,
      clearLastBeep: lastBeep == null,
    );

    if (phase == WorkoutSessionPhase.completed) {
      final logged = await _logWorkoutIfEligible(nextState, isCompleted: true);
      if (logged && !hasLogged) {
        hasLogged = true;
        nextState = nextState.copyWith(hasLoggedWorkout: true);
      }
      await _persistSnapshot(nextState);
    } else if (phase != state.phase || index != state.currentIndex) {
      await _persistSnapshot(nextState);
    }

    emit(nextState);
  }

  Future<void> _onPauseToggled(
    WorkoutSessionPauseToggled event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    if (state.isPaused) {
      await _onResumed(const WorkoutSessionResumed(), emit);
    } else {
      await _onPaused(const WorkoutSessionPaused(), emit);
    }
  }

  Future<void> _onPaused(
    WorkoutSessionPaused event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    if (state.phase == WorkoutSessionPhase.idle ||
        state.phase == WorkoutSessionPhase.completed ||
        state.isPaused) {
      return;
    }
    _stopTicker();
    _lastTickAt = null;
    final nextState = state.copyWith(isPaused: true);
    emit(nextState);
    await _persistSnapshot(nextState);
  }

  Future<void> _onResumed(
    WorkoutSessionResumed event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    if (state.phase == WorkoutSessionPhase.idle ||
        state.phase == WorkoutSessionPhase.completed ||
        !state.isPaused) {
      return;
    }
    _lastTickAt = _clock.now;
    final nextState = state.copyWith(isPaused: false);
    emit(nextState);
    _startTicker();
    await _persistSnapshot(nextState);
  }

  Future<void> _onBackgrounded(
    WorkoutSessionBackgrounded event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    // Auto-pause on app background/interruption; never auto-resume.
    await _onPaused(const WorkoutSessionPaused(), emit);
  }

  Future<void> _onNextPressed(
    WorkoutSessionNextPressed event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    if (state.exercises.isEmpty ||
        state.phase == WorkoutSessionPhase.idle ||
        state.phase == WorkoutSessionPhase.completed) {
      return;
    }

    final isLast = state.currentIndex >= state.exercises.length - 1;
    if (isLast) {
      _stopTicker();
      _lastTickAt = null;
      var completed = state.copyWith(
        phase: WorkoutSessionPhase.completed,
        isPaused: false,
        phaseElapsedSeconds: state.phaseDurationSeconds,
        completedCount: math.max(state.completedCount, state.exercises.length),
        clearLastBeep: true,
      );
      final logged = await _logWorkoutIfEligible(completed, isCompleted: true);
      if (logged) {
        completed = completed.copyWith(hasLoggedWorkout: true);
      }
      emit(completed);
      await _persistSnapshot(completed);
      return;
    }

    final nextIdx = state.currentIndex + 1;
    final nextEx = state.exercises[nextIdx];
    _lastTickAt = _clock.now;
    final nextState = state.copyWith(
      currentIndex: nextIdx,
      phase: WorkoutSessionPhase.exercising,
      phaseElapsedSeconds: 0.0,
      phaseDurationSeconds: nextEx.targetDurationSeconds,
      clearLastBeep: true,
    );
    emit(nextState);
    await _persistSnapshot(nextState);
  }

  Future<void> _onPreviousPressed(
    WorkoutSessionPreviousPressed event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    if (state.exercises.isEmpty ||
        state.phase == WorkoutSessionPhase.idle ||
        state.phase == WorkoutSessionPhase.completed) {
      return;
    }

    final prevIdx = math.max(0, state.currentIndex - 1);
    final prevEx = state.exercises[prevIdx];
    _lastTickAt = _clock.now;
    final nextState = state.copyWith(
      currentIndex: prevIdx,
      phase: WorkoutSessionPhase.exercising,
      phaseElapsedSeconds: 0.0,
      phaseDurationSeconds: prevEx.targetDurationSeconds,
      clearLastBeep: true,
    );
    emit(nextState);
    await _persistSnapshot(nextState);
  }

  Future<void> _onRestarted(
    WorkoutSessionRestarted event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    final ex = state.currentExercise;
    if (ex == null ||
        state.phase == WorkoutSessionPhase.idle ||
        state.phase == WorkoutSessionPhase.completed) {
      return;
    }
    _lastTickAt = _clock.now;
    final nextState = state.copyWith(
      phase: WorkoutSessionPhase.exercising,
      phaseElapsedSeconds: 0.0,
      phaseDurationSeconds: ex.targetDurationSeconds,
      isPaused: false,
      clearLastBeep: true,
    );
    emit(nextState);
    _startTicker();
    await _persistSnapshot(nextState);
  }

  Future<void> _onRestSkipped(
    WorkoutSessionRestSkipped event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    if (state.phase != WorkoutSessionPhase.resting) return;
    await _onNextPressed(const WorkoutSessionNextPressed(), emit);
  }

  Future<void> _onRestExtended(
    WorkoutSessionRestExtended event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    if (state.phase != WorkoutSessionPhase.resting) return;
    final nextState = state.copyWith(
      phaseDurationSeconds: state.phaseDurationSeconds + event.extraSeconds,
      clearLastBeep: true,
    );
    emit(nextState);
    await _persistSnapshot(nextState);
  }

  Future<void> _onRestDurationChanged(
    WorkoutSessionRestDurationChanged event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    final clamped = _clampRest(event.seconds);
    final nextState = state.copyWith(restDurationSeconds: clamped);
    emit(nextState);
    await _persistSnapshot(nextState);
  }

  void _onWeightUpdated(
    WorkoutSessionWeightUpdated event,
    Emitter<WorkoutSessionState> emit,
  ) {
    emit(
      state.copyWith(
        weightKg: event.weightKg,
        clearWeight: event.weightKg == null,
      ),
    );
  }

  void _onSoundToggled(
    WorkoutSessionSoundToggled event,
    Emitter<WorkoutSessionState> emit,
  ) {
    emit(state.copyWith(soundEnabled: !state.soundEnabled));
  }

  Future<void> _onEnded(
    WorkoutSessionEnded event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    _stopTicker();
    _lastTickAt = null;
    if (state.phase == WorkoutSessionPhase.idle) return;

    var nextState = state.copyWith(
      phase: WorkoutSessionPhase.completed,
      isPaused: false,
      clearLastBeep: true,
    );
    final logged = await _logWorkoutIfEligible(nextState, isCompleted: false);
    if (logged) {
      nextState = nextState.copyWith(hasLoggedWorkout: true);
    }
    emit(nextState);
    await _sessionStore?.clearSnapshot();
  }

  Future<void> _onClosed(
    WorkoutSessionClosed event,
    Emitter<WorkoutSessionState> emit,
  ) async {
    _stopTicker();
    _lastTickAt = null;
    if (state.phase != WorkoutSessionPhase.idle &&
        state.phase != WorkoutSessionPhase.completed &&
        state.exercises.isNotEmpty) {
      // Preserve unfinished workout snapshot so Resume Workout card shows
      // on Home & Guided Workouts even after closing early.
      await _persistSnapshot(state);
    } else {
      await _sessionStore?.clearSnapshot();
    }
    emit(const WorkoutSessionState());
  }

  @override
  Future<void> close() {
    _stopTicker();
    return super.close();
  }
}
