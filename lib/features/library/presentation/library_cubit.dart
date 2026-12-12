import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../workout/domain/entities/workout_log.dart';
import '../../workout/domain/entities/workout_plan.dart';
import '../../workout/domain/repositories/workout_log_repository.dart';
import '../../workout/domain/repositories/workout_repository.dart';
import '../data/library_repository.dart';
import '../domain/catalog.dart';
import '../domain/exercise_definition.dart';
import '../domain/library_logic.dart';

class LibraryState {
  final bool loaded;
  final List<ExerciseDefinition> definitions;
  final String? error;

  LibraryState({this.loaded = false, this.definitions = const [], this.error})
      : byId = {for (final d in definitions) d.id: d};

  final Map<String, ExerciseDefinition> byId;
}

/// Libreria degli esercizi: identità stabile, muscoli e attrezzo.
class LibraryCubit extends Cubit<LibraryState> {
  final LibraryRepository library;
  final WorkoutRepository plans;
  final WorkoutLogRepository logs;

  LibraryCubit({required this.library, required this.plans, required this.logs}) : super(LibraryState());

  /// All'avvio: aggiunge le novità del catalogo e collega schede e storico.
  /// Non blocca mai l'app: in caso di errore resta tutto come prima.
  Future<void> start(Future<List<ExerciseDefinition>> Function() catalog) async {
    try {
      final existing = await library.getAll();
      final seeds = missingSeeds(existing, await catalog());
      if (seeds.isNotEmpty) await library.apply(definitions: seeds);
      await linkAll();
    } catch (e, st) {
      debugPrint('Libreria esercizi: $e\n$st');
      emit(LibraryState(loaded: true, definitions: state.definitions, error: e.toString()));
    }
  }

  Future<void> load() async {
    try {
      emit(LibraryState(loaded: true, definitions: await library.getAll()));
    } catch (e) {
      emit(LibraryState(loaded: true, definitions: state.definitions, error: e.toString()));
    }
  }

  Future<(List<WorkoutPlan>, List<WorkoutLog>)> _data() async => (
        (await plans.getWorkoutPlans()).getOrElse(() => throw StateError('schede non leggibili')),
        (await logs.getAllLogs()).getOrElse(() => throw StateError('storico non leggibile')),
      );

  /// Collega ciò che non è ancora collegato (dati vecchi, schede importate,
  /// backup ripristinati). Restituisce true se schede o storico sono cambiati.
  Future<bool> linkAll() async {
    final (allPlans, allLogs) = await _data();
    final result = planLinks(definitions: await library.getAll(), plans: allPlans, logs: allLogs);
    if (!result.isEmpty) {
      await library.apply(
        definitions: result.definitions,
        plans: result.changedPlans,
        logs: [
          for (final l in allLogs)
            if (result.logLinks[l.id] case final id?) l.copyWith(definitionId: id),
        ],
      );
    }
    await load();
    return result.changedPlans.isNotEmpty || result.logLinks.isNotEmpty;
  }

  Future<ExerciseDefinition> create({
    required String name,
    MuscleGroup? primaryMuscle,
    List<MuscleGroup> secondaryMuscles = const [],
    Equipment? equipment,
  }) async {
    final def = ExerciseDefinition(
      id: 'custom.${const Uuid().v4()}',
      name: name.trim().replaceAll(RegExp(r'\s+'), ' '),
      primaryMuscle: primaryMuscle,
      secondaryMuscles: secondaryMuscles,
      equipment: equipment,
      isCustom: true,
    );
    await library.apply(definitions: [def]);
    emit(LibraryState(loaded: true, definitions: [...state.definitions, def]));
    return def;
  }

  /// Rinomina ovunque (libreria, schede, storico): lo storico non si stacca.
  /// Chi la chiama deve poi ricaricare schede e storico.
  Future<void> rename(String id, String newName) async {
    final def = state.byId[id];
    if (def == null || newName.trim().isEmpty) return;
    final (allPlans, allLogs) = await _data();
    final (renamed, changedPlans, changedLogs) = renameEverywhere(def, newName, allPlans, allLogs);
    await library.apply(definitions: [renamed], plans: changedPlans, logs: changedLogs);
    await load();
  }
}
