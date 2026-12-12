import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/workout/domain/entities/exercise.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_log.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import 'package:workout_analyzer/features/workout/domain/logic/ai_export.dart';
import 'package:workout_analyzer/features/workout/domain/logic/progression.dart';
import 'package:workout_analyzer/features/workout/presentation/pages/workout_item_detail_page.dart';
import 'package:workout_analyzer/features/workout/presentation/pages/workout_session_page.dart';
import 'package:workout_analyzer/features/workout/presentation/bloc/workout_state.dart';
import '../helpers.dart';
import '../widgets/fakes.dart';

final now = DateTime(2026, 12, 12);
final range = exercise(reps: [8, 8, 8], maxReps: 12);
final fixed = exercise(reps: [5, 5, 5]);

WorkoutLog session(int day, List<(int, double, double?)> sets, {int month = 12}) =>
    log(DateTime(2026, month, day), sets, id: 'l$month-$day');

ProgressionSuggestion next(Exercise e, List<WorkoutLog> history) => suggestNext(e, history, now: now);

List<(int, double)> values(ProgressionSuggestion s) => [for (final x in s.sets) (x.reps, x.weight)];

void main() {
  group('regole', () {
    test('R1: tutte al massimo con RPE ≤ 9 → +incremento, ripetizioni al minimo', () {
      final s = next(range, [session(10, [(12, 60, 8), (12, 60, 8), (12, 60, 8)])]);
      expect(s.kind, ProgressionKind.increaseWeight);
      expect(values(s), [(8, 62.5), (8, 62.5), (8, 62.5)]);
      expect(s.title, 'Prova 62.5 kg (+2.5)');
      expect(s.reason, 'L\'ultima volta (10/12) hai chiuso 3×12 @ 60 kg a RPE 8.');
    });

    test('R1 senza RPE e con target fisso', () {
      final s = next(fixed, [session(10, [(5, 100, null), (5, 100, null), (5, 100, null)])]);
      expect(s.kind, ProgressionKind.increaseWeight);
      expect(values(s), [(5, 102.5), (5, 102.5), (5, 102.5)]);
    });

    test('R1 piramide: l\'incremento mantiene le differenze', () {
      final s = next(fixed, [session(10, [(5, 100, null), (5, 90, null), (5, 80, null)])]);
      expect(values(s), [(5, 102.5), (5, 92.5), (5, 82.5)]);
    });

    test('R2: tutte al massimo ma RPE medio > 9 → consolida', () {
      final s = next(range, [session(10, [(12, 60, 9.5), (12, 60, 9.5), (12, 60, 9)])]);
      expect(s.kind, ProgressionKind.consolidate);
      expect(values(s), [(12, 60), (12, 60), (12, 60)]);
      expect(s.reason, contains('molto dura'));
    });

    test('R3: dentro l\'intervallo ma non tutte al massimo → una ripetizione in più', () {
      final s = next(range, [session(10, [(12, 60, null), (11, 60, null), (10, 60, null)])]);
      expect(s.kind, ProgressionKind.addReps);
      expect(values(s), [(12, 60), (11, 60), (10, 60)]);
      expect(s.title, 'Punta a una ripetizione in più');
    });

    test('R4: una serie sotto il minimo → stesso peso, ripetizioni al minimo', () {
      final s = next(range, [session(10, [(10, 60, null), (8, 60, null), (7, 60, null)])]);
      expect(s.kind, ProgressionKind.hold);
      expect(values(s), [(8, 60), (8, 60), (8, 60)]);
    });

    test('R5: di nuovo sotto il minimo allo stesso peso → valuta uno scarico, peso invariato', () {
      final s = next(range, [
        session(5, [(9, 60, null), (7, 60, null), (7, 60, null)]),
        session(10, [(10, 60, null), (8, 60, null), (7, 60, null)]),
      ]);
      expect(s.kind, ProgressionKind.deloadHint);
      expect(values(s), [(8, 60), (8, 60), (8, 60)]);
      expect(s.reason, contains('scendere del 10%'));
    });

    test('R6: corpo libero tutto al massimo → rendi più difficile', () {
      final pullUps = exercise(name: 'Trazioni', reps: [6, 6], maxReps: 10);
      final s = next(pullUps, [log(DateTime(2026, 12, 10), [(10, 0, null), (10, 0, null)], name: 'Trazioni')]);
      expect(s.kind, ProgressionKind.makeHarder);
      expect(values(s), [(10, 0), (10, 0)]);
    });

    test('R7: nessuno storico o suggerimenti disattivati', () {
      expect(next(range, []).isNone, isTrue);
      final off = range.copyWith(progressionEnabled: false);
      expect(next(off, [session(10, [(12, 60, 8)])]).isNone, isTrue);
    });
  });

  group('casi limite', () {
    test('ultima seduta oltre 28 giorni fa: niente aumento', () {
      final s = next(range, [session(1, [(12, 60, 8), (12, 60, 8), (12, 60, 8)], month: 11)]);
      expect(s.kind, ProgressionKind.hold);
      expect(s.reason, contains('È passato un po\''));
      expect(s.sets.every((x) => x.weight == 60), isTrue);
    });

    test('incremento 0: ripeti, senza testo "dura"', () {
      final s = next(range.copyWith(weightIncrement: 0), [session(10, [(12, 60, 8), (12, 60, 8), (12, 60, 8)])]);
      expect(s.kind, ProgressionKind.consolidate);
      expect(s.reason, 'Hai completato tutto: ripeti o aumenta a mano.');
    });

    test('arrotondamento a 0,5 kg che non riduce mai il peso', () {
      expect(roundIncrease(13.75, 2.5), 16.5);
      expect(roundIncrease(60, 2.5), 62.5);
      expect(roundIncrease(20, 0.2), 20.5);
      expect(roundIncrease(13.75, 0.1), 14.0);
    });

    test('si guarda la seduta più recente per data', () {
      final s = next(range, [
        session(1, [(7, 60, null), (7, 60, null), (7, 60, null)]),
        session(10, [(12, 60, null), (12, 60, null), (12, 60, null)]),
      ]);
      expect(s.kind, ProgressionKind.increaseWeight);
    });

    test('incremento personalizzato', () {
      final s = next(fixed.copyWith(weightIncrement: 5), [session(10, [(5, 100, null), (5, 100, null), (5, 100, null)])]);
      expect(s.title, 'Prova 105 kg (+5)');
    });
  });

  group('interfaccia', () {
    final bench = exercise(id: 'ex1', reps: [8, 8, 8], maxReps: 12);
    final item = WorkoutItem.single(exercise: bench);
    final plan = WorkoutPlan(id: 'p1', name: 'P', sessions: [WorkoutSession(id: 's1', name: 'A', items: [item])]);
    final lastTime = DateTime.now().subtract(const Duration(days: 3));
    final history = [log(DateTime(lastTime.year, lastTime.month, lastTime.day), [(12, 60, 8), (12, 60, 8), (12, 60, 8)])];

    testWidgets('card Oggi: suggerimento già applicato, si torna ai valori dell\'ultima volta e viceversa',
        (tester) async {
      usePhoneScreen(tester);
      final logs = FakeLogRepository(history);
      await pumpApp(tester, WorkoutItemDetailPage(item: item, planId: 'p1', sessionId: 's1', itemIndex: 0),
          plans: FakePlanRepository([plan]), logs: logs);

      expect(find.text('Prova 62.5 kg (+2.5)'), findsOneWidget);
      expect(find.text('62.5 kg'), findsNWidgets(3));
      expect(find.text('8 rip'), findsNWidgets(3));

      await tester.tap(find.text('Usa i valori dell\'ultima volta'));
      await tester.pumpAndSettle();
      expect(find.text('60 kg'), findsNWidgets(3));
      expect(find.text('12 rip'), findsNWidgets(3));

      await tester.tap(find.text('Usa il suggerimento'));
      await tester.pumpAndSettle();
      expect(find.text('62.5 kg'), findsNWidgets(3));

      // Chi è d'accordo preme solo Salva.
      await tester.ensureVisible(find.text('Salva'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salva'));
      await tester.pumpAndSettle();
      final saved = logs.store.values.firstWhere((l) => l.id != history.first.id);
      expect(saved.sets.map((s) => (s.reps, s.weight)), [(8, 62.5), (8, 62.5), (8, 62.5)]);
    });

    testWidgets('disattivando i suggerimenti la card torna come prima', (tester) async {
      usePhoneScreen(tester);
      final off = WorkoutItem.single(exercise: bench.copyWith(progressionEnabled: false));
      await pumpApp(tester, WorkoutItemDetailPage(item: off, planId: 'p1', sessionId: 's1', itemIndex: 0),
          plans: FakePlanRepository([plan]), logs: FakeLogRepository(history));
      expect(find.textContaining('Prova'), findsNothing);
      expect(find.textContaining('Precompilato dall’ultima volta'), findsOneWidget);
      expect(find.text('12 rip'), findsNWidgets(3));
    });

    testWidgets('tab Scheda: aumento di peso e interruttore', (tester) async {
      usePhoneScreen(tester);
      final (plans, _) = await pumpApp(tester,
          WorkoutItemDetailPage(item: item, planId: 'p1', sessionId: 's1', itemIndex: 0),
          plans: FakePlanRepository([plan]), logs: FakeLogRepository(history));
      await tester.tap(find.text('Scheda'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Suggerisci la progressione'), 200,
          scrollable: find.byType(Scrollable).last);
      expect(find.text('2.5 kg'), findsOneWidget);
      await tester.tap(find.text('Suggerisci la progressione'));
      await tester.pumpAndSettle();
      final saved = plans.state.maybeWhen(loaded: (p) => p, orElse: () => <WorkoutPlan>[]).single;
      final ex = saved.sessions.single.items.single.map(single: (s) => s.exercise, superset: (_) => null)!;
      expect(ex.progressionEnabled, isFalse);
    });

    testWidgets('lista della seduta: "→ oggi 62.5 kg ↑"', (tester) async {
      usePhoneScreen(tester);
      await pumpApp(tester, WorkoutSessionPage(session: plan.sessions.single, planId: 'p1'),
          plans: FakePlanRepository([plan]), logs: FakeLogRepository(history));
      expect(find.text('Ultima: 60 kg → oggi 62.5 kg ↑'), findsOneWidget);
    });
  });

  test('export per l\'AI: prossimo passo suggerito', () {
    final plan = WorkoutPlan(id: 'p1', name: 'P', sessions: [
      WorkoutSession(id: 's1', name: 'A', items: [WorkoutItem.single(exercise: range)])
    ]);
    final text = buildAiExport(
        plans: [plan], logs: [session(10, [(12, 60, 8), (12, 60, 8), (12, 60, 8)])], weeks: 4, now: now);
    expect(text, contains('Panca piana: 3×8–12, recupero 90 s; prossimo passo suggerito dall\'app: Prova 62.5 kg (+2.5)'));
  });
}
