import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/training/domain/training.dart';
import 'package:workout_analyzer/features/training/domain/training_summary.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_item.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_log.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_session.dart';
import 'package:workout_analyzer/features/workout/domain/logic/ai_export.dart';
import '../helpers.dart';

Training training(String id, DateTime start, {DateTime? end, String session = 's1'}) =>
    Training(id: id, planId: 'p1', sessionId: session, sessionName: 'Upper A', startedAt: start, endedAt: end);

WorkoutLog inTraining(WorkoutLog l, String trainingId, DateTime at) => l.copyWith(trainingId: trainingId, createdAt: at);

void main() {
  final day1 = DateTime(2026, 12, 4), day2 = DateTime(2026, 12, 12);

  group('record battuto', () {
    final prev = [log(day1, [(8, 80, null), (8, 80, null)])];
    final cases = <(String, WorkoutLog, String?)>[
      ('peso massimo', log(day2, [(6, 82.5, null)]), 'Peso massimo 82.5 kg (prima 80)'),
      ('massimale stimato', log(day2, [(10, 80, null)]), 'Massimale stimato 106.7 kg (prima 101.3)'),
      ('niente record', log(day2, [(8, 80, null)]), null),
      ('peggio', log(day2, [(5, 70, null)]), null),
    ];
    for (final (name, current, expected) in cases) {
      test(name, () => expect(recordBroken(prev, current)?.message, expected));
    }
    test('la prima seduta non è un record', () => expect(recordBroken([], log(day2, [(8, 100, null)])), isNull));
    test('corpo libero: ripetizioni in una serie', () {
      final r = recordBroken([log(day1, [(10, 0, null)])], log(day2, [(12, 0, null), (8, 0, null)]));
      expect(r?.message, 'Ripetizioni 12 (prima 10)');
    });
  });

  group('riepilogo', () {
    final t1 = training('t1', day1.add(const Duration(hours: 18)), end: day1.add(const Duration(hours: 19)));
    final t2 = training('t2', day2.add(const Duration(hours: 18)), end: day2.add(const Duration(hours: 18, minutes: 58)));
    final logs = [
      inTraining(log(day1, [(8, 80, null), (8, 80, null)], id: 'a1'), 't1', t1.startedAt),
      inTraining(log(day1, [(10, 0, null)], id: 'b1', name: 'Trazioni', exerciseId: 'ex2'), 't1', t1.startedAt),
      inTraining(log(day2, [(8, 82.5, 8.5), (8, 82.5, null)], id: 'a2'), 't2', t2.startedAt),
      inTraining(log(day2, [(12, 0, null), (10, 0, null)], id: 'b2', name: 'Trazioni', exerciseId: 'ex2'), 't2', t2.startedAt),
      log(day2, [(1, 1000, null)], id: 'other', name: 'Altro', exerciseId: 'ex3'), // non nell'allenamento
    ];

    test('durata, esercizi, serie, volume (corpo libero solo nelle serie)', () {
      final s = summarizeTraining(t2, logs, [t1, t2]);
      expect(s.duration, const Duration(minutes: 58));
      expect(s.exercises, 2);
      expect(s.sets, 4);
      expect(s.volume, 1320);
    });

    test("confronto con l'ultimo allenamento della stessa seduta", () {
      final s = summarizeTraining(t2, logs, [t1, t2, training('x', day1, end: day1, session: 's9')]);
      expect(s.previous?.id, 't1');
      expect(s.volumeChange, closeTo(3.125, 0.001)); // 1320 vs 1280
    });

    test('record battuti nel riepilogo', () {
      final s = summarizeTraining(t2, logs, [t1, t2]);
      expect(s.records.map((r) => r.toString()), [
        'Panca piana: Peso massimo 82.5 kg (prima 80)',
        'Trazioni: Ripetizioni 12 (prima 10)',
      ]);
    });

    test('primo allenamento: niente confronto e niente record', () {
      final s = summarizeTraining(t1, logs, [t1, t2]);
      expect(s.previous, isNull);
      expect(s.volumeChange, isNull);
      expect(s.records, isEmpty);
    });

    test('allenamento vuoto', () {
      final s = summarizeTraining(training('t3', day2), logs, [], now: day2.add(const Duration(minutes: 3)));
      expect(s.isEmpty, isTrue);
      expect(s.duration, const Duration(minutes: 3));
    });
  });

  group('allenamento dimenticato', () {
    final now = DateTime(2026, 12, 12, 21);
    test('più di 4 ore', () => expect(isForgotten(training('t', DateTime(2026, 12, 12, 16, 30)), now), isTrue));
    test('meno di 4 ore', () => expect(isForgotten(training('t', DateTime(2026, 12, 12, 18)), now), isFalse));
    test('ieri', () => expect(isForgotten(training('t', DateTime(2026, 12, 11, 23)), DateTime(2026, 12, 12, 1)), isTrue));
    test('già terminato', () {
      expect(isForgotten(training('t', DateTime(2026, 12, 1), end: DateTime(2026, 12, 1, 1)), now), isFalse);
    });
    test('fine stimata: ultima registrazione + 5 minuti', () {
      final t = training('t', DateTime(2026, 12, 11, 19));
      final l = log(DateTime(2026, 12, 11), [(8, 50, null)]).copyWith(trainingId: 't', createdAt: DateTime(2026, 12, 11, 19, 37));
      expect(estimatedEnd(t, [l]), DateTime(2026, 12, 11, 19, 42));
      expect(estimatedEnd(t, []), DateTime(2026, 12, 11, 19, 5));
    });
  });

  group('prossimo esercizio', () {
    final session = WorkoutSession(id: 's1', name: 'Upper A', items: [
      WorkoutItem.single(exercise: exercise(id: 'a')),
      WorkoutItem.superset(exercises: [exercise(id: 'b'), exercise(id: 'c')]),
      const WorkoutItem.superset(exercises: []),
      WorkoutItem.single(exercise: exercise(id: 'd', name: 'Plank')),
    ]);
    final now = DateTime(2026, 12, 12, 18);
    WorkoutLog done(String id) => log(DateTime(2026, 12, 12), [(8, 0, null)], id: id, exerciseId: id);

    test('il primo non fatto', () => expect(nextItemIndex(session, [done('a')], now), 1));
    test('superserie fatta solo se tutti gli esercizi sono registrati', () {
      expect(nextItemIndex(session, [done('a'), done('b')], now), 1);
      expect(nextItemIndex(session, [done('a'), done('b'), done('c')], now), 3, reason: 'la superserie vuota si salta');
    });
    test('dopo quello corrente, poi dall\'inizio', () {
      expect(nextItemIndex(session, [done('d')], now, after: 3), 0);
      expect(nextItemIndex(session, [], now, after: 0), 1);
    });
    test('tutti fatti', () => expect(nextItemIndex(session, [for (final id in 'abcd'.split('')) done(id)], now), isNull));
    test('mancanti', () {
      expect(missingItems(session, [done('a'), done('b')], now), ['Panca piana + Panca piana', 'Plank']);
    });
    test('ieri non conta', () {
      expect(nextItemIndex(session, [log(DateTime(2026, 12, 11), [(8, 0, null)], exerciseId: 'a')], now), 0);
    });
  });

  test("export per l'AI: allenamenti del periodo con durata, sensazione e nota", () {
    final t = training('t1', DateTime(2026, 12, 10, 18), end: DateTime(2026, 12, 10, 18, 58))
        .copyWith(feeling: 4, note: 'Ottima energia');
    final old = training('t0', DateTime(2026, 9, 1, 18), end: DateTime(2026, 9, 1, 19));
    final text = buildAiExport(plans: const [], logs: const [], weeks: 4, now: DateTime(2026, 12, 12), trainings: [old, t]);
    expect(text, contains('### Allenamenti\n- gio 10/12/2026 — Upper A — durata 58 min — sensazione 4/4 💪 — nota: Ottima energia'));
    expect(text, isNot(contains('01/09/2026')));
  });

  test('formati', () {
    expect(formatDuration(const Duration(minutes: 58)), '58 min');
    expect(formatDuration(const Duration(minutes: 65)), '1 h 05 min');
    expect(formatClock(const Duration(minutes: 23, seconds: 41)), '23:41');
    expect(formatClock(const Duration(hours: 1, minutes: 5, seconds: 2)), '1:05:02');
  });
}
