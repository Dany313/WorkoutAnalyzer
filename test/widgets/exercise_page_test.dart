import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import 'package:workout_analyzer/features/workout/presentation/pages/workout_item_detail_page.dart';
import 'package:workout_analyzer/features/workout/presentation/pages/workout_session_page.dart';
import 'package:workout_analyzer/features/workout/presentation/widgets/log_sheet.dart';
import '../helpers.dart';
import 'fakes.dart';

void main() {
  final bench = exercise(id: 'ex1', reps: [8, 8, 8], weight: 60);
  final session = WorkoutSession(id: 's1', name: 'Giorno A', items: [WorkoutItem.single(exercise: bench)]);
  final plan = WorkoutPlan(id: 'p1', name: 'Forza', sessions: [session]);

  testWidgets('Oggi: i valori sono precompilati e basta premere Salva', (tester) async {
    usePhoneScreen(tester);
    final logs = FakeLogRepository();
    await pumpApp(
      tester,
      WorkoutItemDetailPage(item: session.items.first, planId: 'p1', sessionId: 's1', itemIndex: 0),
      plans: FakePlanRepository([plan]),
      logs: logs,
    );

    // Il vecchio peso della scheda precompila la prima registrazione.
    expect(find.text('60 kg'), findsNWidgets(3));
    expect(find.text('8 rip'), findsNWidgets(3));
    expect(find.text('RPE –'), findsNWidgets(3));

    await tester.tap(find.text('Salva'));
    await tester.pumpAndSettle();

    expect(find.text('Fatto oggi'), findsOneWidget);
    expect(find.text('Nuova seduta'), findsWidgets);
    expect(find.text('3×8 @ 60 kg'), findsWidgets);
    final saved = logs.store.values.single;
    expect(saved.exerciseId, 'ex1');
    expect(saved.planId, 'p1');
    expect(saved.sets.map((s) => (s.reps, s.weight)), [(8, 60.0), (8, 60.0), (8, 60.0)]);
    expect(saved.restSeconds, 90);
  });

  testWidgets('RPE facoltativo e modifica della registrazione di oggi', (tester) async {
    usePhoneScreen(tester);
    final logs = FakeLogRepository();
    await pumpApp(
      tester,
      WorkoutItemDetailPage(item: session.items.first, planId: 'p1', sessionId: 's1', itemIndex: 0),
      plans: FakePlanRepository([plan]),
      logs: logs,
    );

    await tester.tap(find.text('RPE –').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '9.5'));
    await tester.pumpAndSettle();
    expect(find.text('RPE 9.5'), findsOneWidget);

    await tester.tap(find.text('Salva'));
    await tester.pumpAndSettle();
    expect(logs.store.values.single.sets.map((s) => s.rpe), [null, null, 9.5]);

    await tester.tap(find.text('Modifica'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salva modifiche'));
    await tester.pumpAndSettle();
    expect(logs.store.length, 1, reason: 'la modifica aggiorna, non duplica');
  });

  testWidgets('uscire con valori non salvati chiede conferma', (tester) async {
    usePhoneScreen(tester);
    await pumpApp(
      tester,
      WorkoutItemDetailPage(item: session.items.first, planId: 'p1', sessionId: 's1', itemIndex: 0),
      plans: FakePlanRepository([plan]),
      logs: FakeLogRepository(),
    );

    await tester.tap(find.text('RPE –').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '8'));
    await tester.pumpAndSettle();

    // Cambiare scheda non perde i valori.
    await tester.tap(find.text('Scheda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allenamento'));
    await tester.pumpAndSettle();
    expect(find.text('RPE 8'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Allenamento non salvato'), findsOneWidget);
    await tester.tap(find.text('Resta'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Salva'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Allenamento non salvato'), findsNothing, reason: 'dopo il salvataggio non serve avvisare');
  });

  testWidgets('la scheda non mostra più il peso', (tester) async {
    usePhoneScreen(tester);
    await pumpApp(
      tester,
      WorkoutItemDetailPage(item: session.items.first, planId: 'p1', sessionId: 's1', itemIndex: 0),
      plans: FakePlanRepository([plan]),
      logs: FakeLogRepository(),
    );
    await tester.tap(find.text('Scheda'));
    await tester.pumpAndSettle();
    expect(find.text('Ripetizioni e recupero target'), findsOneWidget);
    expect(find.text('kg'), findsNothing);
    expect(find.text('90s'), findsNWidgets(3));
  });

  testWidgets('la seduta mostra target, ultimo peso e spunta di oggi', (tester) async {
    usePhoneScreen(tester);
    final yesterday = DateTime.now().subtract(const Duration(days: 3));
    final logs = FakeLogRepository([log(DateTime(yesterday.year, yesterday.month, yesterday.day), [(8, 72.5, null)])]);
    final (_, logCubit) = await pumpApp(
      tester,
      WorkoutSessionPage(session: session, planId: 'p1'),
      plans: FakePlanRepository([plan]),
      logs: logs,
    );

    expect(find.text('3×8 · rec 90 s'), findsOneWidget);
    // L'ultima volta ha completato tutto: oggi si sale di peso (FR-03).
    expect(find.text('Ultima: 72.5 kg → oggi 75 kg ↑'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNothing);

    final now = DateTime.now();
    await logCubit.save(log(DateTime(now.year, now.month, now.day), [(8, 75, null)], id: 'today'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Fatto oggi: 75 kg'), findsOneWidget);
  });

  testWidgets('la seduta di oggi si elimina dalla card', (tester) async {
    usePhoneScreen(tester);
    final now = DateTime.now();
    final logs = FakeLogRepository([log(DateTime(now.year, now.month, now.day), [(8, 60, null)], id: 'today')]);
    await pumpApp(
      tester,
      WorkoutItemDetailPage(item: session.items.first, planId: 'p1', sessionId: 's1', itemIndex: 0),
      plans: FakePlanRepository([plan]),
      logs: logs,
    );
    expect(find.text('Fatto oggi'), findsOneWidget);
    await tester.tap(find.text('Elimina'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Elimina'));
    await tester.pumpAndSettle();
    expect(logs.store, isEmpty);
    expect(find.text('Salva'), findsOneWidget, reason: 'torna il modulo per registrare oggi');
  });

  testWidgets('Nuova seduta registra un giorno passato senza toccare oggi', (tester) async {
    usePhoneScreen(tester);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final logs = FakeLogRepository([log(today, [(8, 60, null)], id: 'today')]);
    await pumpApp(
      tester,
      WorkoutItemDetailPage(item: session.items.first, planId: 'p1', sessionId: 's1', itemIndex: 0),
      plans: FakePlanRepository([plan]),
      logs: logs,
    );

    await tester.tap(find.text('Nuova seduta').first);
    await tester.pumpAndSettle();
    // Oggi è già registrato: si propone ieri, con la data in cima.
    expect(find.textContaining('Ieri · '), findsOneWidget);
    await tester.tap(find.text('Salva'));
    await tester.pumpAndSettle();

    expect(logs.store.length, 2);
    final added = logs.store.values.firstWhere((l) => l.id != 'today');
    expect(added.date, today.subtract(const Duration(days: 1)));
    expect(added.exerciseId, 'ex1');
  });

  testWidgets('dallo storico si modifica ed elimina una seduta', (tester) async {
    usePhoneScreen(tester);
    final past = DateTime.now().subtract(const Duration(days: 5));
    final logs = FakeLogRepository([log(DateTime(past.year, past.month, past.day), [(8, 50, null)], id: 'old')]);
    await pumpApp(
      tester,
      WorkoutItemDetailPage(item: session.items.first, planId: 'p1', sessionId: 's1', itemIndex: 0),
      plans: FakePlanRepository([plan]),
      logs: logs,
    );

    final row = find.text('1×8 @ 50 kg');
    await tester.scrollUntilVisible(row, 300, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await tester.drag(find.byType(ListView).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Modifica seduta'), findsOneWidget);
    await tester.ensureVisible(find.text('Elimina seduta'));
    await tester.tap(find.text('Elimina seduta'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Elimina'));
    await tester.pumpAndSettle();
    expect(logs.store, isEmpty);
    expect(find.text('Modifica seduta'), findsNothing);
  });

  test('firstFreeDay salta i giorni già registrati', () {
    final now = DateTime(2026, 12, 2, 18);
    final logs = [
      log(DateTime(2026, 12, 2), [(8, 60, null)], id: 'a'),
      log(DateTime(2026, 12, 1), [(8, 60, null)], id: 'b'),
    ];
    expect(firstFreeDay(logs, 'ex1', now), DateTime(2026, 11, 30));
    expect(firstFreeDay(logs, 'altro', now), DateTime(2026, 12, 2));
  });
}
