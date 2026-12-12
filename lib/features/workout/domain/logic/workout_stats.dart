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

/// Indice di forza di una seduta: la media dei massimali stimati
/// (Epley) di tutte le serie con carico. Mette insieme peso e ripetizioni
/// di ogni serie: sale se anche una sola serie migliora (più peso o più
/// ripetizioni) e non dipende dal numero di serie fatte.
/// Esempio: 3×8 @ 10 kg = 12,7; 2×8 @ 10 + 1×8 @ 11 kg = 13,1.
double strengthIndex(WorkoutLog log) {
  final loaded = log.sets.where((s) => s.weight > 0 && s.reps > 0).toList();
  if (loaded.isEmpty) return 0;
  final sum = loaded.fold(0.0, (acc, s) => acc + estimatedOneRepMax(s.weight, s.reps));
  return sum / loaded.length;
}

/// Metrica unica di una seduta, usata da grafici, tendenze e stallo:
/// indice di forza, oppure ripetizioni totali per gli esercizi a corpo libero.
double performance(WorkoutLog log) {
  final s = strengthIndex(log);
  return s > 0 ? s : totalReps(log).toDouble();
}

/// L'esercizio si fa con un carico (almeno una serie con peso).
bool usesWeight(WorkoutLog log) => log.sets.any((s) => s.weight > 0);

class PersonalRecords {
  final double strength;
  final double topWeight;
  final double oneRepMax;

  const PersonalRecords({
    required this.strength,
    required this.topWeight,
    required this.oneRepMax,
  });
}

PersonalRecords? personalRecords(List<WorkoutLog> logs) {
  if (logs.isEmpty) return null;
  double f = 0, w = 0, e = 0;
  for (final log in logs) {
    final tf = strengthIndex(log), tw = topWeight(log), te = bestOneRepMax(log);
    if (tf > f) f = tf;
    if (tw > w) w = tw;
    if (te > e) e = te;
  }
  return PersonalRecords(strength: f, topWeight: w, oneRepMax: e);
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
