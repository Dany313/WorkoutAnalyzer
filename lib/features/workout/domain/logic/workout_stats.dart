import '../entities/workout_log.dart';
import 'log_queries.dart';

/// Massimale stimato (formula di Epley).
double estimatedOneRepMax(double weight, int reps) {
  if (reps <= 0 || weight <= 0) return 0;
  if (reps == 1) return weight;
  return weight * (1 + reps / 30);
}

double topWeight(WorkoutLog log) =>
    log.sets.fold(0.0, (m, s) => s.weight > m ? s.weight : m);

double bestOneRepMax(WorkoutLog log) => log.sets.fold(0.0, (m, s) {
      final e = estimatedOneRepMax(s.weight, s.reps);
      return e > m ? e : m;
    });

double volume(WorkoutLog log) =>
    log.sets.fold(0.0, (sum, s) => sum + s.weight * s.reps);

int totalReps(WorkoutLog log) => log.sets.fold(0, (sum, s) => sum + s.reps);

double? averageRpe(WorkoutLog log) {
  final values = log.sets.map((s) => s.rpe).whereType<double>().toList();
  if (values.isEmpty) return null;
  return values.reduce((a, b) => a + b) / values.length;
}

/// Indicatore di prestazione di una seduta: massimale stimato,
/// oppure ripetizioni totali per gli esercizi a corpo libero (peso 0).
double performance(WorkoutLog log) {
  final e = bestOneRepMax(log);
  return e > 0 ? e : totalReps(log).toDouble();
}

/// Metriche disponibili nel grafico di un esercizio.
enum ExerciseMetric { weight, oneRepMax, volume }

double metricValue(WorkoutLog log, ExerciseMetric metric) => switch (metric) {
      ExerciseMetric.weight => topWeight(log),
      ExerciseMetric.oneRepMax => bestOneRepMax(log),
      ExerciseMetric.volume => volume(log),
    };

class PersonalRecords {
  final double topWeight;
  final double oneRepMax;
  final double volume;

  const PersonalRecords({
    required this.topWeight,
    required this.oneRepMax,
    required this.volume,
  });
}

PersonalRecords? personalRecords(List<WorkoutLog> logs) {
  if (logs.isEmpty) return null;
  double w = 0, e = 0, v = 0;
  for (final log in logs) {
    final tw = topWeight(log), te = bestOneRepMax(log), tv = volume(log);
    if (tw > w) w = tw;
    if (te > e) e = te;
    if (tv > v) v = tv;
  }
  return PersonalRecords(topWeight: w, oneRepMax: e, volume: v);
}

/// Un esercizio è "fermo" quando nelle ultime 3 sedute non ha superato
/// il miglior risultato delle sedute precedenti.
bool isStalled(List<WorkoutLog> sortedLogs) {
  if (sortedLogs.length < 4) return false;
  final split = sortedLogs.length - 3;
  final before = sortedLogs.take(split).map(performance).reduce((a, b) => a > b ? a : b);
  final recent = sortedLogs.skip(split).map(performance).reduce((a, b) => a > b ? a : b);
  return recent <= before;
}

/// Variazione percentuale tra la prima e l'ultima seduta, null se non calcolabile.
double? progressionPercent(List<WorkoutLog> sortedLogs) {
  if (sortedLogs.length < 2) return null;
  final first = performance(sortedLogs.first);
  final last = performance(sortedLogs.last);
  if (first <= 0) return null;
  return (last - first) / first * 100;
}

class ExerciseSummary {
  final String key;
  final String name;
  final List<WorkoutLog> logs;
  final double? progression;
  final bool stalled;
  final double? avgRpe;

  const ExerciseSummary({
    required this.key,
    required this.name,
    required this.logs,
    required this.progression,
    required this.stalled,
    required this.avgRpe,
  });

  WorkoutLog get lastLog => logs.last;
}

/// Riassunto per esercizio, ordinato per ultima seduta (più recente prima).
List<ExerciseSummary> summarizeExercises(Iterable<WorkoutLog> logs) {
  final byKey = <String, List<WorkoutLog>>{};
  for (final log in logs) {
    byKey.putIfAbsent(log.exerciseKey, () => []).add(log);
  }
  final summaries = byKey.entries.map((entry) {
    final sorted = entry.value..sort(compareLogs);
    final rpes = sorted.map(averageRpe).whereType<double>().toList();
    return ExerciseSummary(
      key: entry.key,
      name: sorted.last.exerciseName,
      logs: sorted,
      progression: progressionPercent(sorted),
      stalled: isStalled(sorted),
      avgRpe: rpes.isEmpty ? null : rpes.reduce((a, b) => a + b) / rpes.length,
    );
  }).toList();
  summaries.sort((a, b) => compareLogs(b.lastLog, a.lastLog));
  return summaries;
}

/// Lunedì della settimana che contiene [d].
DateTime weekStart(DateTime d) {
  final day = dayOf(d);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

class WeekStats {
  final DateTime weekStart;
  final int workouts;
  final double volume;

  const WeekStats({required this.weekStart, required this.workouts, required this.volume});
}

/// Statistiche per ognuna delle ultime [weeks] settimane (anche quelle vuote),
/// dalla più vecchia alla corrente. Un "allenamento" è un giorno con almeno
/// una registrazione.
List<WeekStats> weeklyStats(Iterable<WorkoutLog> logs, {required int weeks, required DateTime now}) {
  final current = weekStart(now);
  final starts = [
    for (var i = weeks - 1; i >= 0; i--) current.subtract(Duration(days: 7 * i)),
  ];
  return starts.map((start) {
    final end = start.add(const Duration(days: 7));
    final inWeek = logs.where((l) => !l.date.isBefore(start) && l.date.isBefore(end));
    final days = inWeek.map((l) => dayOf(l.date)).toSet();
    final vol = inWeek.fold(0.0, (sum, l) => sum + volume(l));
    return WeekStats(weekStart: start, workouts: days.length, volume: vol);
  }).toList();
}

/// Log compresi nelle ultime [weeks] settimane (settimana corrente inclusa),
/// opzionalmente di una sola scheda.
List<WorkoutLog> filterLogs(
  Iterable<WorkoutLog> logs, {
  String? planId,
  required int weeks,
  required DateTime now,
}) {
  final from = weekStart(now).subtract(Duration(days: 7 * (weeks - 1)));
  return logs
      .where((l) => (planId == null || l.planId == planId) && !l.date.isBefore(from))
      .toList()
    ..sort(compareLogs);
}
