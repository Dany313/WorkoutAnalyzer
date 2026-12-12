import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/library/domain/exercise_definition.dart';
import 'package:workout_analyzer/features/library/presentation/library_cubit.dart';
import 'package:workout_analyzer/features/workout/domain/entities/exercise.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import 'package:workout_analyzer/features/workout/presentation/pages/workout_session_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../helpers.dart';
import '../widgets/fakes.dart';

WorkoutPlan planOf(List<Exercise> exercises) => WorkoutPlan(id: 'p1', name: 'P', sessions: [
      WorkoutSession(id: 's1', name: 'Giorno A', items: [for (final e in exercises) WorkoutItem.single(exercise: e)])
    ]);

List<Exercise> savedExercises(FakePlanRepository plans) => plans.store['p1']!.sessions.single.items
    .map((i) => i.map(single: (s) => s.exercise, superset: (_) => throw 'superserie'))
    .toList();

Future<void> openPicker(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('add-exercise')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('add-exercise')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Esercizio Singolo'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('scrivere poche lettere e un tocco aggiunge un esercizio del catalogo', (tester) async {
    usePhoneScreen(tester);
    final plan = planOf([]);
    final plans = FakePlanRepository([plan]);
    await pumpApp(tester, WorkoutSessionPage(session: plan.sessions.single, planId: 'p1'),
        plans: plans, logs: FakeLogRepository());
    await openPicker(tester);

    expect(find.textContaining('Scrivi per cercare tra 3 esercizi'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('exercise-search')), 'ben');
    await tester.pumpAndSettle();
    expect(find.text('Risultati per "ben"'), findsOneWidget);
    await tester.tap(find.text('Panca piana con bilanciere'));
    await tester.pumpAndSettle();

    final added = savedExercises(plans).single;
    expect((added.name, added.definitionId), ('Panca piana con bilanciere', 'seed.bench'));
    expect(find.text('Panca piana con bilanciere'), findsOneWidget);
  });

  testWidgets('un esercizio che non c\'è si crea con nome + Crea (+ muscolo facoltativo)', (tester) async {
    usePhoneScreen(tester);
    final plan = planOf([]);
    final plans = FakePlanRepository([plan]);
    await pumpApp(tester, WorkoutSessionPage(session: plan.sessions.single, planId: 'p1'),
        plans: plans, logs: FakeLogRepository());
    await openPicker(tester);

    await tester.enterText(find.byKey(const Key('exercise-search')), 'Hip thrust');
    await tester.pumpAndSettle();
    expect(find.text('Nessun esercizio trovato.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('exercise-create')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Glutei'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('create-confirm')));
    await tester.pumpAndSettle();

    final added = savedExercises(plans).single;
    expect(added.name, 'Hip thrust');
    final def = tester.element(find.byType(WorkoutSessionPage)).read<LibraryCubit>().state.byId[added.definitionId]!;
    expect((def.isCustom, def.primaryMuscle), (true, MuscleGroup.glutei));
  });

  testWidgets('con il campo vuoto si vedono gli usati di recente', (tester) async {
    usePhoneScreen(tester);
    final plan = planOf([]);
    final history = [log(DateTime(2026, 12, 1), [(5, 100, null)], name: 'Squat').copyWith(definitionId: 'seed.squat')];
    await pumpApp(tester, WorkoutSessionPage(session: plan.sessions.single, planId: 'p1'),
        plans: FakePlanRepository([plan]), logs: FakeLogRepository(history));
    await openPicker(tester);
    expect(find.text('Usati di recente'), findsOneWidget);
    expect(find.text('Squat con bilanciere'), findsOneWidget);
    expect(find.text('Quadricipiti'), findsOneWidget);
  });

  testWidgets('rinominare non stacca lo storico', (tester) async {
    usePhoneScreen(tester);
    const mine = ExerciseDefinition(id: 'custom.1', name: 'Panca pianna', isCustom: true);
    final bench = exercise(id: 'e1', name: 'Panca pianna', reps: [8, 8]).copyWith(definitionId: 'custom.1');
    final plan = planOf([bench]);
    final plans = FakePlanRepository([plan]);
    final logs = FakeLogRepository([
      log(DateTime(2026, 12, 1), [(8, 60, null), (8, 60, null)], id: 'l1', exerciseId: 'e1', name: 'Panca pianna')
          .copyWith(definitionId: 'custom.1'),
    ]);
    await pumpApp(tester, WorkoutSessionPage(session: plan.sessions.single, planId: 'p1'),
        plans: plans, logs: logs, catalog: [...testCatalog, mine]);
    expect(find.textContaining('Ultima: 60 kg'), findsOneWidget);

    await tester.tap(find.byTooltip('Modifica'));
    await tester.pumpAndSettle();
    expect(find.text('Vale in tutte le schede; lo storico resta collegato.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('edit-name')), 'Panca piana');
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();

    expect(savedExercises(plans).single.name, 'Panca piana');
    expect(savedExercises(plans).single.definitionId, 'custom.1');
    expect(logs.store['l1']!.exerciseName, 'Panca piana');
    expect(find.text('Panca piana'), findsOneWidget);
    expect(find.textContaining('Ultima: 60 kg'), findsOneWidget);
  });

  testWidgets('"Cambia esercizio…" ricollega solo questa scheda', (tester) async {
    usePhoneScreen(tester);
    final ex = exercise(id: 'e1', name: 'Squat', reps: [5]).copyWith(definitionId: 'seed.squat');
    final plan = planOf([ex]);
    final plans = FakePlanRepository([plan]);
    await pumpApp(tester, WorkoutSessionPage(session: plan.sessions.single, planId: 'p1'),
        plans: plans, logs: FakeLogRepository());

    await tester.tap(find.byTooltip('Modifica'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambia esercizio…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('exercise-search')), 'inclinata');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Panca inclinata con manubri'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Le prossime sedute andranno nello storico'), findsOneWidget);
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();

    final saved = savedExercises(plans).single;
    expect((saved.name, saved.definitionId), ('Panca inclinata con manubri', 'seed.incline_db'));
    final library = tester.element(find.byType(WorkoutSessionPage)).read<LibraryCubit>().state;
    expect(library.byId['seed.squat']!.name, 'Squat con bilanciere', reason: 'la libreria non viene rinominata');
  });
}
