import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'rest_timer_platform.dart';

/// Timer di recupero di un esercizio.
class RestTimer {
  final String exerciseId;
  final String exerciseName;
  final DateTime endsAt;

  /// Durata impostata (cresce con +15 s), per la barra di avanzamento.
  final int totalSeconds;

  const RestTimer({
    required this.exerciseId,
    required this.exerciseName,
    required this.endsAt,
    required this.totalSeconds,
  });

  /// Secondi mancanti (arrotondati per eccesso), 0 se finito.
  int remainingSeconds(DateTime now) {
    final ms = endsAt.difference(now).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  bool isFinished(DateTime now) => !now.isBefore(endsAt);

  double progress(DateTime now) =>
      totalSeconds <= 0 ? 1 : (1 - remainingSeconds(now) / totalSeconds).clamp(0.0, 1.0);

  RestTimer copyWith({DateTime? endsAt, int? totalSeconds}) => RestTimer(
        exerciseId: exerciseId,
        exerciseName: exerciseName,
        endsAt: endsAt ?? this.endsAt,
        totalSeconds: totalSeconds ?? this.totalSeconds,
      );
}

class RestTimerState {
  /// Un timer per esercizio: ognuno va per conto suo.
  final Map<String, RestTimer> timers;

  /// Esercizi con la pagina aperta: lì il timer è nella card, non nella barra.
  final Set<String> onScreen;
  final DateTime now;

  const RestTimerState({required this.timers, required this.onScreen, required this.now});

  RestTimer? timerFor(String exerciseId) => timers[exerciseId];

  /// Timer da mostrare nella barra in basso, dal primo che finisce.
  List<RestTimer> get barTimers =>
      timers.values.where((t) => !onScreen.contains(t.exerciseId)).toList()
        ..sort((a, b) => a.endsAt.compareTo(b.endsAt));
}

class RestTimerCubit extends Cubit<RestTimerState> {
  final RestTimerPlatform platform;
  final DateTime Function() clock;

  /// App in primo piano: solo allora avvisa l'app (altrimenti c'è la notifica).
  final bool Function() isForeground;

  /// Dopo quanto un timer finito sparisce da solo.
  static const finishedVisibleFor = Duration(minutes: 1);

  Timer? _ticker;
  final _alerted = <String>{};
  bool _permissionAsked = false;

  RestTimerCubit({required this.platform, DateTime Function()? clock, bool Function()? isForeground})
      : clock = clock ?? DateTime.now,
        isForeground = isForeground ?? _appResumed,
        super(RestTimerState(timers: const {}, onScreen: const {}, now: (clock ?? DateTime.now)()));

  void start(String exerciseId, String exerciseName, int seconds) {
    if (seconds <= 0) return;
    if (!_permissionAsked) {
      _permissionAsked = true;
      platform.requestPermission();
    }
    final now = clock();
    final timer = RestTimer(
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      endsAt: now.add(Duration(seconds: seconds)),
      totalSeconds: seconds,
    );
    _alerted.remove(exerciseId);
    platform.schedule(alarmIdFor(exerciseId), timer.endsAt, exerciseName);
    _emitTimers({...state.timers, exerciseId: timer}, now);
  }

  /// Aggiunge o toglie secondi a un timer in corso.
  void adjust(String exerciseId, int deltaSeconds) {
    final timer = state.timers[exerciseId];
    final now = clock();
    if (timer == null || timer.isFinished(now)) return;
    var endsAt = timer.endsAt.add(Duration(seconds: deltaSeconds));
    if (!endsAt.isAfter(now)) endsAt = now.add(const Duration(seconds: 1));
    final updated = timer.copyWith(
      endsAt: endsAt,
      totalSeconds: deltaSeconds > 0 ? timer.totalSeconds + deltaSeconds : timer.totalSeconds,
    );
    platform.schedule(alarmIdFor(exerciseId), updated.endsAt, timer.exerciseName);
    _emitTimers({...state.timers, exerciseId: updated}, now);
  }

  void stop(String exerciseId) {
    if (!state.timers.containsKey(exerciseId)) return;
    platform.cancel(alarmIdFor(exerciseId));
    _alerted.remove(exerciseId);
    _emitTimers({...state.timers}..remove(exerciseId), clock());
  }

  void setOnScreen(String exerciseId, bool visible) {
    final onScreen = {...state.onScreen};
    visible ? onScreen.add(exerciseId) : onScreen.remove(exerciseId);
    emit(RestTimerState(timers: state.timers, onScreen: onScreen, now: clock()));
  }

  /// Aggiorna il conto alla rovescia (chiamato ogni secondo mentre c'è un timer).
  void tick() {
    final now = clock();
    final timers = {...state.timers};
    for (final t in state.timers.values) {
      if (!t.isFinished(now)) continue;
      if (_alerted.add(t.exerciseId) && isForeground()) platform.alert();
      if (now.difference(t.endsAt) >= finishedVisibleFor) {
        timers.remove(t.exerciseId);
        _alerted.remove(t.exerciseId);
      }
    }
    _emitTimers(timers, now);
  }

  void _emitTimers(Map<String, RestTimer> timers, DateTime now) {
    emit(RestTimerState(timers: Map.unmodifiable(timers), onScreen: state.onScreen, now: now));
    if (timers.isEmpty) {
      _ticker?.cancel();
      _ticker = null;
    } else {
      _ticker ??= Timer.periodic(const Duration(milliseconds: 250), (_) => tick());
    }
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    return super.close();
  }
}

bool _appResumed() => WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
