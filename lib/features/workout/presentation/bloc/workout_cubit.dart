import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/workout_repository.dart';
import '../../domain/entities/workout_plan.dart';
import '../../domain/entities/workout_session.dart';
import '../../domain/entities/workout_item.dart';
import 'workout_state.dart';

class WorkoutCubit extends Cubit<WorkoutState> {
  final WorkoutRepository repository;

  WorkoutCubit({required this.repository})
      : super(const WorkoutState.initial());

  WorkoutPlan? planById(String id) =>
      state.maybeWhen(loaded: (plans) => plans.where((p) => p.id == id).firstOrNull, orElse: () => null);

  WorkoutSession? sessionById(String planId, String sessionId) =>
      planById(planId)?.sessions.where((s) => s.id == sessionId).firstOrNull;

  Future<void> loadPlans() async {
    // Dopo il primo caricamento si aggiorna senza passare da "loading":
    // niente sfarfallio e le pagine possono sempre rileggere i dati.
    if (!state.maybeWhen(loaded: (_) => true, orElse: () => false)) emit(const WorkoutState.loading());
    final failureOrPlans = await repository.getWorkoutPlans();

    failureOrPlans.fold(
      (failure) => emit(WorkoutState.error(message: failure.message)),
      (plans) => emit(WorkoutState.loaded(plans: plans)),
    );
  }

  Future<void> savePlan(WorkoutPlan plan) async {
    final failureOrSuccess = await repository.saveWorkoutPlan(plan);
    failureOrSuccess.fold(
      (failure) => emit(WorkoutState.error(message: failure.message)),
      (_) => loadPlans(),
    );
  }

  Future<void> deletePlan(String id) async {
    final failureOrSuccess = await repository.deleteWorkoutPlan(id);
    failureOrSuccess.fold(
      (failure) => emit(WorkoutState.error(message: failure.message)),
      (_) => loadPlans(),
    );
  }

  Future<void> updateSession(String planId, WorkoutSession updatedSession) async {
    state.whenOrNull(
      loaded: (plans) {
        final pIndex = plans.indexWhere((p) => p.id == planId);
        if (pIndex != -1) {
          final plan = plans[pIndex];
          final sIndex = plan.sessions.indexWhere((s) => s.id == updatedSession.id);
          if (sIndex != -1) {
            final newSessions = List<WorkoutSession>.from(plan.sessions);
            newSessions[sIndex] = updatedSession;
            savePlan(plan.copyWith(sessions: newSessions));
          }
        }
      },
    );
  }

  Future<void> updateItem(String planId, String sessionId, WorkoutItem updatedItem, int itemIndex) async {
    state.whenOrNull(
      loaded: (plans) {
        final pIndex = plans.indexWhere((p) => p.id == planId);
        if (pIndex != -1) {
          final plan = plans[pIndex];
          final sIndex = plan.sessions.indexWhere((s) => s.id == sessionId);
          if (sIndex != -1) {
            final session = plan.sessions[sIndex];
            final newItems = List<WorkoutItem>.from(session.items);
            if (itemIndex >= 0 && itemIndex < newItems.length) {
              newItems[itemIndex] = updatedItem;
              final newSession = session.copyWith(items: newItems);
              
              final newSessions = List<WorkoutSession>.from(plan.sessions);
              newSessions[sIndex] = newSession;
              savePlan(plan.copyWith(sessions: newSessions));
            }
          }
        }
      },
    );
  }
}
