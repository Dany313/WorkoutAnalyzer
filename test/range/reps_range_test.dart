import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/core/theme/app_theme.dart';
import 'package:workout_analyzer/features/workout/domain/entities/exercise_set.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import 'package:workout_analyzer/features/workout/presentation/pages/workout_item_detail_page.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/domain/logic/log_prefill.dart';
import 'package:workout_analyzer/features/workout/presentation/widgets/log_text.dart';
import 'package:workout_analyzer/features/workout/presentation/widgets/reps_picker_sheet.dart';
import '../helpers.dart';
import '../widgets/fakes.dart';

ExerciseSet set(int reps, [int? max, int rest = 90]) => ExerciseSet(reps: reps, maxReps: max, restTimeSeconds: rest);

void main() {
  group('testi del target', () {
    test('fisso, intervallo, misto', () {
      expect(describePlanTarget([set(8), set(8), set(8), set(8)]), '4×8 · rec 90 s');
      expect(describePlanTarget([set(8, 12, 120), set(8, 12, 120), set(8, 12, 120)]), '3×8–12 · rec 2 min');
      expect(describePlanTarget([set(8, 12, 120), set(8, 12), set(6, 8)]), '3 serie (8–12/8–12/6–8) · rec 2 min');
      expect(describePlanTarget([]), 'Nessuna serie impostata');
    });

    test('max uguale al min vale come target fisso', () {
      expect(set(10, 10).isRange, isFalse);
      expect(set(10, 10).repsLabel, '10');
      expect(set(10, 10).topReps, 10);
      expect(set(8, 12).topReps, 12);
    });
  });

  group('precompilazione con intervallo', () {
    test('senza storico: il minimo', () {
      final d = prefillDraft(exercise(reps: [8, 8, 8], maxReps: 12, weight: 40), null);
      expect(d.sets.map((s) => s.reps), [8, 8, 8]);
    });

    test("con storico: le ripetizioni dell'ultima volta, limitate all'intervallo", () {
      final last = log(DateTime(2026, 12, 1), [(7, 60, null), (10, 60, null), (13, 60, null)]);
      final d = prefillDraft(exercise(reps: [8, 8, 8], maxReps: 12), last);
      expect(d.sets.map((s) => s.reps), [8, 10, 12]);
      expect(d.sets.map((s) => s.weight), [60, 60, 60]);
    });

    test('target fisso: invariato', () {
      final last = log(DateTime(2026, 12, 1), [(7, 60, null)]);
      final d = prefillDraft(exercise(reps: [10, 10]), last);
      expect(d.sets.map((s) => s.reps), [10, 10]);
    });
  });

  group('import JSON', () {
    test('le schede vecchie senza maxReps restano a target fisso', () {
      final s = ExerciseSet.fromJson({'reps': 10, 'restTimeSeconds': 90});
      expect((s.maxReps, s.isRange), (null, false));
    });

    test('accetta maxReps e "reps": "8-12" con trattino normale o lungo', () {
      expect(ExerciseSet.fromJson({'reps': 8, 'maxReps': 12, 'restTimeSeconds': 90}).repsLabel, '8–12');
      for (final text in ['8-12', '8–12', ' 8 — 12 ', '12-8']) {
        final s = ExerciseSet.fromJson({'reps': text, 'restTimeSeconds': 90});
        expect((s.reps, s.maxReps), (8, 12), reason: text);
      }
      expect(ExerciseSet.fromJson({'reps': '10', 'restTimeSeconds': 90}).reps, 10);
    });

    test('round-trip di una scheda con intervallo', () {
      final json = {
        'id': 'p',
        'name': 'AI',
        'sessions': [
          {
            'id': 's',
            'name': 'A',
            'items': [
              {
                'runtimeType': 'single',
                'exercise': {
                  'id': 'e',
                  'name': 'Panca',
                  'description': '',
                  'sets': [
                    {'reps': '8-12', 'restTimeSeconds': 120}
                  ]
                }
              }
            ]
          }
        ]
      };
      final plan = WorkoutPlan.fromJson(json);
      final again = WorkoutPlan.fromJson(jsonDecode(jsonEncode(plan.toJson())) as Map<String, dynamic>);
      expect(again, plan);
      final s = again.sessions.single.items.single.map(single: (x) => x.exercise, superset: (_) => null)!.sets.single;
      expect(s.repsLabel, '8–12');
    });
  });

  group('selettore delle ripetizioni', () {
    Future<RepsChoice?> open(WidgetTester tester, ExerciseSet s, {int count = 3}) async {
      usePhoneScreen(tester);
      RepsChoice? result;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await RepsPickerSheet.show(context, set: s, setNumber: 1, setCount: count),
              child: const Text('apri'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('apri'));
      await tester.pumpAndSettle();
      return result;
    }

    String value(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(Key('$key-value'))).data!;

    testWidgets('da fisse a intervallo propone 8–12, applicato a tutte le serie', (tester) async {
      RepsChoice? result;
      usePhoneScreen(tester);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  result = await RepsPickerSheet.show(context, set: set(8), setNumber: 1, setCount: 3),
              child: const Text('apri'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('apri'));
      await tester.pumpAndSettle();
      expect(value(tester, 'fixed'), '8');
      await tester.tap(find.text('Intervallo'));
      await tester.pumpAndSettle();
      expect((value(tester, 'min'), value(tester, 'max')), ('8', '12'));
      expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);
      await tester.tap(find.text('Conferma'));
      await tester.pumpAndSettle();
      expect((result!.reps, result!.maxReps, result!.applyToAll), (8, 12, true));
    });

    testWidgets('il massimo non scende mai sotto il minimo + 1', (tester) async {
      await open(tester, set(8, 9));
      expect((value(tester, 'min'), value(tester, 'max')), ('8', '9'));
      await tester.tap(find.byKey(const Key('min-plus')));
      await tester.pump();
      expect((value(tester, 'min'), value(tester, 'max')), ('9', '10'));
      for (var i = 0; i < 12; i++) {
        await tester.tap(find.byKey(const Key('max-minus')));
        await tester.pump();
      }
      expect((value(tester, 'min'), value(tester, 'max')), ('1', '2'));
      await tester.tap(find.text('Fisse'));
      await tester.pumpAndSettle();
      expect(value(tester, 'fixed'), '1', reason: 'da intervallo a fisse si propone il minimo');
    });

    testWidgets('con una sola serie non chiede "Applica a tutte"', (tester) async {
      await open(tester, set(10), count: 1);
      expect(find.byType(SwitchListTile), findsNothing);
    });
  });

  testWidgets('card Oggi: obiettivo, ambra sotto il minimo e ▲ al massimo', (tester) async {
    usePhoneScreen(tester);
    final bench = exercise(id: 'ex1', reps: [8, 8, 8], maxReps: 12);
    final session = WorkoutSession(id: 's1', name: 'A', items: [WorkoutItem.single(exercise: bench)]);
    final plan = WorkoutPlan(id: 'p1', name: 'P', sessions: [session]);
    final last = log(DateTime.now().subtract(const Duration(days: 3)), [(12, 60, 8), (10, 60, 8), (12, 60, 8)]);
    await pumpApp(
      tester,
      WorkoutItemDetailPage(item: session.items.first, planId: 'p1', sessionId: 's1', itemIndex: 0),
      plans: FakePlanRepository([plan]),
      logs: FakeLogRepository([last]),
    );
    expect(find.text('Obiettivo: 3×8–12'), findsOneWidget);
    expect(find.text('12 rip'), findsNWidgets(2));
    expect(find.text(' ▲'), findsNWidgets(2));

    // Scheda: la riga della serie mostra l'intervallo.
    await tester.tap(find.text('Scheda'));
    await tester.pumpAndSettle();
    expect(find.text('8–12'), findsNWidgets(3));
  });
}
