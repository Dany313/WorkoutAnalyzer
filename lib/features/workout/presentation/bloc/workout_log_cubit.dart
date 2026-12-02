import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/workout_log.dart';
import '../../domain/repositories/workout_log_repository.dart';

class WorkoutLogState {
  final bool loading;
  final List<WorkoutLog> logs;
  final String? error;

  const WorkoutLogState({this.loading = false, this.logs = const [], this.error});
}

/// Tiene in memoria tutto lo storico: seduta, esercizio e analisi
/// leggono dallo stesso stato e si aggiornano insieme.
class WorkoutLogCubit extends Cubit<WorkoutLogState> {
  final WorkoutLogRepository repository;

  WorkoutLogCubit({required this.repository}) : super(const WorkoutLogState(loading: true));

  Future<void> load() async {
    emit(WorkoutLogState(loading: true, logs: state.logs));
    final result = await repository.getAllLogs();
    result.fold(
      (failure) => emit(WorkoutLogState(logs: state.logs, error: failure.message)),
      (logs) => emit(WorkoutLogState(logs: logs)),
    );
  }

  /// Salva (o aggiorna) una registrazione. Ritorna false in caso di errore.
  Future<bool> save(WorkoutLog log) async {
    final result = await repository.saveLog(log);
    return result.fold(
      (failure) {
        emit(WorkoutLogState(logs: state.logs, error: failure.message));
        return false;
      },
      (_) {
        emit(WorkoutLogState(logs: [...state.logs.where((l) => l.id != log.id), log]));
        return true;
      },
    );
  }

  Future<bool> delete(String id) async {
    final result = await repository.deleteLog(id);
    return result.fold(
      (failure) {
        emit(WorkoutLogState(logs: state.logs, error: failure.message));
        return false;
      },
      (_) {
        emit(WorkoutLogState(logs: state.logs.where((l) => l.id != id).toList()));
        return true;
      },
    );
  }
}
