import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/training/domain/training.dart';
import 'package:workout_analyzer/features/training/presentation/training_cubit.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import '../helpers.dart';
import '../widgets/fakes.dart';

final session = WorkoutSession(id: 's1', name: 'Upper A', items: [
  WorkoutItem.single(exercise: exercise(id: 'e1', name: 'Panca piana con bilanciere', reps: [8], weight: 60)
      .copyWith(definitionId: 'seed.bench')),
  WorkoutItem.single(exercise: exercise(id: 'e2', name: 'Squat con bilanciere', reps: [5], weight: 80)
      .copyWith(definitionId: 'seed.squat')),
]);
final plan = WorkoutPlan(id: 'p1', name: 'Forza', sessions: [session]);

TrainingCubit trainings(WidgetTester tester) => tester.element(find.byType(Scaffold).first).read<TrainingCubit>();

Future<void> tapVisible(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) {
    await tester.drag(find.byType(ListView).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
  }
  if (f.evaluate().isEmpty) {
    await tester.dragUntilVisible(f, find.byType(ListView).first, const Offset(0, -200));
  }
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Inizia → Salva → Prossimo → Termina → riepilogo', (tester) async {
    usePhoneScreen(tester);
    final today = DateTime.now();
    final logs = FakeLogRepository([
      log(DateTime(today.year, today.month, today.day).subtract(const Duration(days: 7)), [(8, 57.5, null)],
          id: 'old', exerciseId: 'e1', name: 'Panca piana con bilanciere'),
    ]);
    await pumpRouter(tester, '/plan/p1/session/s1', plans: FakePlanRepository([plan]), logs: logs, extra: session);

    expect(find.text('Inizia allenamento'), findsOneWidget);
    expect(find.byKey(const Key('training-bar')), findsNothing);
    await tapVisible(tester, find.byKey(const Key('training-start')));

    // Si apre il primo esercizio non fatto, con la barra in corso.
    expect(find.text('Panca piana con bilanciere'), findsWidgets);
    expect(find.textContaining('Upper A · '), findsOneWidget);
    expect(find.textContaining('0/2 esercizi'), findsOneWidget);
    expect(find.byKey(const Key('training-next')), findsNothing);

    await tapVisible(tester, find.text('Salva'));
    // 60 kg contro i 57.5 della settimana scorsa: record.
    expect(find.text('Nuovo record! Peso massimo 60 kg (prima 57.5)'), findsOneWidget);
    expect(find.textContaining('1/2 esercizi'), findsOneWidget);

    await tapVisible(tester, find.text('Prossimo: Squat con bilanciere →'));
    expect(find.text('Squat con bilanciere'), findsWidgets);
    await tapVisible(tester, find.text('Salva'));
    await tapVisible(tester, find.byKey(const Key('training-next')));
    expect(find.text('Termina allenamento'), findsNothing);

    // Riepilogo.
    expect(find.text('Allenamento completato 💪'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
    expect(find.text('880 kg'), findsOneWidget); // 8×60 + 5×80
    expect(find.text('🏆 Record (1)'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('feeling-4')));
    await tester.enterText(find.byKey(const Key('training-note')), 'Ottima energia');
    await tapVisible(tester, find.byKey(const Key('training-done')));

    // "Indietro" porta alla seduta, l'allenamento è chiuso e salvato.
    expect(find.text('Inizia allenamento'), findsOneWidget);
    final saved = trainings(tester).state.trainings.single;
    expect(saved.endedAt, isNotNull);
    expect(saved.feeling, 4);
    expect(saved.note, 'Ottima energia');
    expect(logs.store.values.where((l) => l.trainingId == saved.id).length, 2);
  });

  testWidgets('Termina dalla barra: con esercizi mancanti chiede conferma; senza esercizi propone di annullare',
      (tester) async {
    usePhoneScreen(tester);
    await pumpRouter(tester, '/plan/p1/session/s1',
        plans: FakePlanRepository([plan]), logs: FakeLogRepository([]), extra: session);
    await tapVisible(tester, find.byKey(const Key('training-start')));
    await tapVisible(tester, find.byKey(const Key('training-finish')));
    expect(find.text('Non hai registrato nessun esercizio. Annullare l’allenamento?'), findsOneWidget);
    await tapVisible(tester, find.text('Continua'));
    expect(trainings(tester).state.active, isNotNull);

    await tapVisible(tester, find.text('Salva'));
    await tapVisible(tester, find.byKey(const Key('training-finish')));
    expect(find.text('Manca 1 esercizio (Squat con bilanciere).'), findsOneWidget);
    await tapVisible(tester, find.text('Continua ad allenarti'));
    expect(trainings(tester).state.active, isNotNull);

    await tapVisible(tester, find.byKey(const Key('training-finish')));
    await tapVisible(tester, find.text('Termina comunque'));
    expect(find.text('Allenamento completato 💪'), findsOneWidget);
    expect(trainings(tester).state.active, isNull);
  });

  testWidgets('chi non preme "Inizia" ottiene comunque l\'allenamento (durata "circa")', (tester) async {
    usePhoneScreen(tester);
    await pumpRouter(tester, '/plan/p1/session/s1/item/1',
        plans: FakePlanRepository([plan]), logs: FakeLogRepository([]), extra: session.items[1]);
    await tapVisible(tester, find.text('Salva'));
    final t = trainings(tester).state.active!;
    expect(t.autoStarted, isTrue);
    expect(find.text('Prossimo: Panca piana con bilanciere →'), findsOneWidget);
  });

  testWidgets('allenamento dimenticato: "Termina alle …" chiude con la fine stimata', (tester) async {
    usePhoneScreen(tester);
    final start = DateTime.now().subtract(const Duration(days: 1));
    final t = Training(id: 't1', planId: 'p1', sessionId: 's1', sessionName: 'Upper A', startedAt: start);
    final logs = FakeLogRepository([
      log(DateTime(start.year, start.month, start.day), [(8, 60, null)], id: 'x', exerciseId: 'e1')
          .copyWith(trainingId: 't1', createdAt: start.add(const Duration(minutes: 40))),
    ]);
    await pumpRouter(tester, '/analytics', plans: FakePlanRepository([plan]), logs: logs,
        trainings: FakeTrainingRepository([t]));
    expect(find.text('Hai lasciato aperto l’allenamento Upper A di ieri.'), findsOneWidget);
    final end = start.add(const Duration(minutes: 45));
    final label = 'Termina alle ${end.hour.toString().padLeft(2, '0')}:${end.minute.toString().padLeft(2, '0')}';
    await tapVisible(tester, find.text(label));
    expect(trainings(tester).state.byId('t1')!.endedAt, end);
    expect(find.text('Riepilogo'), findsOneWidget);
  });

  testWidgets('allenamenti passati in Analisi: eliminare tenendo lo storico', (tester) async {
    usePhoneScreen(tester);
    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 2));
    final t = Training(
        id: 't1', planId: 'p1', sessionId: 's1', sessionName: 'Upper A',
        startedAt: start, endedAt: start.add(const Duration(minutes: 55)), feeling: 3);
    final logs = FakeLogRepository([
      log(DateTime(start.year, start.month, start.day), [(8, 60, null)], id: 'x', exerciseId: 'e1')
          .copyWith(trainingId: 't1'),
    ]);
    await pumpRouter(tester, '/analytics', plans: FakePlanRepository([plan]), logs: logs,
        trainings: FakeTrainingRepository([t]));
    expect(find.text('Durata media 55 min'), findsOneWidget);
    final row = find.textContaining('· Upper A');
    await tester.scrollUntilVisible(row, 200);
    await tapVisible(tester, row);
    expect(find.text('Riepilogo'), findsOneWidget);
    await tapVisible(tester, find.text('Elimina allenamento'));
    expect(find.text('Eliminare anche la registrazione dell’esercizio?'), findsOneWidget);
    await tapVisible(tester, find.text('Solo l’allenamento'));
    expect(trainings(tester).state.trainings, isEmpty);
    expect(logs.store['x']!.trainingId, isNull);
  });
}
