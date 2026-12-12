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

  /// Tutte le definizioni, comprese quelle archiviate (servono allo storico).
  final List<ExerciseDefinition> all;
  final Set<String> dismissedPairs;
  final String? error;

  LibraryState({this.loaded = false, this.all = const [], this.dismissedPairs = const {}, this.error})
      : byId = {for (final d in all) d.id: d},
        definitions = visibleDefinitions(all);

  final Map<String, ExerciseDefinition> byId;

  /// Esercizi visibili in libreria.
  final List<ExerciseDefinition> definitions;

  LibraryState copyWith({bool? loaded, List<ExerciseDefinition>? all, Set<String>? dismissedPairs, String? error}) =>
      LibraryState(
        loaded: loaded ?? this.loaded,
        all: all ?? this.all,
        dismissedPairs: dismissedPairs ?? this.dismissedPairs,
        error: error,
      );
}

/// Ciò che serve per annullare un'unione (FR-04 §6.4): le versioni precedenti.
class LibraryUndo {
  final List<ExerciseDefinition> definitions;
  final List<WorkoutPlan> plans;
  final List<WorkoutLog> logs;
  const LibraryUndo(this.definitions, this.plans, this.logs);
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
      if (!await library.isDone('plan_settings')) {
        final (allPlans, _) = await _data();
        final adopted = adoptPlanSettings(await library.getAll(), allPlans);
        if (adopted.isNotEmpty) await library.apply(definitions: adopted);
        await library.markDone('plan_settings');
        await load();
      }
    } catch (e, st) {
      debugPrint('Libreria esercizi: $e\n$st');
      emit(state.copyWith(loaded: true, error: e.toString()));
    }
  }

  Future<void> load() async {
    try {
      final all = await library.getAll();
      final dismissed = await library.dismissedPairs();
      emit(LibraryState(loaded: true, all: all, dismissedPairs: dismissed));
    } catch (e) {
      debugPrint('Libreria esercizi: $e');
      emit(state.copyWith(loaded: true, error: e.toString()));
    }
  }

  Future<(List<WorkoutPlan>, List<WorkoutLog>)> _data() async => (
        (await plans.getWorkoutPlans()).getOrElse(() => throw StateError('schede non leggibili')),
        (await logs.getAllLogs()).getOrElse(() => throw StateError('storico non leggibile')),
      );

  /// Collega ciò che non è ancora collegato (dati vecchi, schede importate,
  /// backup ripristinati). Restituisce true se schede o storico sono cambiati.
  Future<bool> linkAll({Map<String, MuscleGroup> muscleHints = const {}}) async {
    final (allPlans, allLogs) = await _data();
    final result =
        planLinks(definitions: await library.getAll(), plans: allPlans, logs: allLogs, muscleHints: muscleHints);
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
    // Un esercizio eliminato con lo stesso nome torna in libreria con il suo storico.
    final key = linkKey(name);
    final deleted = state.all.where((d) => d.archived && d.mergedInto == null && linkKey(d.name) == key).firstOrNull;
    if (deleted != null) {
      final restored = deleted.copyWith(
        archived: false,
        primaryMuscle: primaryMuscle ?? deleted.primaryMuscle,
        secondaryMuscles: secondaryMuscles.isEmpty ? deleted.secondaryMuscles : secondaryMuscles,
        equipment: equipment ?? deleted.equipment,
      );
      await update(restored);
      return restored;
    }
    final def = ExerciseDefinition(
      id: 'custom.${const Uuid().v4()}',
      name: name.trim().replaceAll(RegExp(r'\s+'), ' '),
      primaryMuscle: primaryMuscle,
      secondaryMuscles: secondaryMuscles,
      equipment: equipment,
      isCustom: true,
    );
    await library.apply(definitions: [def]);
    emit(state.copyWith(all: [...state.all, def]));
    return def;
  }

  /// Muscoli, attrezzo e altre proprietà (non il nome: vedi [rename]).
  Future<void> update(ExerciseDefinition def) async {
    await library.apply(definitions: [def]);
    emit(state.copyWith(all: [for (final d in state.all) d.id == def.id ? def : d]));
  }

  /// Toglie l'esercizio dalla libreria (solo se non è in nessuna scheda).
  /// Lo storico resta e l'esercizio torna se lo si ricrea con lo stesso nome.
  Future<bool> delete(String id) async {
    final def = state.byId[id];
    if (def == null) return false;
    final (allPlans, _) = await _data();
    if (isInAnyPlan(allPlans, id)) return false;
    await update(def.copyWith(archived: true));
    return true;
  }

  /// Unisce [fromId] in [intoId] in un'unica transazione.
  /// Chi la chiama deve poi ricaricare schede e storico.
  Future<LibraryUndo?> merge(String fromId, String intoId) async {
    final from = state.byId[fromId], into = state.byId[intoId];
    if (from == null || into == null || fromId == intoId) return null;
    final (allPlans, allLogs) = await _data();
    final r = mergeEverywhere(from, into, allPlans, allLogs);
    final planIds = {for (final p in r.plans) p.id};
    final logIds = {for (final l in r.logs) l.id};
    final undo = LibraryUndo(
      [from, into],
      [for (final p in allPlans) if (planIds.contains(p.id)) p],
      [for (final l in allLogs) if (logIds.contains(l.id)) l],
    );
    await library.apply(definitions: [r.into, r.from], plans: r.plans, logs: r.logs);
    await load();
    return undo;
  }

  Future<void> undo(LibraryUndo undo) async {
    await library.apply(definitions: undo.definitions, plans: undo.plans, logs: undo.logs);
    await load();
  }

  /// "No, sono diversi": la coppia non viene più proposta.
  Future<void> dismissDuplicate(String a, String b) async {
    final pairs = {...state.dismissedPairs, pairKey(a, b)};
    emit(state.copyWith(dismissedPairs: pairs));
    await library.saveDismissedPairs(pairs);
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
