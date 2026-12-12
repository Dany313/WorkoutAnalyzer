import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/logic/log_queries.dart';
import '../../workout/domain/repositories/workout_log_repository.dart';
import '../data/training_repository.dart';
import '../domain/training.dart';

class TrainingState {
  final bool loaded;

  /// Tutti gli allenamenti, dal più vecchio.
  final List<Training> trainings;

  /// L'utente ha scelto "Riprendi" sull'avviso di allenamento dimenticato.
  final bool forgottenDismissed;

  const TrainingState({this.loaded = false, this.trainings = const [], this.forgottenDismissed = false});

  /// Al massimo un allenamento in corso.
  Training? get active => trainings.where((t) => t.isActive).lastOrNull;

  Training? byId(String id) => trainings.where((t) => t.id == id).firstOrNull;

  /// Terminati, dal più recente.
  List<Training> get finished => trainings.where((t) => !t.isActive).toList().reversed.toList();

  TrainingState copyWith({bool? loaded, List<Training>? trainings, bool? forgottenDismissed}) => TrainingState(
        loaded: loaded ?? this.loaded,
        trainings: trainings ?? this.trainings,
        forgottenDismissed: forgottenDismissed ?? this.forgottenDismissed,
      );
}

/// Allenamento in corso e allenamenti passati (FR-05).
class TrainingCubit extends Cubit<TrainingState> {
  final TrainingRepository repository;
  final WorkoutLogRepository logs;
  final DateTime Function() clock;

  TrainingCubit({required this.repository, required this.logs, DateTime Function()? clock})
      : clock = clock ?? DateTime.now,
        super(const TrainingState());

  Future<void> load() async {
    try {
      emit(state.copyWith(loaded: true, trainings: await repository.getAll()));
    } catch (_) {
      emit(state.copyWith(loaded: true));
    }
  }

  Future<void> _save(Training t) async {
    await repository.save(t);
    emit(state.copyWith(trainings: [...state.trainings.where((o) => o.id != t.id), t]
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt))));
  }

  /// Inizia un allenamento; un eventuale altro in corso viene terminato.
  Future<Training> start({
    required String planId,
    required String sessionId,
    required String sessionName,
    bool auto = false,
    List<WorkoutLog> currentLogs = const [],
  }) async {
    final other = state.active;
    if (other != null) await finish(other, currentLogs);
    final t = Training(
      id: const Uuid().v4(),
      planId: planId,
      sessionId: sessionId,
      sessionName: sessionName,
      startedAt: clock(),
      autoStarted: auto,
    );
    await _save(t);
    emit(state.copyWith(forgottenDismissed: false));
    return t;
  }

  /// Collega una registrazione appena salvata all'allenamento della sua seduta,
  /// avviandolo se non c'è (§5.8). Le registrazioni di altri giorni restano sciolte.
  Future<WorkoutLog> attach(WorkoutLog log, {required String sessionName, List<WorkoutLog> currentLogs = const []}) async {
    if (log.trainingId != null) return log;
    final now = clock();
    if (dayOf(log.date) != dayOf(now)) return log;
    var active = state.active;
    if (active != null && active.sessionId != log.sessionId) return log;
    active ??= await start(
      planId: log.planId,
      sessionId: log.sessionId,
      sessionName: sessionName,
      auto: true,
      currentLogs: currentLogs,
    );
    return log.copyWith(trainingId: active.id);
  }

  /// Termina: un allenamento senza registrazioni non viene salvato (ritorna null).
  Future<Training?> finish(Training t, List<WorkoutLog> currentLogs, {DateTime? at}) async {
    if (!currentLogs.any((l) => l.trainingId == t.id)) {
      await cancel(t);
      return null;
    }
    final done = t.copyWith(endedAt: at ?? clock());
    await _save(done);
    return done;
  }

  Future<void> cancel(Training t) async {
    await repository.delete(t.id);
    emit(state.copyWith(trainings: state.trainings.where((o) => o.id != t.id).toList()));
  }

  /// Sensazione e nota dal riepilogo.
  Future<void> update(Training t) => _save(t);

  void dismissForgotten() => emit(state.copyWith(forgottenDismissed: true));

  /// Elimina l'allenamento; con [withLogs] anche le sue registrazioni,
  /// altrimenti queste restano nello storico, sciolte.
  Future<void> delete(Training t, List<WorkoutLog> currentLogs, {required bool withLogs}) async {
    for (final l in currentLogs.where((l) => l.trainingId == t.id)) {
      if (withLogs) {
        await logs.deleteLog(l.id);
      } else {
        await logs.saveLog(l.copyWith(trainingId: null));
      }
    }
    await cancel(t);
  }
}
