import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/workout/domain/logic/workout_stats.dart';
import '../helpers.dart';

void main() {
  test('massimale stimato con Epley', () {
    expect(estimatedOneRepMax(100, 1), 100);
    expect(estimatedOneRepMax(100, 10), closeTo(133.33, 0.01));
    expect(estimatedOneRepMax(0, 10), 0);
  });

  test('metriche di una seduta', () {
    final l = log(DateTime(2026, 11, 1), [(8, 80, 8), (6, 85, 9.5), (8, 0, null)]);
    expect(topWeight(l), 85);
    expect(volume(l), 8 * 80 + 6 * 85);
    expect(averageRpe(l), 8.75);
    expect(bestOneRepMax(l), closeTo(85 * (1 + 6 / 30), 0.001));
  });

  test('indice di forza: l’esempio della richiesta è un miglioramento', () {
    final week1 = log(DateTime(2026, 11, 2), [(8, 10, null), (8, 10, null), (8, 10, null)]);
    final week2 = log(DateTime(2026, 11, 9), [(8, 10, null), (8, 10, null), (8, 11, null)]);
    expect(strengthIndex(week1), closeTo(12.67, 0.01));
    expect(strengthIndex(week2), closeTo(13.09, 0.01));
    expect(performance(week2), greaterThan(performance(week1)));
    expect(progressionPercent([week1, week2]), closeTo(3.33, 0.01));
  });

  test('indice di forza: più ripetizioni con lo stesso peso è un miglioramento', () {
    final a = log(DateTime(2026, 11, 2), [(8, 60, null), (8, 60, null)]);
    final b = log(DateTime(2026, 11, 9), [(9, 60, null), (8, 60, null)]);
    expect(strengthIndex(b), greaterThan(strengthIndex(a)));
  });

  test('indice di forza: una serie in meno non sembra un peggioramento', () {
    final four = log(DateTime(2026, 11, 2), [for (var i = 0; i < 4; i++) (8, 60, null)]);
    final three = log(DateTime(2026, 11, 9), [for (var i = 0; i < 3; i++) (8, 60, null)]);
    expect(strengthIndex(three), strengthIndex(four));
  });

  test('corpo libero: la prestazione usa le ripetizioni totali', () {
    final l = log(DateTime(2026, 11, 1), [(12, 0, null), (10, 0, null)]);
    expect(performance(l), 22);
  });

  test('progressione e stallo', () {
    final growing = [
      for (var i = 0; i < 5; i++) log(DateTime(2026, 10, 1 + i * 7), [(8, 80.0 + i * 2.5, null)]),
    ];
    expect(progressionPercent(growing), closeTo(12.5, 0.01));
    expect(isStalled(growing), isFalse);

    final stalled = [
      log(DateTime(2026, 10, 1), [(8, 90, null)]),
      log(DateTime(2026, 10, 8), [(8, 85, null)]),
      log(DateTime(2026, 10, 15), [(8, 87.5, null)]),
      log(DateTime(2026, 10, 22), [(8, 90, null)]),
    ];
    expect(isStalled(stalled), isTrue);
    expect(isStalled(stalled.take(3).toList()), isFalse, reason: 'servono almeno 4 sedute');
  });

  test('statistiche settimanali includono settimane vuote e contano i giorni', () {
    final now = DateTime(2026, 12, 2); // mercoledì
    final logs = [
      log(DateTime(2026, 11, 30), [(10, 50, null)]),
      log(DateTime(2026, 11, 30), [(10, 20, null)], name: 'Croci'),
      log(DateTime(2026, 12, 2), [(5, 100, null)]),
      log(DateTime(2026, 11, 17), [(10, 10, null)]),
    ];
    final weeks = weeklyStats(logs, weeks: 3, now: now);
    expect(weeks.map((w) => w.weekStart), [DateTime(2026, 11, 16), DateTime(2026, 11, 23), DateTime(2026, 11, 30)]);
    expect(weeks.map((w) => w.workouts), [1, 0, 2]);
    expect(weeks.last.volume, 500 + 200 + 500);
  });

  test('filterLogs per scheda e periodo', () {
    final now = DateTime(2026, 12, 2);
    final logs = [
      log(DateTime(2026, 11, 30), [(10, 50, null)], planId: 'a'),
      log(DateTime(2026, 11, 30), [(10, 50, null)], planId: 'b', name: 'Squat'),
      log(DateTime(2026, 10, 1), [(10, 50, null)], planId: 'a', name: 'Stacco'),
    ];
    expect(filterLogs(logs, weeks: 4, now: now).length, 2);
    expect(filterLogs(logs, planId: 'a', weeks: 4, now: now).length, 1);
    expect(filterLogs(logs, planId: 'a', weeks: 12, now: now).length, 2);
  });

  test('summarizeExercises ordina per seduta più recente', () {
    final logs = [
      log(DateTime(2026, 11, 1), [(8, 80, 8)]),
      log(DateTime(2026, 11, 20), [(10, 20, null)], name: 'Croci'),
      log(DateTime(2026, 11, 10), [(8, 85, 9)]),
    ];
    final s = summarizeExercises(logs);
    expect(s.map((e) => e.name), ['Croci', 'Panca piana']);
    expect(s.last.avgRpe, 8.5);
    expect(s.last.progression, closeTo(6.25, 0.01));
  });
}
