import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_log.dart';
import 'package:workout_analyzer/features/workout/domain/logic/log_prefill.dart';
import 'package:workout_analyzer/features/workout/domain/logic/log_queries.dart';
import '../helpers.dart';

void main() {
  group('prefillDraft', () {
    test('senza storico usa target della scheda e vecchio peso', () {
      final d = prefillDraft(exercise(reps: [10, 8], weight: 60, rest: 120), null);
      expect(d.sets.map((s) => (s.reps, s.weight, s.rpe)), [(10, 60.0, null), (8, 60.0, null)]);
      expect(d.restSeconds, 120);
    });

    test("con storico usa i pesi e il recupero dell'ultima volta, rip dal target", () {
      final last = log(DateTime(2026, 11, 1), [(7, 80, 9), (6, 82.5, 10)], rest: 150);
      final d = prefillDraft(exercise(reps: [8, 8, 8], weight: 50), last);
      expect(d.sets.map((s) => (s.reps, s.weight, s.rpe)),
          [(8, 80.0, null), (8, 82.5, null), (8, 82.5, null)]);
      expect(d.restSeconds, 150);
    });

    test('scheda senza serie copia le serie dell’ultima volta senza RPE', () {
      final last = log(DateTime(2026, 11, 1), [(12, 20, 8)]);
      final d = prefillDraft(exercise(reps: []), last);
      expect(d.sets, [const LoggedSet(reps: 12, weight: 20)]);
    });

    test('scheda vuota e nessuno storico: una serie di default', () {
      final d = prefillDraft(exercise(reps: []), null);
      expect(d.sets.length, 1);
    });
  });

  group('propagazione', () {
    const sets = [
      LoggedSet(reps: 8, weight: 80),
      LoggedSet(reps: 8, weight: 80),
      LoggedSet(reps: 6, weight: 85),
      LoggedSet(reps: 8, weight: 80),
    ];

    test('il peso si propaga alle serie successive con lo stesso peso', () {
      final r = propagateWeight(sets, 0, 82.5);
      expect(r.map((s) => s.weight), [82.5, 82.5, 85, 82.5]);
    });

    test('non modifica le serie precedenti', () {
      final r = propagateWeight(sets, 1, 90);
      expect(r.map((s) => s.weight), [80, 90, 85, 90]);
    });

    test('le ripetizioni si propagano allo stesso modo', () {
      final r = propagateReps(sets, 0, 10);
      expect(r.map((s) => s.reps), [10, 10, 6, 10]);
    });
  });

  group('query', () {
    final logs = [
      log(DateTime(2026, 11, 1), [(8, 80, null)], exerciseId: 'old', name: 'Panca Piana '),
      log(DateTime(2026, 11, 8), [(8, 82.5, null)], exerciseId: 'new', name: 'panca piana'),
      log(DateTime(2026, 11, 8), [(10, 20, null)], name: 'Croci'),
    ];

    test('lo storico si unisce per nome ignorando maiuscole e spazi', () {
      expect(logsForExercise(logs, 'PANCA  piana').length, 2);
      expect(lastLogForExercise(logs, 'Panca piana')!.sets.first.weight, 82.5);
    });

    test('lastLogForExercise può escludere un log e limitarsi a prima di una data', () {
      expect(lastLogForExercise(logs, 'Panca piana', before: DateTime(2026, 11, 8))!.exerciseId, 'old');
      expect(lastLogForExercise(logs, 'Panca piana', excludeId: logs[1].id)!.exerciseId, 'old');
    });

    test('logForDay trova la registrazione di oggi per quella istanza', () {
      expect(logForDay(logs, 'new', DateTime(2026, 11, 8, 18, 30)), isNotNull);
      expect(logForDay(logs, 'old', DateTime(2026, 11, 8)), isNull);
    });
  });
}
