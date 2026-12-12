import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/library/domain/catalog.dart';
import 'package:workout_analyzer/features/library/domain/exercise_definition.dart';
import 'package:workout_analyzer/features/library/domain/library_logic.dart';
import 'package:workout_analyzer/features/workout/domain/entities/exercise.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import 'package:workout_analyzer/features/workout/domain/logic/log_queries.dart';
import 'package:workout_analyzer/features/workout/domain/logic/workout_stats.dart';
import '../helpers.dart';
import '../widgets/fakes.dart';

WorkoutPlan planWith(List<Exercise> exercises, {String id = 'p1'}) => WorkoutPlan(id: id, name: 'P', sessions: [
      WorkoutSession(id: 's1', name: 'A', items: [for (final e in exercises) WorkoutItem.single(exercise: e)])
    ]);

Iterable<Exercise> exercisesOf(List<WorkoutPlan> plans) => allExercises(plans);

void main() {
  group('ricerca', () {
    test('senza distinzione di maiuscole, accenti e spazi', () {
      expect(searchKey('  Pàncà   PIANA '), 'panca piana');
    });

    test('prima chi inizia con il testo, poi chi lo contiene, poi gli alias', () {
      final names = searchDefinitions(testCatalog, 'pan').map((d) => d.name);
      expect(names, ['Panca inclinata con manubri', 'Panca piana con bilanciere']);
      expect(searchDefinitions(testCatalog, 'bilanciere').map((d) => d.id), ['seed.bench', 'seed.squat']);
      expect(searchDefinitions(testCatalog, 'BENCH').single.id, 'seed.bench');
      expect(searchDefinitions(testCatalog, 'piana panca').single.id, 'seed.bench');
      expect(searchDefinitions(testCatalog, ''), isEmpty);
      expect(searchDefinitions(testCatalog, 'zzz'), isEmpty);
    });

    test('usati di recente: dal più recente, massimo 8', () {
      final defs = [for (var i = 0; i < 10; i++) ExerciseDefinition(id: 'd$i', name: 'E$i')];
      final logs = [
        for (var i = 0; i < 10; i++) log(DateTime(2026, 12, 1 + i), [(8, 50, null)]).copyWith(definitionId: 'd$i'),
      ];
      final recent = recentDefinitions(defs, logs);
      expect(recent, hasLength(8));
      expect(recent.first.id, 'd9');
    });
  });

  group('doppioni', () {
    test('nomi molto simili o uno contenuto nell\'altro', () {
      expect(looksLikeDuplicate('Panca piana', 'Panca piana bilanciere'), isTrue);
      expect(looksLikeDuplicate('Panca pianna', 'Panca piana'), isTrue);
      expect(looksLikeDuplicate('Squat', 'Stacco'), isFalse);
      expect(looksLikeDuplicate('Curl', 'Leg curl sdraiato'), isTrue);
      expect(looksLikeDuplicate('Dip', 'Dip su panca'), isFalse, reason: 'nomi troppo corti');
    });

    test('solo tra esercizi in uso, almeno uno personale, escluse le coppie già scartate', () {
      const a = ExerciseDefinition(id: 'custom.a', name: 'Panca piana', isCustom: true);
      const b = ExerciseDefinition(id: 'custom.b', name: 'Panca piana bilanciere', isCustom: true);
      const c = ExerciseDefinition(id: 'custom.c', name: 'Panca pianna', isCustom: true);
      final defs = [a, b, c];
      expect(findDuplicates(defs, inUse: {'custom.a', 'custom.b'}), [(a, b)]);
      expect(findDuplicates(defs, inUse: {'custom.a', 'custom.b'}, dismissed: {pairKey('custom.b', 'custom.a')}),
          isEmpty);
    });
  });

  group('collegamento alla libreria', () {
    var n = 0;
    String newId() => 'custom.${++n}';
    setUp(() => n = 0);

    test('stesso nome → stessa definizione, come lo storico di prima', () {
      final plans = [
        planWith([exercise(id: 'e1', name: 'Croci'), exercise(id: 'e2', name: 'croci ')]),
        planWith([exercise(id: 'e3', name: 'Croci')], id: 'p2'),
      ];
      final r = planLinks(definitions: testCatalog, plans: plans, logs: [], newId: newId);
      expect(r.definitions.map((d) => (d.id, d.name, d.isCustom)), [('custom.1', 'Croci', true)]);
      expect(exercisesOf(r.changedPlans).map((e) => e.definitionId).toSet(), {'custom.1'});
    });

    test('nome uguale a un alias del catalogo: la voce prende il nome dell\'utente', () {
      final r = planLinks(
          definitions: testCatalog, plans: [planWith([exercise(id: 'e1', name: 'Bench press')])], logs: [], newId: newId);
      final adopted = r.definitions.single;
      expect(adopted.id, 'seed.bench');
      expect(adopted.name, 'Bench press');
      expect(adopted.aliases, contains('Panca piana con bilanciere'));
      expect(adopted.primaryMuscle, MuscleGroup.petto);
      expect(exercisesOf(r.changedPlans).single.name, 'Bench press', reason: 'in scheda non cambia nulla');
    });

    test('due nomi diversi non vengono uniti, nemmeno tramite alias', () {
      final seed = testCatalog.first.copyWith(aliases: ['bench press', 'panca piana']);
      final r = planLinks(
        definitions: [seed],
        plans: [planWith([exercise(id: 'e1', name: 'Bench press'), exercise(id: 'e2', name: 'Panca piana')])],
        logs: [],
        newId: newId,
      );
      final ids = exercisesOf(r.changedPlans).map((e) => e.definitionId).toList();
      expect(ids, ['seed.bench', 'custom.1']);
    });

    test('storico: stessa scheda e stesso nome; nomi cambiati in passato restano separati', () {
      final plans = [planWith([exercise(id: 'e1', name: 'Panca piana')])];
      final logs = [
        log(DateTime(2026, 12, 1), [(8, 60, null)], id: 'l1', exerciseId: 'e1'),
        log(DateTime(2026, 11, 1), [(8, 50, null)], id: 'l2', exerciseId: 'e1', name: 'Panca'),
        log(DateTime(2026, 10, 1), [(8, 40, null)], id: 'l3', exerciseId: 'gone', name: 'panca piana'),
      ];
      final r = planLinks(definitions: [], plans: plans, logs: logs, newId: newId);
      expect(r.logLinks, {'l1': 'custom.1', 'l2': 'custom.2', 'l3': 'custom.1'});
    });

    test('lo storico resta identico a prima (stessi gruppi, stessi riassunti)', () {
      final plans = [planWith([exercise(id: 'e1', name: 'Panca piana'), exercise(id: 'e2', name: 'Squat')])];
      final logs = [
        for (var d = 1; d <= 6; d++) ...[
          log(DateTime(2026, 11, d), [(8, 60.0 + d, 8)], id: 'b$d', exerciseId: 'e1'),
          log(DateTime(2026, 11, d), [(5, 100.0 + d, null)], id: 's$d', exerciseId: 'e2', name: 'Squat'),
        ],
        log(DateTime(2026, 10, 1), [(10, 20, null)], id: 'old', exerciseId: 'x', name: 'Panca'),
      ];
      final r = planLinks(definitions: testCatalog, plans: plans, logs: logs, newId: newId);
      final linked = [for (final l in logs) l.copyWith(definitionId: r.logLinks[l.id])];
      final before = summarizeExercises(logs).map((s) => (s.name, s.logs.length, s.progression));
      final after = summarizeExercises(linked).map((s) => (s.name, s.logs.length, s.progression));
      expect(after, before);
      final squat = exercisesOf(r.changedPlans).last;
      expect(squat.definitionId, 'seed.squat');
      expect(logsForExercise(linked, squat.name, definitionId: squat.definitionId), hasLength(6));
    });

    test('ripetere il collegamento non cambia nulla', () {
      final plans = [planWith([exercise(id: 'e1', name: 'Croci')])];
      final logs = [log(DateTime(2026, 12, 1), [(8, 10, null)], id: 'l1', exerciseId: 'e1', name: 'Croci')];
      final r = planLinks(definitions: testCatalog, plans: plans, logs: logs, newId: newId);
      final again = planLinks(
        definitions: [...testCatalog, ...r.definitions],
        plans: r.changedPlans,
        logs: [for (final l in logs) l.copyWith(definitionId: r.logLinks[l.id])],
        newId: newId,
      );
      expect(again.isEmpty, isTrue);
    });

    test('definizioni sconosciute (scheda importata da un altro telefono) vengono ricollegate', () {
      final imported = exercise(id: 'e1', name: 'Squat').copyWith(definitionId: 'custom.altro-telefono');
      final r = planLinks(definitions: testCatalog, plans: [planWith([imported])], logs: [], newId: newId);
      expect(exercisesOf(r.changedPlans).single.definitionId, 'seed.squat');
    });
  });

  test('rinomina ovunque: schede, storico e vecchio nome come alias', () {
    const def = ExerciseDefinition(id: 'custom.1', name: 'Panca pianna', isCustom: true);
    final plans = [
      planWith([exercise(id: 'e1', name: 'Panca pianna').copyWith(definitionId: 'custom.1'), exercise(id: 'e2')]),
    ];
    final logs = [
      log(DateTime(2026, 12, 1), [(8, 60, null)], id: 'l1', name: 'Panca pianna').copyWith(definitionId: 'custom.1'),
      log(DateTime(2026, 12, 2), [(8, 60, null)], id: 'l2', name: 'Altro').copyWith(definitionId: 'custom.2'),
    ];
    final (renamed, changedPlans, changedLogs) = renameEverywhere(def, ' Panca  piana ', plans, logs);
    expect(renamed.name, 'Panca piana');
    expect(renamed.aliases, ['Panca pianna']);
    expect(exercisesOf(changedPlans).map((e) => e.name), ['Panca piana', 'Panca piana']);
    expect(changedLogs.map((l) => (l.id, l.exerciseName)), [('l1', 'Panca piana')]);
  });

  group('catalogo iniziale', () {
    final catalog = parseCatalog(File('assets/exercises_it.json').readAsStringSync());

    test('circa 80 esercizi con id seed.* stabili e muscolo principale', () {
      expect(catalog.length, greaterThanOrEqualTo(75));
      expect(catalog.every((d) => d.id.startsWith('seed.') && !d.isCustom && d.primaryMuscle != null), isTrue);
      expect(catalog.map((d) => d.id).toSet(), hasLength(catalog.length));
    });

    test('nessun nome o alias ripetuto (il collegamento automatico sarebbe ambiguo)', () {
      final keys = <String, String>{};
      for (final d in catalog) {
        for (final k in [d.name, ...d.aliases].map(linkKey)) {
          expect(keys[k], anyOf(isNull, d.id), reason: '"$k" in ${keys[k]} e ${d.id}');
          keys[k] = d.id;
        }
      }
    });

    test('le voci già presenti non vengono riaggiunte (le modifiche dell\'utente vincono)', () {
      final mine = catalog.first.copyWith(name: 'La mia panca');
      final missing = missingSeeds([mine], catalog);
      expect(missing, hasLength(catalog.length - 1));
      expect(missing.any((d) => d.id == mine.id), isFalse);
    });
  });
}
