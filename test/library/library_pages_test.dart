import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/library/domain/exercise_definition.dart';
import 'package:workout_analyzer/features/library/domain/library_logic.dart';
import 'package:workout_analyzer/features/library/presentation/library_cubit.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_log.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/exercise.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/logic/log_queries.dart';
import '../helpers.dart';
import '../widgets/fakes.dart';
import 'exercise_picker_test.dart' show planOf, savedExercises;

const a = ExerciseDefinition(id: 'custom.a', name: 'Panca piana', isCustom: true);
const b = ExerciseDefinition(id: 'custom.b', name: 'Panca piana bilanciere', isCustom: true);

WorkoutLog linked(int day, String id, ExerciseDefinition d, {String exerciseId = 'x'}) =>
    log(DateTime(2026, 12, day), [(8, 60.0 + day, null)], id: id, exerciseId: exerciseId, name: d.name)
        .copyWith(definitionId: d.id);

void main() {
  group('unione e eliminazione (logica)', () {
    test('unire: un solo storico, schede ricollegate, vecchio nome come alias', () {
      final plans = [planOf([exercise(id: 'e1', name: 'Panca piana').copyWith(definitionId: a.id)])];
      final logs = [linked(1, 'l1', a), linked(2, 'l2', b)];
      final r = mergeEverywhere(a, b, plans, logs);
      expect(r.into.aliases, ['Panca piana']);
      expect((r.from.archived, r.from.mergedInto), (true, b.id));
      expect(r.plans.single.sessions.single.items.single.map(single: (s) => s.exercise, superset: (_) => null)!.name,
          'Panca piana bilanciere');
      expect(r.logs.map((l) => (l.id, l.definitionId, l.exerciseName)), [('l1', b.id, b.name)]);
    });

    test('dopo un\'unione il vecchio nome e i vecchi collegamenti portano al nuovo esercizio', () {
      final from = a.copyWith(archived: true, mergedInto: b.id);
      final into = b.copyWith(aliases: ['Panca piana']);
      final r = planLinks(
        definitions: [from, into],
        plans: [planOf([exercise(id: 'e1', name: 'Panca piana')])],
        logs: [linked(1, 'old', a)],
      );
      expect(r.definitions, isEmpty, reason: 'nessun doppione resuscitato');
      expect(savedFrom(r.changedPlans).single!.definitionId, b.id);
      expect(r.logLinks, {'old': b.id});
    });

    test('direzione dell\'unione: più sedute, poi catalogo, poi muscolo indicato', () {
      final seed = testCatalog.first;
      final withMuscle = a.copyWith(primaryMuscle: MuscleGroup.petto);
      expect(mergeDirection(a, b, {b.id: const DefinitionUsage(2, null)}), (a, b));
      expect(mergeDirection(b, a, {b.id: const DefinitionUsage(2, null)}), (a, b));
      expect(mergeDirection(a, seed, const {}), (a, seed));
      expect(mergeDirection(withMuscle, b, const {}), (b, withMuscle));
    });

    test('un esercizio eliminato torna (con il suo storico) se viene usato di nuovo', () {
      final deleted = a.copyWith(archived: true);
      final r = planLinks(definitions: [deleted], plans: [planOf([exercise(id: 'e1', name: 'Panca piana')])], logs: []);
      expect(r.definitions.single, a);
    });
  });

  group('cubit', () {
    late FakePlanRepository plans;
    late FakeLogRepository logs;
    late LibraryCubit cubit;

    setUp(() async {
      plans = FakePlanRepository([planOf([exercise(id: 'e1', name: a.name).copyWith(definitionId: a.id)])]);
      logs = FakeLogRepository([linked(1, 'l1', a, exerciseId: 'e1'), linked(2, 'l2', b), linked(3, 'l3', b)]);
      cubit = LibraryCubit(library: FakeLibraryRepository(plans, logs, [a, b]), plans: plans, logs: logs);
      await cubit.load();
    });

    test('unire e poi annullare riporta tutto com\'era', () async {
      final before = (Map.of(plans.store), Map.of(logs.store));
      final undo = await cubit.merge(a.id, b.id);
      expect(logsForExercise(logs.store.values, b.name, definitionId: b.id), hasLength(3));
      expect(cubit.state.definitions.map((d) => d.id), [b.id]);
      expect(savedExercises(plans).single.definitionId, b.id);

      await cubit.undo(undo!);
      expect(plans.store, before.$1);
      expect(logs.store, before.$2);
      expect(cubit.state.definitions.map((d) => d.id).toSet(), {a.id, b.id});
    });

    test('non si elimina un esercizio usato in una scheda; altrimenti sì e lo storico resta', () async {
      expect(await cubit.delete(a.id), isFalse);
      expect(await cubit.delete(b.id), isTrue);
      expect(cubit.state.definitions.map((d) => d.id), [a.id]);
      expect(logs.store['l2']!.definitionId, b.id);
      // Ricrearlo con lo stesso nome lo riporta con lo storico.
      final again = await cubit.create(name: 'panca piana  bilanciere', primaryMuscle: MuscleGroup.petto);
      expect((again.id, again.primaryMuscle), (b.id, MuscleGroup.petto));
    });
  });

  group('pagina Esercizi', () {
    testWidgets('scheletro durante il caricamento, poi elenco ordinato per uso', (tester) async {
      usePhoneScreen(tester);
      final plans = FakePlanRepository([]);
      final logs = FakeLogRepository([
        log(DateTime(2026, 12, 10), [(5, 100, null)], name: 'Squat').copyWith(definitionId: 'seed.squat'),
      ]);
      final (_, _, library) = await pumpRouter(tester, '/exercises', plans: plans, logs: logs, startLibrary: false);
      expect(find.byKey(const Key('library-skeleton')), findsOneWidget);

      await library.start(() async => testCatalog);
      await tester.pumpAndSettle();
      final titles = tester.widgetList<ListTile>(find.byType(ListTile)).map((t) => (t.title as Text).data).toList();
      expect(titles.first, 'Squat con bilanciere');
      expect(find.text('Quadricipiti · Bilanciere · 1 seduta · ultima 10/12'), findsOneWidget);
      expect(find.text('Petto · Manubri · mai fatto'), findsOneWidget);
    });

    testWidgets('filtro per muscolo e ricerca senza risultati con "Crea"', (tester) async {
      usePhoneScreen(tester);
      await pumpRouter(tester, '/exercises', plans: FakePlanRepository([]), logs: FakeLogRepository());
      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Quadricipiti'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Quadricipiti'));
      await tester.pumpAndSettle();
      expect(find.text('Squat con bilanciere'), findsOneWidget);
      expect(find.text('Panca piana con bilanciere'), findsNothing);

      await tester.tap(find.byTooltip('Cerca'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('library-search')), 'Leg press');
      await tester.pumpAndSettle();
      expect(find.text('Nessun esercizio trovato.'), findsOneWidget);
      expect(find.text('Crea «Leg press»'), findsOneWidget);
    });

    testWidgets('doppioni: "Unisci" con conferma e "Annulla" per 10 secondi', (tester) async {
      usePhoneScreen(tester);
      final plans = FakePlanRepository([planOf([exercise(id: 'e1', name: a.name).copyWith(definitionId: a.id)])]);
      final logs = FakeLogRepository([linked(1, 'l1', a, exerciseId: 'e1'), linked(2, 'l2', b), linked(3, 'l3', b)]);
      await pumpRouter(tester, '/exercises', plans: plans, logs: logs, catalog: [...testCatalog, a, b]);

      expect(find.text('Forse sono lo stesso esercizio'), findsOneWidget);
      await tester.tap(find.text('Unisci'));
      await tester.pumpAndSettle();
      expect(find.text('Unire "Panca piana" (1 seduta) in "Panca piana bilanciere" (2 sedute)?\n\n'
          'Le 3 sedute avranno un unico storico. Le schede useranno "Panca piana bilanciere".'), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Unisci')));
      await tester.pumpAndSettle();

      expect(savedExercises(plans).single.definitionId, b.id);
      expect(find.text('Forse sono lo stesso esercizio'), findsNothing);
      expect(find.text('Uniti in "Panca piana bilanciere"'), findsOneWidget);
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      expect(savedExercises(plans).single.definitionId, a.id);
      expect(logs.store['l1']!.definitionId, a.id);
    });

    testWidgets('"No, sono diversi" nasconde la coppia', (tester) async {
      usePhoneScreen(tester);
      final plans = FakePlanRepository([planOf([exercise(id: 'e1', name: a.name).copyWith(definitionId: a.id)])]);
      final logs = FakeLogRepository([linked(2, 'l2', b)]);
      await pumpRouter(tester, '/exercises', plans: plans, logs: logs, catalog: [...testCatalog, a, b]);
      await tester.tap(find.text('No, sono diversi'));
      await tester.pumpAndSettle();
      expect(find.text('Forse sono lo stesso esercizio'), findsNothing);
    });
  });

  group('dettaglio esercizio', () {
    testWidgets('rinomina, "Usato in" ed elimina disattivato se è in una scheda', (tester) async {
      usePhoneScreen(tester);
      final plans = FakePlanRepository([planOf([exercise(id: 'e1', name: a.name).copyWith(definitionId: a.id)])]);
      final logs = FakeLogRepository([linked(1, 'l1', a, exerciseId: 'e1'), linked(5, 'l2', a, exerciseId: 'e1')]);
      await pumpRouter(tester, '/exercises/${a.id}', plans: plans, logs: logs, catalog: [...testCatalog, a]);

      await tester.scrollUntilVisible(find.text('Storico (2)'), 200);
      await tester.drag(find.byType(ListView), const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('rename-field')), 'Panca piana stretta');
      await tester.tap(find.text('Salva'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.byKey(const Key('exercise-delete')), 200);
      expect(find.text('Giorno A'), findsOneWidget);
      expect(tester.widget<TextButton>(find.byKey(const Key('exercise-delete'))).onPressed, isNull);

      expect(savedExercises(plans).single.name, 'Panca piana stretta');
      expect(logs.store.values.map((l) => l.exerciseName).toSet(), {'Panca piana stretta'});
    });

    testWidgets('muscoli modificati con un tocco, salvati subito', (tester) async {
      usePhoneScreen(tester);
      final (_, _, library) = await pumpRouter(tester, '/exercises/${a.id}',
          plans: FakePlanRepository([]), logs: FakeLogRepository(), catalog: [...testCatalog, a]);
      expect(find.text('Muscoli e attrezzo non indicati.'), findsOneWidget);
      await tester.tap(find.text('Modifica muscoli e attrezzo'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Petto'));
      await tester.pumpAndSettle();
      expect(library.state.byId[a.id]!.primaryMuscle, MuscleGroup.petto);
      await tester.ensureVisible(find.text('Fatto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fatto'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(Chip, 'Petto'), findsOneWidget);
    });
  });
}

List<Exercise?> savedFrom(List<WorkoutPlan> plans) => [
      for (final p in plans)
        for (final s in p.sessions)
          for (final i in s.items) i.map(single: (x) => x.exercise, superset: (_) => null),
    ];
